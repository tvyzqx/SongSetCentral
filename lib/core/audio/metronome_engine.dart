import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'package:songsetcentral/core/audio/audio_engine.dart';
import 'package:songsetcentral/core/audio/load_wav.dart';
import 'package:songsetcentral/core/audio/metronome_schedule.dart';

/// A precise, low-latency metronome built on the [AudioEngine] (SoLoud).
///
/// Beats are scheduled against a fixed [Stopwatch] reference and re-armed with a
/// short look-ahead timer, so cumulative drift stays negligible even though Dart
/// timers themselves are jittery. The click sounds are synthesized in memory (no
/// asset files): a bright accent on beat 1, a softer tick on the rest.
class MetronomeEngine extends ChangeNotifier {
  static const int minBpm = 20;
  static const int maxBpm = 300;

  MetronomeEngine(this._engine);

  final AudioEngine _engine;

  AudioSource? _accent;
  AudioSource? _tick;
  Timer? _timer;
  final Stopwatch _clock = Stopwatch();

  bool _running = false;
  int _bpm = 100;
  int _beatsPerBar = 4;
  int _beatInBar = 0;
  int _scheduledBeats = 0;
  int _countInTotal = 0;
  bool _inCountIn = false;
  int _countInRemaining = 0;

  // Tap-tempo state.
  final List<int> _taps = [];

  bool get isRunning => _running;
  int get bpm => _bpm;
  int get beatsPerBar => _beatsPerBar;

  /// The beat currently sounding, 0-based within the bar (for UI highlight).
  int get currentBeat => _beatInBar;

  /// Whether the engine is playing lead-in clicks before the music starts.
  bool get isCountingIn => _inCountIn;

  /// Count-in clicks left (including the one sounding); 0 once music started.
  int get countInRemaining => _countInRemaining;

  set bpm(int value) {
    _bpm = value.clamp(minBpm, maxBpm);
    notifyListeners();
  }

  set beatsPerBar(int value) {
    _beatsPerBar = value.clamp(1, 16);
    notifyListeners();
  }

  Future<void> _ensureSounds() async {
    await _engine.ensureInitialized();
    _accent ??= await loadWav(
      _engine.soloud,
      'metro_accent.wav',
      _clickWav(frequency: 2000, durationMs: 35),
    );
    _tick ??= await loadWav(
      _engine.soloud,
      'metro_tick.wav',
      _clickWav(frequency: 1000, durationMs: 30),
    );
  }

  /// Starts the metronome. [countInBeats] lead-in clicks (use
  /// [countInBeats] helper from the schedule module) play before the music
  /// begins; the bar then restarts cleanly at beat 1.
  Future<void> start({int countInBeats = 0}) async {
    if (_running) return;
    await _ensureSounds();
    _running = true;
    _beatInBar = 0;
    _scheduledBeats = 0;
    _countInTotal = countInBeats < 0 ? 0 : countInBeats;
    _inCountIn = _countInTotal > 0;
    _countInRemaining = _countInTotal;
    _clock
      ..reset()
      ..start();
    _tickLoop();
    notifyListeners();
  }

  void stop() {
    _running = false;
    _timer?.cancel();
    _timer = null;
    _clock.stop();
    _beatInBar = 0;
    _inCountIn = false;
    _countInRemaining = 0;
    _countInTotal = 0;
    notifyListeners();
  }

  Future<void> toggle() => _running ? Future.sync(stop) : start();

  /// Registers a tap; once two or more taps land within a musical window the
  /// average interval sets the BPM. Taps spaced further than 2 s apart reset
  /// the streak.
  void tap() {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_taps.isNotEmpty && now - _taps.last > 2000) _taps.clear();
    _taps.add(now);
    if (_taps.length > 6) _taps.removeAt(0);
    if (_taps.length >= 2) {
      var total = 0;
      for (var i = 1; i < _taps.length; i++) {
        total += _taps[i] - _taps[i - 1];
      }
      final avgMs = total / (_taps.length - 1);
      if (avgMs > 0) bpm = (60000 / avgMs).round();
    }
  }

  /// Drift-correcting scheduler: fire every beat whose scheduled time has
  /// arrived, then sleep until just before the next one.
  void _tickLoop() {
    if (!_running) return;
    final beatMs = 60000 / _bpm;
    var elapsed = _clock.elapsedMilliseconds;
    while (_scheduledBeats * beatMs <= elapsed) {
      _playScheduled(_scheduledBeats);
      _scheduledBeats++;
    }
    elapsed = _clock.elapsedMilliseconds;
    final nextAt = _scheduledBeats * beatMs;
    final wait = (nextAt - elapsed).clamp(1, 1000).toInt();
    _timer = Timer(Duration(milliseconds: wait), _tickLoop);
  }

  void _playScheduled(int scheduled) {
    final plan = planBeat(
      scheduled,
      countInBeats: _countInTotal,
      beatsPerBar: _beatsPerBar,
    );
    _beatInBar = plan.beatInBar;
    _inCountIn = plan.isCountIn;
    _countInRemaining = plan.countInRemaining;
    final source = plan.accent ? _accent : _tick;
    if (source != null && _engine.isInitialized) {
      _engine.soloud.play(source);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    stop();
    final s = _engine.soloud;
    if (s.isInitialized) {
      final a = _accent;
      final t = _tick;
      if (a != null) s.disposeSource(a);
      if (t != null) s.disposeSource(t);
    }
    super.dispose();
  }

  /// Builds a 16-bit mono PCM WAV of a fast-decaying sine "click".
  static Uint8List _clickWav({
    required double frequency,
    required int durationMs,
    int sampleRate = 44100,
  }) {
    final numSamples = (sampleRate * durationMs / 1000).round();
    final dataBytes = numSamples * 2;
    final bytes = Uint8List(44 + dataBytes);
    final bd = ByteData.sublistView(bytes);

    void tag(int offset, String value) {
      for (var i = 0; i < value.length; i++) {
        bytes[offset + i] = value.codeUnitAt(i);
      }
    }

    tag(0, 'RIFF');
    bd.setUint32(4, 36 + dataBytes, Endian.little);
    tag(8, 'WAVE');
    tag(12, 'fmt ');
    bd.setUint32(16, 16, Endian.little); // PCM fmt chunk size
    bd.setUint16(20, 1, Endian.little); // audio format = PCM
    bd.setUint16(22, 1, Endian.little); // channels = mono
    bd.setUint32(24, sampleRate, Endian.little);
    bd.setUint32(28, sampleRate * 2, Endian.little); // byte rate
    bd.setUint16(32, 2, Endian.little); // block align
    bd.setUint16(34, 16, Endian.little); // bits per sample
    tag(36, 'data');
    bd.setUint32(40, dataBytes, Endian.little);

    for (var i = 0; i < numSamples; i++) {
      final t = i / sampleRate;
      final env = math.exp(-t * 30); // fast exponential decay
      final sample = math.sin(2 * math.pi * frequency * t) * env;
      final intSample = (sample * 32767).clamp(-32768.0, 32767.0).toInt();
      bd.setInt16(44 + i * 2, intSample, Endian.little);
    }
    return bytes;
  }
}

/// Shared metronome instance. Holds synthesized click sounds and the schedule;
/// disposed with the provider scope.
final metronomeEngineProvider = Provider<MetronomeEngine>((ref) {
  final engine = MetronomeEngine(ref.watch(audioEngineProvider));
  ref.onDispose(engine.dispose);
  return engine;
});
