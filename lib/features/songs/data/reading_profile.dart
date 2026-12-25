import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/music/musicxml_writer.dart' show ScoreLayer;
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';

/// Ready-made views: what someone who sings or plays needs to see.
enum ReadingView {
  singGuitar({ScoreLayer.notes, ScoreLayer.text, ScoreLayer.chords}),
  sing({ScoreLayer.notes, ScoreLayer.text}),
  guitar({ScoreLayer.chords, ScoreLayer.text}),
  all({ScoreLayer.notes, ScoreLayer.text, ScoreLayer.chords, ScoreLayer.tab});

  const ReadingView(this.layers);

  final Set<ScoreLayer> layers;

  /// The view with exactly these layers, or null.
  static ReadingView? of(Set<ScoreLayer> layers) => values
      .where((v) =>
          v.layers.length == layers.length && v.layers.containsAll(layers))
      .firstOrNull;
}

/// "How I read" in one group (or [personalSongs]); null = not chosen. Only on
/// this device, like "my voice".
class ReadingProfile extends AsyncNotifier<ReadingView?> {
  ReadingProfile(this.groupId);

  final String groupId;

  String get _key => 'reading_$groupId';

  @override
  Future<ReadingView?> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    return ReadingView.values.asNameMap()[prefs.getString(_key)];
  }

  Future<void> choose(ReadingView? view) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await (view == null
        ? prefs.remove(_key)
        : prefs.setString(_key, view.name));
    state = AsyncData(view);
  }
}

final readingProfileProvider =
    AsyncNotifierProvider.family<ReadingProfile, ReadingView?, String>(
        ReadingProfile.new);

/// The group a song is opened in: the one chosen, if it has the song, else one
/// of the person's own groups that has, else [personalSongs].
final songOpenGroupProvider = Provider.family<String, String>((ref, songId) {
  final song = ref.watch(originalSongProvider(songId)).value;
  if (song == null) return personalSongs;
  final groups = ref.watch(songGroupsProvider(song)).value ?? const [];
  final open = ref.watch(currentGroupProvider);
  return groups.any((g) => g.id == open)
      ? open!
      : groups.where((g) => g.myRole != null).firstOrNull?.id ?? personalSongs;
});

/// How the person reads [songId], by what they chose for its group; what they
/// chose for all their own songs counts where the group has nothing.
final songReadingProvider = Provider.family<ReadingView?, String>((ref, id) {
  final group = ref.watch(songOpenGroupProvider(id));
  return ref.watch(readingProfileProvider(group)).value ??
      ref.watch(readingProfileProvider(personalSongs)).value;
});
