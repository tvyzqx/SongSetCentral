/// [SongPlayer] backed by a pure-Dart SoundFont synth (dart_melty_soundfont)
/// rendering offline to PCM, played through SoLoud.
///
/// The whole [PlaybackSchedule] is rendered to an in-memory WAV in a background
/// isolate (melty is dependency-free, so it runs off the UI thread), then handed
/// to SoLoud as a memory source. Offline rendering keeps timing exact and avoids
/// real-time scheduling jitter; the cost is a short render before playback.
///
/// Without a General-MIDI SoundFont at [kSoundfontAsset] the app's own tones
/// (`tone_synth.dart`) are used.
library;

import 'dart:async';
import 'dart:math' as math;

// Not the package's main library: it also exports a MIDI file reader that does
// not compile to JavaScript.
import 'package:dart_melty_soundfont/array_int16.dart';
import 'package:dart_melty_soundfont/audio_renderer_ex.dart';
import 'package:dart_melty_soundfont/synthesizer.dart';
import 'package:dart_melty_soundfont/synthesizer_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_soloud/flutter_soloud.dart';

import 'load_wav.dart';
import 'playback_schedule.dart';
import 'song_player.dart';
import 'tone_synth.dart';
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
  bool _none = false;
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

      // A loop ends exactly with its last bar, so that the beat goes on;
      // one-shot playback lets releases/reverb ring out.
      final end = loop && schedule.musicEnd > 0
          ? schedule.musicEnd
          : schedule.totalSeconds;
      final total =
          end.clamp(0.0, _maxSeconds).toDouble() + (loop ? 0 : _tailSeconds);
      final wav = await compute(_renderScheduleToWav, _RenderRequest(
        sf2: sf2,
        notes: schedule.notes,
        programs: schedule.channelPrograms,
        totalSeconds: total,
      ));

      final soloud = SoLoud.instance;
      _source = await loadWav(soloud, 'songscore_playback.wav', wav);
      // The count-in comes only once.
      _handle = soloud.play(
        _source!,
        looping: loop,
        loopingStartAt: Duration(
            microseconds: (schedule.musicStart * 1e6).round()),
      );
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
  Duration? get position {
    final handle = _handle;
    if (handle == null || _status.value != PlaybackStatus.playing) return null;
    try {
      return SoLoud.instance.getPosition(handle);
    } catch (_) {
      return null;
    }
  }

  /// Half the size of what is played, and in mono: good enough to practise
  /// with, and small enough to give to a group.
  static const _fileRate = 24000;

  @override
  Future<Uint8List> render(PlaybackSchedule schedule) async => compute(
        _renderScheduleToWav,
        _RenderRequest(
          sf2: await _loadSoundfont(),
          notes: schedule.notes,
          programs: schedule.channelPrograms,
          totalSeconds:
              schedule.totalSeconds.clamp(0.0, _maxSeconds) + _tailSeconds,
          sampleRate: _fileRate,
          mono: true,
        ),
      );

  @override
  Future<void> stop() async {
    _endTimer?.cancel();
    _endTimer = null;
    // The engine is only touched when something was played.
    if (_handle case final handle?) {
      _handle = null;
      await SoLoud.instance.stop(handle);
    }
    if (_source case final source?) {
      _source = null;
      await SoLoud.instance.disposeSource(source);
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

  /// Null without a bundled one: then the app's own tones are used.
  Future<Uint8List?> _loadSoundfont() async {
    if (_sf2 != null || _none) return _sf2;
    try {
      final data = await rootBundle.load(soundfontAsset);
      final bytes =
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      // A web server may answer with the start page instead of "not found".
      if (bytes.length > 12 &&
          String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
          String.fromCharCodes(bytes.sublist(8, 12)) == 'sfbk') {
        return _sf2 = bytes;
      }
    } catch (_) {
      // None there.
    }
    _none = true;
    return null;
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
    this.sampleRate = _sampleRate,
    this.mono = false,
  });
  final int sampleRate;
  final bool mono;
  final Uint8List? sf2;
  final List<ScheduledNote> notes;
  final Map<int, int> programs;
  final double totalSeconds;
}

/// Renders the schedule to an in-memory PCM-16 stereo WAV. Top-level so it can
/// run in a `compute` isolate. melty is pure Dart, so no plugin bindings here.
Uint8List _renderScheduleToWav(_RenderRequest req) {
  final sf2 = req.sf2;
  if (sf2 == null) {
    // Mono is enough, and quicker to make.
    final rate = math.min(req.sampleRate, 32000);
    final tones = renderTones(req.notes,
        totalSeconds: req.totalSeconds, sampleRate: rate);
    return buildPcm16Wav(tones.buffer.asUint8List(),
        sampleRate: rate, channels: 1);
  }
  final synth = Synthesizer.loadByteData(
    ByteData.view(sf2.buffer, sf2.offsetInBytes, sf2.lengthInBytes),
    SynthesizerSettings(sampleRate: req.sampleRate),
  );
  synth.reset();
  req.programs.forEach((channel, program) {
    if (channel != 9) synth.selectPreset(channel: channel, preset: program);
  });

  final totalFrames = (req.totalSeconds * req.sampleRate).ceil();
  final buf = ArrayInt16.zeros(numShorts: totalFrames * 2);

  // Sample-indexed events: note-offs before note-ons at the same frame so
  // polyphony is freed before retriggers.
  final events = <_RenderEvent>[];
  for (final n in req.notes) {
    final on = (n.startSeconds * req.sampleRate).round();
    final off = (n.endSeconds * req.sampleRate).round();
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

  final pcm = buf.bytes.buffer.asUint8List();
  if (!req.mono) {
    return buildPcm16Wav(pcm, sampleRate: req.sampleRate, channels: 2);
  }
  final both = ByteData.sublistView(pcm);
  final one = ByteData(totalFrames * 2);
  for (var i = 0; i < totalFrames; i++) {
    one.setInt16(
      i * 2,
      (both.getInt16(i * 4, Endian.little) +
              both.getInt16(i * 4 + 2, Endian.little)) ~/
          2,
      Endian.little,
    );
  }
  return buildPcm16Wav(one.buffer.asUint8List(),
      sampleRate: req.sampleRate, channels: 1);
}

class _RenderEvent {
  const _RenderEvent(this.frame, this.isOff, this.channel, this.key, this.velocity);
  final int frame;
  final bool isOff;
  final int channel;
  final int key;
  final int velocity;
}
