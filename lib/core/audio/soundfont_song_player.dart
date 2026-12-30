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

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_soloud/flutter_soloud.dart';

import 'load_wav.dart';
import 'playback_schedule.dart';
import 'song_player.dart';
import 'soundfont_render.dart';
import 'tone_synth.dart';
import 'wav.dart';

/// The bundled instruments (see `assets/soundfonts/README.md`).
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
  Future<void> play(PlaybackSchedule schedule,
      {bool loop = false, Duration from = Duration.zero}) async {
    if (schedule.isEmpty) return;
    await stop();
    _set(PlaybackStatus.loading);
    try {
      final sf2 = schedule.a4 == null ? await _loadSoundfont() : null;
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
        a4: schedule.a4,
      ));

      final soloud = SoLoud.instance;
      _source = await loadWav(soloud, 'songscore_playback.wav', wav);
      // The count-in comes only once.
      _handle = soloud.play(
        _source!,
        // Nothing of the beginning is to be heard before it jumps.
        paused: from > Duration.zero,
        looping: loop,
        loopingStartAt: Duration(
            microseconds: (schedule.musicStart * 1e6).round()),
      );
      if (from > Duration.zero) {
        soloud.seek(_handle!, from);
        soloud.setPause(_handle!, false);
      }
      _set(PlaybackStatus.playing);

      // One-shot: flip back to idle when the known duration elapses. Looping
      // plays until stop().
      _length = loop ? null : Duration(milliseconds: (total * 1000).ceil());
      _endAfter(from);
    } on PlaybackException {
      _set(PlaybackStatus.unavailable);
      rethrow;
    } catch (e) {
      _set(PlaybackStatus.error);
      throw PlaybackException(PlaybackException.engine, e);
    }
  }

  /// Null in a loop, which has no end.
  Duration? _length;

  void _endAfter(Duration at) {
    _endTimer?.cancel();
    _endTimer = null;
    if (_length case final length?) {
      _endTimer = Timer(length - at, () {
        if (_status.value == PlaybackStatus.playing) _set(PlaybackStatus.idle);
      });
    }
  }

  @override
  bool seek(Duration to) {
    final handle = _handle;
    if (handle == null || _status.value != PlaybackStatus.playing) return false;
    try {
      SoLoud.instance.seek(handle, to);
      _endAfter(to);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  void hold(bool on) {
    final handle = _handle;
    if (handle == null || _status.value != PlaybackStatus.playing) return;
    try {
      SoLoud.instance.setPause(handle, on);
      if (on) {
        _endTimer?.cancel();
        _endTimer = null;
      } else {
        _endAfter(SoLoud.instance.getPosition(handle));
      }
    } catch (_) {
      // Over already.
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
      final soloud = SoLoud.instance;
      // Cut off at once it would click.
      if (_status.value == PlaybackStatus.playing) {
        try {
          soloud.fadeVolume(handle, 0, const Duration(milliseconds: 25));
          await Future<void>.delayed(const Duration(milliseconds: 30));
        } catch (_) {
          // Over already.
        }
      }
      await soloud.stop(handle);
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
    this.a4,
  });
  final double? a4;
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
    // Played a little faster or slower for another A4.
    return buildPcm16Wav(tones.buffer.asUint8List(),
        sampleRate: (rate * (req.a4 ?? 440) / 440).round(), channels: 1);
  }
  final samples = renderWithSoundfont(
    sf2,
    req.notes,
    programs: req.programs,
    totalSeconds: req.totalSeconds,
    sampleRate: req.sampleRate,
    mono: req.mono,
  );
  return buildPcm16Wav(samples.buffer.asUint8List(),
      sampleRate: req.sampleRate, channels: req.mono ? 1 : 2);
}
