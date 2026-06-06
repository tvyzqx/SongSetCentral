import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/db/app_database.dart';

/// Offline-first access to setlists and their ordered items. Surfaces the
/// Smart-Setlist analysis engine (`core/music/setlist_analysis.dart`) via the
/// builder UI. Multi-user workspaces arrive in Phase 6/8; until then everything
/// lives in the [localWorkspace] bucket.
class SetlistRepository {
  SetlistRepository(this._db);

  final AppDatabase _db;

  /// Local-only workspace bucket used until multi-user workspaces exist.
  static const localWorkspace = 'local';

  // ---- Setlists ----

  Stream<List<Setlist>> watchSetlists() {
    final query = _db.select(_db.setlists)
      ..where((t) => t.deleted.equals(false))
      ..orderBy([(t) => OrderingTerm(expression: t.name)]);
    return query.watch();
  }

  Stream<Setlist?> watchSetlist(String id) {
    return (_db.select(_db.setlists)..where((t) => t.id.equals(id)))
        .watchSingleOrNull();
  }

  Future<String> createSetlist({
    required String name,
    String? eventId,
    String workspaceId = localWorkspace,
  }) async {
    final id = newId();
    final now = DateTime.now();
    await _db.into(_db.setlists).insert(
          SetlistsCompanion.insert(
            id: id,
            workspaceId: workspaceId,
            eventId: Value(eventId),
            name: name,
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    return id;
  }

  /// Setlists attached to [eventId] (the event's running orders).
  Stream<List<Setlist>> watchSetlistsForEvent(String eventId) {
    final query = _db.select(_db.setlists)
      ..where((t) => t.eventId.equals(eventId) & t.deleted.equals(false))
      ..orderBy([(t) => OrderingTerm(expression: t.name)]);
    return query.watch();
  }

  /// Links a setlist to an event (or unlinks when [eventId] is null).
  Future<void> setEvent(String setlistId, String? eventId) async {
    await (_db.update(_db.setlists)..where((t) => t.id.equals(setlistId))).write(
      SetlistsCompanion(
        eventId: Value(eventId),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> renameSetlist(String id, String name) async {
    await (_db.update(_db.setlists)..where((t) => t.id.equals(id))).write(
      SetlistsCompanion(
        name: Value(name),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteSetlist(String id) async {
    await _db.transaction(() async {
      final now = DateTime.now();
      await (_db.update(_db.setlists)..where((t) => t.id.equals(id))).write(
        SetlistsCompanion(
          deleted: const Value(true),
          dirty: const Value(true),
          updatedAt: Value(now),
        ),
      );
      await (_db.update(_db.setlistItems)
            ..where((t) => t.setlistId.equals(id)))
          .write(
        SetlistItemsCompanion(
          deleted: const Value(true),
          dirty: const Value(true),
          updatedAt: Value(now),
        ),
      );
    });
  }

  // ---- Items ----

  Stream<List<SetlistItem>> watchItems(String setlistId) {
    final query = _db.select(_db.setlistItems)
      ..where((t) => t.setlistId.equals(setlistId) & t.deleted.equals(false))
      ..orderBy([(t) => OrderingTerm(expression: t.position)]);
    return query.watch();
  }

  /// Appends a song to the end of the setlist. Song metadata (key, duration)
  /// stays referenced by [songId]; per-setlist overrides can be set later.
  Future<String> addSong(String setlistId, String songId) async {
    final id = newId();
    final now = DateTime.now();
    final nextPos = await _nextPosition(setlistId);
    await _db.into(_db.setlistItems).insert(
          SetlistItemsCompanion.insert(
            id: id,
            setlistId: setlistId,
            songId: Value(songId),
            position: Value(nextPos),
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    return id;
  }

  Future<void> removeItem(String itemId) async {
    await (_db.update(_db.setlistItems)..where((t) => t.id.equals(itemId)))
        .write(
      SetlistItemsCompanion(
        deleted: const Value(true),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Persists a new ordering. [orderedIds] is the full item list in the new
  /// order; each row's `position` is rewritten to its index.
  Future<void> reorderItems(List<String> orderedIds) async {
    await _db.transaction(() async {
      final now = DateTime.now();
      for (var i = 0; i < orderedIds.length; i++) {
        await (_db.update(_db.setlistItems)
              ..where((t) => t.id.equals(orderedIds[i])))
            .write(
          SetlistItemsCompanion(
            position: Value(i),
            dirty: const Value(true),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  Future<int> _nextPosition(String setlistId) async {
    final items = await (_db.select(_db.setlistItems)
          ..where((t) =>
              t.setlistId.equals(setlistId) & t.deleted.equals(false)))
        .get();
    if (items.isEmpty) return 0;
    return items.map((e) => e.position).reduce((a, b) => a > b ? a : b) + 1;
  }
}

final setlistRepositoryProvider = Provider<SetlistRepository>(
  (ref) => SetlistRepository(ref.watch(appDatabaseProvider)),
);

final setlistsStreamProvider = StreamProvider<List<Setlist>>(
  (ref) => ref.watch(setlistRepositoryProvider).watchSetlists(),
);

final setlistProvider =
    StreamProvider.family<Setlist?, String>((ref, id) {
  return ref.watch(setlistRepositoryProvider).watchSetlist(id);
});

final setlistItemsProvider =
    StreamProvider.family<List<SetlistItem>, String>((ref, setlistId) {
  return ref.watch(setlistRepositoryProvider).watchItems(setlistId);
});

final setlistsForEventProvider =
    StreamProvider.family<List<Setlist>, String>((ref, eventId) {
  return ref.watch(setlistRepositoryProvider).watchSetlistsForEvent(eventId);
});
