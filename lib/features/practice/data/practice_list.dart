import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

/// The personal practice list: references to songs of the library, on this
/// device only — no group sees it. It is one [PracticePlans] row whose items
/// are the songs; how well a song is known is the song's mastery level, the
/// target tempo is the song's unless the entry has its own.
class PracticeListRepository {
  PracticeListRepository(this._db);

  final AppDatabase _db;

  static const listId = 'practice-list';

  /// The own target tempos, by song; the others are practised at the song's.
  Stream<Map<String, int>> watchTempos() => (_db.select(_db.practicePlanItems)
        ..where((t) =>
            t.planId.equals(listId) &
            t.songId.isNotNull() &
            t.tempoBpm.isNotNull() &
            t.deleted.equals(false)))
      .watch()
      .map((rows) => {for (final r in rows) r.songId!: r.tempoBpm!});

  Future<int?> tempoOf(String songId) async => (await (_db
              .select(_db.practicePlanItems)
            ..where((t) =>
                t.planId.equals(listId) &
                t.songId.equals(songId) &
                t.deleted.equals(false))
            ..limit(1))
          .getSingleOrNull())
      ?.tempoBpm;

  /// Sets the tempo to reach; null goes back to the song's.
  Future<void> setTempo(String songId, int? bpm) =>
      (_db.update(_db.practicePlanItems)
            ..where((t) =>
                t.planId.equals(listId) &
                t.songId.equals(songId) &
                t.deleted.equals(false)))
          .write(PracticePlanItemsCompanion(
        tempoBpm: Value(bpm),
        updatedAt: Value(DateTime.now()),
      ));

  Stream<List<String>> watchSongIds() {
    final query = _db.select(_db.practicePlanItems)
      ..where((t) =>
          t.planId.equals(listId) &
          t.songId.isNotNull() &
          t.deleted.equals(false))
      ..orderBy([(t) => OrderingTerm(expression: t.position)]);
    return query.watch().map((rows) => [for (final r in rows) r.songId!]);
  }

  /// Adds songs at the end; one that is there already stays where it is.
  Future<void> add(Iterable<String> songIds) => _db.transaction(() async {
        final now = DateTime.now();
        await _db.into(_db.practicePlans).insert(
              PracticePlansCompanion.insert(
                id: listId,
                title: '',
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
              mode: InsertMode.insertOrIgnore,
            );
        final items = await (_db.select(_db.practicePlanItems)
              ..where((t) => t.planId.equals(listId) & t.deleted.equals(false)))
            .get();
        final there = {for (final i in items) i.songId};
        var position =
            items.fold(-1, (int m, i) => i.position > m ? i.position : m);
        for (final songId in songIds) {
          if (!there.add(songId)) continue;
          await _db.into(_db.practicePlanItems).insert(
                PracticePlanItemsCompanion.insert(
                  id: newId(),
                  planId: listId,
                  songId: Value(songId),
                  position: Value(++position),
                  createdAt: Value(now),
                  updatedAt: Value(now),
                ),
              );
        }
      });

  Future<void> remove(String songId) => (_db.update(_db.practicePlanItems)
        ..where((t) => t.planId.equals(listId) & t.songId.equals(songId)))
      .write(PracticePlanItemsCompanion(
        deleted: const Value(true),
        updatedAt: Value(DateTime.now()),
      ));
}

final practiceListRepositoryProvider = Provider<PracticeListRepository>(
  (ref) => PracticeListRepository(ref.watch(appDatabaseProvider)),
);

final practiceSongIdsProvider = StreamProvider<List<String>>(
  (ref) => ref.watch(practiceListRepositoryProvider).watchSongIds(),
);

final practiceTemposProvider = StreamProvider<Map<String, int>>(
  (ref) => ref.watch(practiceListRepositoryProvider).watchTempos(),
);

/// The songs of the list that are still in the library.
final practiceSongsProvider = Provider<List<Song>>((ref) {
  final ids = ref.watch(practiceSongIdsProvider).value ?? const [];
  final songs = ref.watch(songsStreamProvider).value ?? const [];
  final byId = {for (final s in songs) s.id: s};
  return [for (final id in ids) ?byId[id]];
});
