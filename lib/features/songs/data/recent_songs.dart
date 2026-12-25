import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

const _kRecentSongs = 'recent_songs';
const _kKept = 12;

/// Ids of the songs opened last on this device, the latest first.
class RecentSongs extends AsyncNotifier<List<String>> {
  @override
  Future<List<String>> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    return prefs.getStringList(_kRecentSongs) ?? const [];
  }

  Future<void> opened(String id) async {
    final before = await future;
    if (before.firstOrNull == id) return;
    final next = [id, ...before.where((x) => x != id)].take(_kKept).toList();
    state = AsyncData(next);
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setStringList(_kRecentSongs, next);
  }
}

final recentSongIdsProvider =
    AsyncNotifierProvider<RecentSongs, List<String>>(RecentSongs.new);

/// The songs opened last that are still in the library.
final recentSongsProvider = Provider<List<Song>>((ref) {
  final ids = ref.watch(recentSongIdsProvider).value ?? const [];
  final songs = ref.watch(songsStreamProvider).value ?? const [];
  final byId = {for (final s in songs) s.id: s};
  return [for (final id in ids) ?byId[id]];
});
