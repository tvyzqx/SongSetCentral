/// Riverpod entry point for per-part playback. Exposes the engine-agnostic
/// [SongPlayer] so the UI never imports the synth directly.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'song_player.dart';
import 'soundfont_song_player.dart';

/// The app's [SongPlayer] (SoundFont synth + SoLoud). Disposed with its scope.
final songPlayerProvider = Provider<SongPlayer>((ref) {
  final player = SoundfontSongPlayer();
  ref.onDispose(player.dispose);
  return player;
});
