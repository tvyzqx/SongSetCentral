/// [SongPlayer] backed by a pure-Dart SoundFont synth (dart_melty_soundfont)
/// rendering offline to PCM, played through SoLoud.
///
/// The whole [PlaybackSchedule] is rendered to an in-memory WAV in a background
/// isolate (melty is dependency-free, so it runs off the UI thread), then handed
/// to SoLoud as a memory source. Offline rendering keeps timing exact and avoids
/// real-time scheduling jitter; the cost is a short render before playback.
///
/// Requires a General-MIDI SoundFont bundled at [kSoundfontAsset]; if it is
/// absent the player reports [PlaybackStatus.unavailable] instead of crashing.
library;

import 'dart:async';

// Not the package's main library: it also exports a MIDI file reader that does
// not compile to JavaScript.
import 'package:dart_melty_soundfont/array_int16.dart';
import 'package:dart_melty_soundfont/audio_renderer_ex.dart';
import 'package:dart_melty_soundfont/synthesizer.dart';
import 'package:dart_melty_soundfont/synthesizer_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_soloud/flutter_soloud.dart';

import 'playback_schedule.dart';
import 'song_player.dart';
import 'wav.dart';

/// Bundled General-MIDI SoundFont. Drop a permissively-licensed `.sf2` here and
/// register its licence (see `assets/soundfonts/README.md`).
const String kSoundfontAsset = 'assets/soundfonts/general.sf2';

const int _sampleRate = 44100;
const double _tailSeconds = 2.0; // let releases/reverb ring out
const double _maxSeconds = 600; // guard against pathological lengths

class SoundfontSongPlayer implements SongPlayer {
  SoundfontSongPlayer({this.soundfontAsset = kSoundfontAsset});

  final String soundfontAsset;

  final ValueNotifier<PlaybackStatus> _status =
      ValueNotifier(PlaybackStatus.idle);
  @override
  ValueListenable<PlaybackStatus> get status => _status;

  Uint8List? _sf2;
  bool _engineReady = false;
  AudioSource? _source;
  SoundHandle? _handle;
  Timer? _endTimer;

  @override
  Future<void> play(PlaybackSchedule schedule, {bool loop = false}) async {
    if (schedule.isEmpty) return;
    await stop();
    _set(PlaybackStatus.loading);
    try {
      final sf2 = await _loadSoundfont();
      await _ensureEngine();

      // Looping wants a tight buffer (short tail) so the repeat is snappy;
      // one-shot playback lets releases/reverb ring out.
      final tail = loop ? 0.25 : _tailSeconds;
      final total = schedule.totalSeconds.clamp(0.0, _maxSeconds) + tail;
      final wav = await compute(_renderScheduleToWav, _RenderRequest(
        sf2: sf2,
        notes: schedule.notes,
        programs: schedule.channelPrograms,
        totalSeconds: total,
      ));

      final soloud = SoLoud.instance;
      _source = await soloud.loadMem(
        'songscore_playback.wav',
        wav,
        mode: LoadMode.memory,
      );
      _handle = soloud.play(_source!, looping: loop);
      _set(PlaybackStatus.playing);

      // One-shot: flip back to idle when the known duration elapses. Looping
      // plays until stop().
      if (!loop) {
        _endTimer = Timer(Duration(milliseconds: (total * 1000).ceil()), () {
          if (_status.value == PlaybackStatus.playing) _set(PlaybackStatus.idle);
        });
      }
    } on PlaybackException {
      _set(PlaybackStatus.unavailable);
      rethrow;
    } catch (e) {
      _set(PlaybackStatus.error);
      throw PlaybackException(PlaybackException.engine, e);
    }
  }

  @override
  Future<void> stop() async {
    _endTimer?.cancel();
    _endTimer = null;
    final soloud = SoLoud.instance;
    if (_handle != null) {
      await soloud.stop(_handle!);
      _handle = null;
    }
    if (_source != null) {
      await soloud.disposeSource(_source!);
      _source = null;
    }
    if (_status.value == PlaybackStatus.playing ||
        _status.value == PlaybackStatus.loading) {
      _set(PlaybackStatus.idle);
    }
  }

  @override
  Future<void> dispose() async {
    await stop();
    _status.dispose();
  }

  void _set(PlaybackStatus s) {
    if (_status.value != s) _status.value = s;
  }

  Future<Uint8List> _loadSoundfont() async {
    if (_sf2 != null) return _sf2!;
    try {
      final data = await rootBundle.load(soundfontAsset);
      return _sf2 = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } catch (_) {
      throw const PlaybackException(PlaybackException.noSoundfont);
    }
  }

  Future<void> _ensureEngine() async {
    if (_engineReady) return;
    final soloud = SoLoud.instance;
    if (!soloud.isInitialized) await soloud.init();
    _engineReady = true;
  }
}

/// Isolate payload — only sendable (primitive-backed) values.
class _RenderRequest {
  const _RenderRequest({
    required this.sf2,
    required this.notes,
    required this.programs,
    required this.totalSeconds,
  });
  final Uint8List sf2;
  final List<ScheduledNote> notes;
  final Map<int, int> programs;
  final double totalSeconds;
}

/// Renders the schedule to an in-memory PCM-16 stereo WAV. Top-level so it can
/// run in a `compute` isolate. melty is pure Dart, so no plugin bindings here.
Uint8List _renderScheduleToWav(_RenderRequest req) {
  final synth = Synthesizer.loadByteData(
    ByteData.view(req.sf2.buffer, req.sf2.offsetInBytes, req.sf2.lengthInBytes),
    SynthesizerSettings(sampleRate: _sampleRate),
  );
  synth.reset();
  req.programs.forEach((channel, program) {
    if (channel != 9) synth.selectPreset(channel: channel, preset: program);
  });

  final totalFrames = (req.totalSeconds * _sampleRate).ceil();
  final buf = ArrayInt16.zeros(numShorts: totalFrames * 2);

  // Sample-indexed events: note-offs before note-ons at the same frame so
  // polyphony is freed before retriggers.
  final events = <_RenderEvent>[];
  for (final n in req.notes) {
    final on = (n.startSeconds * _sampleRate).round();
    final off = (n.endSeconds * _sampleRate).round();
    events.add(_RenderEvent(on.clamp(0, totalFrames), false, n.channel, n.key, n.velocity));
    events.add(_RenderEvent(off.clamp(0, totalFrames), true, n.channel, n.key, 0));
  }
  events.sort((a, b) => a.frame != b.frame
      ? a.frame - b.frame
      : (a.isOff == b.isOff ? 0 : (a.isOff ? -1 : 1)));

  var cursor = 0;
  void renderTo(int frame) {
    final len = frame - cursor;
    if (len <= 0) return;
    synth.renderInterleavedInt16(buf, offset: cursor * 2, length: len);
    cursor = frame;
  }

  for (final e in events) {
    renderTo(e.frame);
    if (e.isOff) {
      synth.noteOff(channel: e.channel, key: e.key);
    } else {
      synth.noteOn(channel: e.channel, key: e.key, velocity: e.velocity);
    }
  }
  renderTo(totalFrames); // tail

  return buildPcm16Wav(
    buf.bytes.buffer.asUint8List(),
    sampleRate: _sampleRate,
    channels: 2,
  );
}

class _RenderEvent {
  const _RenderEvent(this.frame, this.isOff, this.channel, this.key, this.velocity);
  final int frame;
  final bool isOff;
  final int channel;
  final int key;
  final int velocity;
}
