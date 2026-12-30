/// Engine-agnostic contract for playing a [PlaybackSchedule] ("hear my part").
///
/// The notation UI talks only to [SongPlayer]; the actual sound engine
/// (SoundFont synth + SoLoud) lives behind this interface in
/// `soundfont_song_player.dart`, so swapping or stubbing the synth never touches
/// the feature code.
library;

import 'package:flutter/foundation.dart';

import 'playback_schedule.dart';

/// Lifecycle of a [SongPlayer]. [unavailable] means no synth/soundfont could be
/// initialised (e.g. the soundfont asset is missing) — the UI should explain
/// rather than appear broken.
enum PlaybackStatus { idle, loading, playing, unavailable, error }

/// Why playback could not start. [reason] is a stable token the UI maps to a
/// localised message (e.g. `noSoundfont`, `engine`).
class PlaybackException implements Exception {
  const PlaybackException(this.reason, [this.detail]);
  final String reason;
  final Object? detail;

  static const String noSoundfont = 'noSoundfont';
  static const String engine = 'engine';

  @override
  String toString() => 'PlaybackException($reason${detail == null ? '' : ': $detail'})';
}

abstract class SongPlayer {
  /// Observable status for driving the Play/Stop button.
  ValueListenable<PlaybackStatus> get status;

  /// Renders and starts [schedule]. Replaces any current playback. When [loop]
  /// is true the passage repeats until [stop]. Throws a [PlaybackException] if no
  /// synth is available or the engine fails. Begins at [from].
  Future<void> play(PlaybackSchedule schedule,
      {bool loop = false, Duration from = Duration.zero});

  /// Goes on at another place of what is playing; false when it cannot.
  bool seek(Duration to);

  /// Stands still where it is, or goes on; nothing happens when idle.
  void hold(bool on);

  /// How far the playback is in the schedule; null when nothing sounds. In a
  /// loop it goes back to where the loop begins.
  Duration? get position;

  /// [schedule] as an audio file (WAV, mono), without playing it.
  Future<Uint8List> render(PlaybackSchedule schedule);

  /// Stops playback (no-op if idle).
  Future<void> stop();

  /// Releases engine resources.
  Future<void> dispose();
}
