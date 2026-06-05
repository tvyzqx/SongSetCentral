import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';

/// Owns the app's low-latency [SoLoud] audio engine.
///
/// SoLoud drives everything that needs tight timing or instant playback — the
/// metronome, count-ins, tuner reference tones and practice cues — where the
/// higher-latency `just_audio` (used for full-track playback) would feel laggy.
///
/// Lazily initialized: the engine only spins up the first time something needs
/// it, so users who never open the practice studio pay nothing. Concurrent
/// callers share a single in-flight init future.
class AudioEngine {
  AudioEngine();

  final SoLoud _soloud = SoLoud.instance;
  Future<void>? _init;

  bool get isInitialized => _soloud.isInitialized;

  SoLoud get soloud => _soloud;

  Future<void> ensureInitialized() {
    if (_soloud.isInitialized) return Future<void>.value();
    return _init ??= _doInit();
  }

  Future<void> _doInit() async {
    try {
      await _soloud.init();
      talker.info('SoLoud audio engine initialized');
    } catch (e, st) {
      _init = null; // allow a later retry
      talker.handle(e, st, 'SoLoud init failed');
      rethrow;
    }
  }

  void dispose() {
    if (_soloud.isInitialized) _soloud.deinit();
  }
}

final audioEngineProvider = Provider<AudioEngine>((ref) {
  final engine = AudioEngine();
  ref.onDispose(engine.dispose);
  return engine;
});
