import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/song_search.dart';

final songRepositoryProvider = Provider<SongRepository>((ref) {
  return SongRepository(ref.watch(appDatabaseProvider));
});

enum SongSort { titleAsc, artistAsc, recent, difficulty }

enum SongLayout { list, grid }

/// Library layout (list rows vs. compact grid tiles).
final songLayoutProvider = StateProvider<SongLayout>((ref) => SongLayout.list);

/// Dynamic "smart" collections — saved filters computed from song state.
enum SongCollection { all, recent, learning, stageReady }

/// Active smart collection filter for the library.
final songCollectionProvider =
    StateProvider<SongCollection>((ref) => SongCollection.all);

/// Free-text search query for the song library.
final songSearchProvider = StateProvider<String>((ref) => '');

/// Active sort order for the song library.
final songSortProvider = StateProvider<SongSort>((ref) => SongSort.titleAsc);

/// Show only favorites when true.
final songFavoritesOnlyProvider = StateProvider<bool>((ref) => false);

/// Tag ids the library is currently filtered by (a song must carry all of them).
final selectedTagIdsProvider = StateProvider<Set<String>>((ref) => {});

/// All available tags.
final tagsStreamProvider = StreamProvider<List<Tag>>((ref) {
  return ref.watch(songRepositoryProvider).watchTags();
});

/// Map of songId -> set of assigned tag ids, kept live for filtering.
final songTagMapProvider = StreamProvider<Map<String, Set<String>>>((ref) {
  return ref.watch(songRepositoryProvider).watchAllSongTags().map((links) {
    final map = <String, Set<String>>{};
    for (final link in links) {
      map.putIfAbsent(link.songId, () => {}).add(link.tagId);
    }
    return map;
  });
});

/// The set of tag ids assigned to a single song.
final songTagIdsProvider = Provider.family<Set<String>, String>((ref, songId) {
  return ref.watch(songTagMapProvider).maybeWhen(
        data: (map) => map[songId] ?? const {},
        orElse: () => const {},
      );
});

/// Raw stream of non-archived, non-deleted songs.
final songsStreamProvider = StreamProvider<List<Song>>((ref) {
  return ref.watch(songRepositoryProvider).watchSongs();
});

/// Filters [songs] down to a smart [collection]. "recent" keeps songs touched
/// in the last 30 days; "learning"/"stageReady" filter on mastery level.
List<Song> _applyCollection(List<Song> songs, SongCollection collection) {
  switch (collection) {
    case SongCollection.all:
      return songs;
    case SongCollection.recent:
      final cutoff = DateTime.now().subtract(const Duration(days: 30));
      return songs
          .where((s) => s.updatedAt != null && s.updatedAt!.isAfter(cutoff))
          .toList();
    case SongCollection.learning:
      return songs
          .where((s) =>
              s.masteryLevel == 'new' || s.masteryLevel == 'learning')
          .toList();
    case SongCollection.stageReady:
      return songs.where((s) => s.masteryLevel == 'stage').toList();
  }
}

/// Songs after applying search, favorite filter and sort.
final filteredSongsProvider = Provider<AsyncValue<List<Song>>>((ref) {
  final asyncSongs = ref.watch(songsStreamProvider);
  final query = ref.watch(songSearchProvider).trim().toLowerCase();
  final sort = ref.watch(songSortProvider);
  final favoritesOnly = ref.watch(songFavoritesOnlyProvider);
  final collection = ref.watch(songCollectionProvider);
  final selectedTags = ref.watch(selectedTagIdsProvider);
  final tagMap = ref.watch(songTagMapProvider).value ?? const {};

  return asyncSongs.whenData((songs) {
    var list = songs;
    if (favoritesOnly) {
      list = list.where((s) => s.isFavorite).toList();
    }
    list = _applyCollection(list, collection);
    if (selectedTags.isNotEmpty) {
      list = list.where((s) {
        final tags = tagMap[s.id] ?? const <String>{};
        return selectedTags.every(tags.contains);
      }).toList();
    }
    if (query.isNotEmpty) {
      list = list.where((s) => matchesQuery(songHaystack(s), query)).toList();
    }
    final sorted = [...list];
    switch (sort) {
      case SongSort.titleAsc:
        sorted.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      case SongSort.artistAsc:
        sorted.sort((a, b) =>
            (a.artist ?? '').toLowerCase().compareTo((b.artist ?? '').toLowerCase()));
      case SongSort.recent:
        sorted.sort((a, b) => (b.updatedAt ?? DateTime(0))
            .compareTo(a.updatedAt ?? DateTime(0)));
      case SongSort.difficulty:
        sorted.sort((a, b) => (a.difficulty ?? 0).compareTo(b.difficulty ?? 0));
    }
    return sorted;
  });
});

final songProvider =
    StreamProvider.family<Song?, String>((ref, id) {
  return ref.watch(songRepositoryProvider).watchSong(id);
});

final songSectionsProvider =
    StreamProvider.family<List<SongSection>, String>((ref, songId) {
  return ref.watch(songRepositoryProvider).watchSections(songId);
});

final songVersionsProvider =
    StreamProvider.family<List<SongVersion>, String>((ref, songId) {
  return ref.watch(songRepositoryProvider).watchVersions(songId);
});

final songAttachmentsProvider =
    StreamProvider.family<List<SongAttachment>, String>((ref, songId) {
  return ref.watch(songRepositoryProvider).watchAttachments(songId);
});

final songCommentsProvider =
    StreamProvider.family<List<SongComment>, String>((ref, songId) {
  return ref.watch(songRepositoryProvider).watchComments(songId);
});

final songVoicesProvider =
    StreamProvider.family<List<SongVoice>, String>((ref, songId) {
  return ref.watch(songRepositoryProvider).watchVoices(songId);
});

/// The canonical [SongScore] for a song (§5A), or null when it's chord-only.
/// Backs the Verovio notation view, tab and chord lenses.
final songScoreProvider =
    FutureProvider.family<SongScore?, String>((ref, songId) {
  return ref.watch(songRepositoryProvider).loadSongScore(songId);
});

/// Denormalized per-part rows for the toggle/lens UI ("one song, many lenses").
final songPartsProvider =
    StreamProvider.family<List<SongPart>, String>((ref, songId) {
  return ref.watch(songRepositoryProvider).watchSongParts(songId);
});
