import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'package:songsetcentral/core/sync/private_library.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/songs/data/edition_providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/played.dart';
import 'package:songsetcentral/features/songs/data/song_letters.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/song_search.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/song_view.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';

final songRepositoryProvider = Provider<SongRepository>((ref) {
  return SongRepository(
    ref.watch(appDatabaseProvider),
    files: ref.watch(fileStoreProvider),
  );
});

enum SongSort { titleAsc, artistAsc, recent, difficulty, longAgo, often }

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

/// More ways to narrow the library down.
class SongFilter {
  const SongFilter({this.key, this.slowest, this.fastest, this.format});

  /// The key; C also finds nothing in A minor.
  final String? key;
  final int? slowest;
  final int? fastest;
  final SongFormat? format;

  bool get isEmpty =>
      key == null && slowest == null && fastest == null && format == null;

  bool matches(Song s, Set<String> withPdf) {
    if (key != null && !_sameKey(s.songKey, key!)) return false;
    if (slowest != null && (s.bpm == null || s.bpm! < slowest!)) return false;
    if (fastest != null && (s.bpm == null || s.bpm! > fastest!)) return false;
    return format == null ||
        songFormats(s, pdf: withPdf.contains(s.id)).contains(format);
  }

  /// "Bb" and "A#" are one key.
  static bool _sameKey(String? a, String b) =>
      a != null &&
      a.trim().isNotEmpty &&
      (a.trim() == b ||
          semitonesBetween(a, b) == 0 &&
              Chord.tryParse(a)?.simplified().quality ==
                  Chord.tryParse(b)?.simplified().quality);
}

final songFilterProvider =
    StateProvider<SongFilter>((ref) => const SongFilter());

/// The keys that occur in the library, in the order of the notes.
final songKeysProvider = Provider<List<String>>((ref) {
  final keys = {
    for (final s in ref.watch(songsStreamProvider).value ?? const <Song>[])
      if ((s.songKey ?? '').trim().isNotEmpty) s.songKey!.trim(),
  }.toList();
  int at(String k) => semitonesBetween('C', k);
  return keys
    ..sort((a, b) => at(a) != at(b) ? at(a) - at(b) : a.compareTo(b));
});

/// What is searched, by song: made once and again only for songs that changed,
/// so typing stays quick with a large library.
final songHaystacksProvider = Provider<Map<String, String>>((ref) {
  final cache = ref.watch(_haystackCacheProvider);
  final songs = ref.watch(songsStreamProvider).value ?? const <Song>[];
  final out = <String, String>{};
  for (final s in songs) {
    final before = cache[s.id];
    out[s.id] = (before != null && _sameText(before.$1, s))
        ? before.$2
        : songHaystack(s);
    if (before == null || !identical(before.$1, s)) {
      cache[s.id] = (s, out[s.id]!);
    }
  }
  return out;
});

final _haystackCacheProvider =
    Provider<Map<String, (Song, String)>>((ref) => {});

bool _sameText(Song a, Song b) =>
    a.updatedAt == b.updatedAt &&
    a.title == b.title &&
    a.artist == b.artist &&
    a.songKey == b.songKey &&
    a.bodyChordPro.length == b.bodyChordPro.length;

/// The chosen songs while several are chosen; null = none are.
final songSelectionProvider = StateProvider<Set<String>?>((ref) => null);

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

/// The groups that are private libraries, one per server at most. No page shows
/// them: what is in there is the person's own.
final libraryGroupsProvider = StreamProvider<Set<String>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.workspaces).join([
    innerJoin(db.organizations,
        db.organizations.id.equalsExp(db.workspaces.organizationId)),
  ])
    ..where(db.organizations.personal.equals(true));
  return query
      .watch()
      .map((rows) => {for (final r in rows) r.readTable(db.workspaces).id});
});

/// Raw stream of non-archived, non-deleted songs.
final songsStreamProvider = StreamProvider<List<Song>>((ref) {
  return ref
      .watch(songRepositoryProvider)
      .watchSongs()
      .map((songs) => [for (final s in songs) s.asOwn]);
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
  final filter = ref.watch(songFilterProvider);
  final group = ref.watch(currentGroupProvider);
  final groupSongs = group == null || group == personalSongs
      ? null
      : ref.watch(songsOfGroupProvider(group)).value;

  final played = sort == SongSort.longAgo || sort == SongSort.often
      ? ref.watch(playedProvider).value ?? const <String, Played>{}
      : const <String, Played>{};

  return asyncSongs.whenData((songs) {
    var list = songs;
    if (group == personalSongs) {
      list = list.where((s) => s.serverId == null).toList();
    } else if (group == null) {
      // Editions of an own song stand under it, see [SongCard].
      final bundled = ref.watch(bundledIdsProvider);
      list = list.where((s) => !bundled.contains(s.id)).toList();
    } else {
      list = list
          .where((s) =>
              groupSongs?.contains((s.serverId ?? '', s.remoteId ?? '')) ??
              false)
          .toList();
    }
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
    if (!filter.isEmpty) {
      final pdf = ref.watch(songsWithPdfProvider).value ?? const <String>{};
      list = list.where((s) => filter.matches(s, pdf)).toList();
    }
    if (query.isNotEmpty) {
      final texts = ref.watch(songHaystacksProvider);
      list = list
          .where((s) => matchesQuery(texts[s.id] ?? songHaystack(s), query))
          .toList();
    }
    var sorted = [...list];
    switch (sort) {
      case SongSort.titleAsc:
        final keys = {for (final s in sorted) s.id: sortKey(s.title)};
        sorted.sort((a, b) => compareSortKeys(keys[a.id]!, keys[b.id]!));
      case SongSort.artistAsc:
        // The songs of one artist by title.
        final keys = {
          for (final s in sorted)
            s.id: (sortKey(s.artist ?? ''), sortKey(s.title)),
        };
        sorted.sort((a, b) {
          final (x, y) = (keys[a.id]!, keys[b.id]!);
          final by = compareSortKeys(x.$1, y.$1);
          return by != 0 ? by : compareSortKeys(x.$2, y.$2);
        });
      case SongSort.recent:
        sorted.sort((a, b) => (b.updatedAt ?? DateTime(0))
            .compareTo(a.updatedAt ?? DateTime(0)));
      case SongSort.difficulty:
        sorted.sort((a, b) => (a.difficulty ?? 0).compareTo(b.difficulty ?? 0));
      case SongSort.longAgo:
        sorted = longAgoFirst(sorted, played);
      case SongSort.often:
        sorted = oftenFirst(sorted, played);
    }
    return sorted;
  });
});

/// The group whose songs are open ("gerade geöffnete Gruppe"): the filter of
/// the library, the first choice when sharing, and whose default version is
/// shown. Null = everything.
final currentGroupProvider = StateProvider<String?>((ref) => null);

/// [currentGroupProvider] for "only my own songs".
const String personalSongs = 'local';

/// The songs a group sees, as (server, remote id).
final songsOfGroupProvider =
    StreamProvider.family<Set<(String, String)>, String>((ref, id) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.songShares).join([
    innerJoin(
      db.workspaces,
      db.workspaces.organizationId.equalsExp(db.songShares.organizationId),
    ),
  ])
    ..where(db.workspaces.id.equals(id) &
        db.songShares.deleted.equals(false) &
        (db.songShares.allGroups.equals(true) |
            db.songShares.workspaceId.equals(id)));
  return query.watch().map((rows) => {
        for (final r in rows)
          (
            r.readTable(db.songShares).serverId!,
            r.readTable(db.songShares).songRemoteId,
          ),
      });
});

/// The song as stored, without any version.
final originalSongProvider =
    StreamProvider.family<Song?, String>((ref, id) {
  return ref
      .watch(songRepositoryProvider)
      .watchSong(id)
      .map((song) => song?.asOwn);
});

/// Which song to show, and how: [version] null = the usual choice
/// ([chooseVersion]), [keyOverride] = the key of a setlist entry.
typedef SongRequest = ({String songId, String? version, String? keyOverride});

/// A song with its version applied.
final songVersionViewProvider =
    Provider.family<AsyncValue<SongVersionView?>, SongRequest>((ref, r) {
  final song = ref.watch(originalSongProvider(r.songId));
  final versions = ref.watch(songVersionsProvider(r.songId));
  final attachments = ref.watch(songAttachmentsProvider(r.songId)).value;
  final group = ref.watch(currentGroupProvider);
  // Wait for the versions, or the original would flash up first.
  if (song.hasValue && !versions.hasValue && !versions.hasError) {
    return const AsyncLoading();
  }
  return song.whenData((song) {
    if (song == null) return null;
    final version = chooseVersion(
      song,
      versions.value ?? const [],
      requested: r.version,
      currentGroup: group,
    );
    // Text and notes of a joined song may be written in different keys. The key
    // of a setlist counts for both, so the notes have a shorter or longer way.
    final apart = (version?.scoreDoc ?? '').isEmpty && r.keyOverride != null
        ? ref.watch(mergeShiftProvider(r.songId)).value ?? 0
        : 0;
    final file =
        attachments?.where((a) => a.kind == 'score').lastOrNull?.sha256;
    return viewSong(
      song,
      version,
      keyOverride: r.keyOverride,
      scoreId: (version?.scoreDoc ?? '').isEmpty ? file : null,
      notesApart: apart,
    );
  });
});

/// By how many semitones the notes of a joined song are above its text.
final mergeShiftProvider = StreamProvider.family<int, String>((ref, id) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.songMerges)..where((t) => t.songId.equals(id)))
      .watchSingleOrNull()
      .map((m) => m?.shift ?? 0);
});

SongRequest songRequest(String id, {String? version, String? keyOverride}) =>
    (songId: id, version: version, keyOverride: keyOverride);

/// Where the capo is for the person: [usual] is what the version says, [own]
/// whether they chose something else.
typedef SongCapo = ({int fret, int usual, bool own, SongVersion? version});

final songCapoProvider = Provider.family<SongCapo, SongRequest>((ref, r) {
  final view = ref.watch(songViewProvider(r.songId)).value ?? const SongView();
  final version =
      ref.watch(songVersionViewProvider(r).select((v) => v.value?.version));
  if (version == null) {
    return (fret: view.capo, usual: 0, own: false, version: null);
  }
  final own = view.capos[version.id];
  return (
    fret: own ?? version.capo,
    usual: version.capo,
    own: own != null && own != version.capo,
    version: version,
  );
});

/// Moves the person's capo. In a version of their own that is what it says.
Future<void> setSongCapo(WidgetRef ref, SongRequest r, int fret) async {
  final version = ref.read(songCapoProvider(r)).version;
  if (version != null && version.workspaceId == null) {
    return keepSongCapo(ref, r, fret);
  }
  await ref.read(songViewProvider(r.songId).notifier).setCapo(
        fret == version?.capo ? null : fret,
        version: version?.id,
      );
}

/// Makes [fret] what the version says, for everyone who sees it.
Future<void> keepSongCapo(WidgetRef ref, SongRequest r, int fret) async {
  final version = ref.read(songCapoProvider(r)).version;
  if (version == null) return;
  await ref
      .read(songRepositoryProvider)
      .updateVersion(version.id, SongVersionsCompanion(capo: Value(fret)));
  await ref
      .read(songViewProvider(r.songId).notifier)
      .setCapo(null, version: version.id);
}

/// The song as it is played: with the version in use applied.
final songProvider = Provider.family<AsyncValue<Song?>, String>((ref, id) {
  return ref
      .watch(songVersionViewProvider(songRequest(id)))
      .whenData((v) => v?.song);
});

final songSectionsProvider =
    StreamProvider.family<List<SongSection>, String>((ref, songId) {
  return ref.watch(songRepositoryProvider).watchSections(songId);
});

final songVersionsProvider =
    StreamProvider.family<List<SongVersion>, String>((ref, songId) {
  final library = ref.watch(libraryGroupsProvider).value ?? const {};
  return ref
      .watch(songRepositoryProvider)
      .watchVersions(songId)
      .map((versions) => [
            for (final v in versions)
              library.contains(v.workspaceId)
                  ? v.copyWith(workspaceId: const Value(null))
                  : v,
          ]);
});

final songAttachmentsProvider =
    StreamProvider.family<List<SongAttachment>, String>((ref, songId) {
  final library = ref.watch(libraryGroupsProvider).value ?? const {};
  return ref
      .watch(songRepositoryProvider)
      .watchAttachments(songId)
      .map((files) => [
            for (final a in files)
              library.contains(a.workspaceId)
                  ? a.copyWith(workspaceId: const Value(null))
                  : a,
          ]);
});

final songCommentsProvider =
    StreamProvider.family<List<SongComment>, String>((ref, songId) {
  return ref.watch(songRepositoryProvider).watchComments(songId);
});

final songVoicesProvider =
    StreamProvider.family<List<SongVoice>, String>((ref, songId) {
  return ref.watch(songRepositoryProvider).watchVoices(songId);
});

/// The [SongScore] of the version in use, in its key; null when the song is
/// chord-only. Backs the Verovio notation view, tab and chord lenses.
final songScoreProvider =
    Provider.family<AsyncValue<SongScore?>, String>((ref, songId) {
  return ref.watch(songRequestScoreProvider(songRequest(songId)));
});

/// The same for a setlist entry.
final songRequestScoreProvider =
    Provider.family<AsyncValue<SongScore?>, SongRequest>((ref, r) {
  final source = ref.watch(songVersionViewProvider(r)
      .select((v) => v.whenData((x) => (x?.scoreDoc, x?.scoreTranspose ?? 0))));
  return source.whenData((s) {
    final (doc, semitones) = s;
    if (doc == null || doc.isEmpty) return null;
    try {
      return transposeScore(decodeSongScore(doc), semitones);
    } catch (_) {
      return null;
    }
  });
});

/// Denormalized per-part rows for the toggle/lens UI ("one song, many lenses").
final songPartsProvider =
    StreamProvider.family<List<SongPart>, String>((ref, songId) {
  return ref.watch(songRepositoryProvider).watchSongParts(songId);
});

/// Songs with a PDF attached; the other formats are in the song itself.
final songsWithPdfProvider = StreamProvider<Set<String>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final a = db.songAttachments;
  final query = db.selectOnly(a, distinct: true)
    ..addColumns([a.songId])
    ..where(a.kind.equals('pdf') & a.deleted.equals(false));
  return query.watch().map((rows) => {for (final r in rows) r.read(a.songId)!});
});

/// Whether there is anything to read: an imported score may leave nothing but
/// directives such as the title.
bool hasChordProText(String body) => body.split('\n').any((line) {
      final l = line.trim();
      return l.isNotEmpty && !l.startsWith('{') && !l.startsWith('#');
    });

/// What [song] is there as, in the order of the reader's tabs.
Set<SongFormat> songFormats(Song song, {required bool pdf}) => {
      if ((song.scoreDoc ?? '').isNotEmpty) SongFormat.musicXml,
      if (hasChordProText(song.bodyChordPro)) SongFormat.chordPro,
      if (pdf) SongFormat.pdf,
    };

final songFormatsProvider = Provider.autoDispose.family<Set<SongFormat>, Song>(
  (ref, song) => songFormats(
    song,
    pdf: ref.watch(songsWithPdfProvider
        .select((s) => s.value?.contains(song.id) ?? false)),
  ),
);
