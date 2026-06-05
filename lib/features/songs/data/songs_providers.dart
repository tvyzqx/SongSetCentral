import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';

final songRepositoryProvider = Provider<SongRepository>((ref) {
  return SongRepository(ref.watch(appDatabaseProvider));
});

enum SongSort { titleAsc, artistAsc, recent, difficulty }

/// Free-text search query for the song library.
final songSearchProvider = StateProvider<String>((ref) => '');

/// Active sort order for the song library.
final songSortProvider = StateProvider<SongSort>((ref) => SongSort.titleAsc);

/// Show only favorites when true.
final songFavoritesOnlyProvider = StateProvider<bool>((ref) => false);

/// Raw stream of non-archived, non-deleted songs.
final songsStreamProvider = StreamProvider<List<Song>>((ref) {
  return ref.watch(songRepositoryProvider).watchSongs();
});

/// Songs after applying search, favorite filter and sort.
final filteredSongsProvider = Provider<AsyncValue<List<Song>>>((ref) {
  final asyncSongs = ref.watch(songsStreamProvider);
  final query = ref.watch(songSearchProvider).trim().toLowerCase();
  final sort = ref.watch(songSortProvider);
  final favoritesOnly = ref.watch(songFavoritesOnlyProvider);

  return asyncSongs.whenData((songs) {
    var list = songs;
    if (favoritesOnly) {
      list = list.where((s) => s.isFavorite).toList();
    }
    if (query.isNotEmpty) {
      list = list.where((s) {
        return s.title.toLowerCase().contains(query) ||
            (s.artist?.toLowerCase().contains(query) ?? false) ||
            (s.genre?.toLowerCase().contains(query) ?? false);
      }).toList();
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
