import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/db/app_database.dart';

/// Offline-first access to saved A/B loop regions (`loop_markers`) for a song.
class LoopRepository {
  LoopRepository(this._db);

  final AppDatabase _db;

  /// Saved loops for [songId], earliest start first.
  Stream<List<LoopMarker>> watchForSong(String songId) {
    final query = _db.select(_db.loopMarkers)
      ..where((t) => t.songId.equals(songId) & t.deleted.equals(false))
      ..orderBy([(t) => OrderingTerm(expression: t.startMs)]);
    return query.watch();
  }

  Future<String> addMarker({
    required String songId,
    required int startMs,
    required int endMs,
    String? label,
  }) async {
    final id = newId();
    final now = DateTime.now();
    await _db.into(_db.loopMarkers).insert(
          LoopMarkersCompanion.insert(
            id: id,
            songId: songId,
            label: Value(label),
            startMs: startMs,
            endMs: endMs,
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    return id;
  }

  Future<void> deleteMarker(String id) async {
    await (_db.update(_db.loopMarkers)..where((t) => t.id.equals(id))).write(
      LoopMarkersCompanion(
        deleted: const Value(true),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}

final loopRepositoryProvider = Provider<LoopRepository>(
  (ref) => LoopRepository(ref.watch(appDatabaseProvider)),
);

final songLoopsProvider =
    StreamProvider.family<List<LoopMarker>, String>(
  (ref, songId) => ref.watch(loopRepositoryProvider).watchForSong(songId),
);
