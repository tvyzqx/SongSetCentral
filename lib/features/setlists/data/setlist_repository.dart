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
      ..orderBy([
        (t) => OrderingTerm(expression: t.pinned, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.name),
      ]);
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
    DateTime? gigDate,
  }) async {
    final id = newId();
    final now = DateTime.now();
    final group = await (_db.select(_db.workspaces)
          ..where((t) => t.id.equals(workspaceId)))
        .getSingleOrNull();
    await _db.into(_db.setlists).insert(
          SetlistsCompanion.insert(
            id: id,
            workspaceId: workspaceId,
            serverId: Value(group?.serverId),
            eventId: Value(eventId),
            gigDate: Value(gigDate),
            name: name,
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    return id;
  }

  /// A new set with the same entries, without date and place. [workspaceId]
  /// null = for whom the first one is.
  Future<String> duplicate(String id,
      {required String name, String? workspaceId, String? eventId}) =>
      _db.transaction(() async {
        final from = await (_db.select(_db.setlists)
              ..where((t) => t.id.equals(id)))
            .getSingle();
        final copy = await createSetlist(
          name: name,
          workspaceId: workspaceId ?? from.workspaceId,
          eventId: eventId,
        );
        for (final i in await items(id)) {
          await _db.into(_db.setlistItems).insert(i.toCompanion(false).copyWith(
                id: Value(newId()),
                setlistId: Value(copy),
                dirty: const Value(true),
              ));
        }
        return copy;
      });

  /// A template is not played itself, but copied for new sets.
  Future<void> setTemplate(String id, bool template) =>
      updateSetlist(id, SetlistsCompanion(template: Value(template)));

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

  /// Keeps the set on top of the lists, for the person on this device only:
  /// nothing to send, and the set itself does not count as changed.
  Future<void> setPinned(String id, bool pinned) =>
      (_db.update(_db.setlists)..where((t) => t.id.equals(id)))
          .write(SetlistsCompanion(pinned: Value(pinned)));

  /// Takes the set out of the lists, or back, for its whole group.
  Future<void> setArchived(String id, bool archived) =>
      updateSetlist(id, SetlistsCompanion(archived: Value(archived)));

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

  Stream<List<SetlistItem>> watchItems(String setlistId) =>
      _items(setlistId).watch();

  Future<List<SetlistItem>> items(String setlistId) =>
      _items(setlistId).get();

  SimpleSelectStatement<$SetlistItemsTable, SetlistItem> _items(
      String setlistId) {
    return _db.select(_db.setlistItems)
      ..where((t) => t.setlistId.equals(setlistId) & t.deleted.equals(false))
      ..orderBy([(t) => OrderingTerm(expression: t.position)]);
  }

  /// Marks the set as changed: its entries are sent with it, as one field.
  Future<void> _changed(String setlistId) async {
    await (_db.update(_db.setlists)..where((t) => t.id.equals(setlistId))).write(
      SetlistsCompanion(
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> _changedByItem(String itemId) async {
    final item = await (_db.select(_db.setlistItems)
          ..where((t) => t.id.equals(itemId)))
        .getSingleOrNull();
    if (item != null) await _changed(item.setlistId);
  }

  /// Appends a song to the end of the setlist. Song metadata (key, duration)
  /// stays referenced by [songId]; per-setlist overrides can be set later.
  Future<String> addSong(String setlistId, String songId) async {
    final id = newId();
    final now = DateTime.now();
    final nextPos = await _nextPosition(setlistId);
    final song = await (_db.select(_db.songs)
          ..where((t) => t.id.equals(songId)))
        .getSingleOrNull();
    await _db.into(_db.setlistItems).insert(
          SetlistItemsCompanion.insert(
            id: id,
            setlistId: setlistId,
            songId: Value(songId),
            songRemoteId: Value(song?.remoteId),
            position: Value(nextPos),
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    await _changed(setlistId);
    return id;
  }

  /// Adds a break or an announcement at the end, or below [after].
  Future<String> addBreak(
    String setlistId, {
    required String kind,
    required String label,
    String? note,
    int? seconds,
    String? after,
  }) =>
      _db.transaction(() async {
        final id = newId();
        final now = DateTime.now();
        final order = [for (final i in await items(setlistId)) i.id];
        await _db.into(_db.setlistItems).insert(
              SetlistItemsCompanion.insert(
                id: id,
                setlistId: setlistId,
                kind: Value(kind),
                label: Value(label),
                note: Value(note),
                durationSeconds: Value(seconds),
                position: Value(await _nextPosition(setlistId)),
                createdAt: Value(now),
                updatedAt: Value(now),
                dirty: const Value(true),
              ),
            );
        final at = after == null ? -1 : order.indexOf(after);
        await reorderItems(
            at < 0 ? [...order, id] : (order..insert(at + 1, id)));
        return id;
      });

  /// Changes an entry: its version, "today in another key", its note.
  Future<void> updateItem(String itemId, SetlistItemsCompanion patch) async {
    await (_db.update(_db.setlistItems)..where((t) => t.id.equals(itemId)))
        .write(patch.copyWith(updatedAt: Value(DateTime.now())));
    await _changedByItem(itemId);
  }

  /// Changes date and place.
  Future<void> updateSetlist(String id, SetlistsCompanion patch) async {
    await (_db.update(_db.setlists)..where((t) => t.id.equals(id))).write(
      patch.copyWith(
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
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
    await _changedByItem(itemId);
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
      if (orderedIds.isNotEmpty) await _changedByItem(orderedIds.first);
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

/// [SetlistItem.kind]: a break, or something that is said.
const String breakKind = 'pause';
const String talkKind = 'talk';

/// An entry that is not a song: a break or an announcement.
bool isSetlistBreak(SetlistItem i) =>
    i.songId == null &&
    i.songRemoteId == null &&
    (i.label != null || i.kind != null);

final setlistRepositoryProvider = Provider<SetlistRepository>(
  (ref) => SetlistRepository(ref.watch(appDatabaseProvider)),
);

final setlistsStreamProvider = StreamProvider<List<Setlist>>(
  (ref) => ref.watch(setlistRepositoryProvider).watchSetlists(),
);

/// Without those in the archive.
final activeSetlistsProvider = Provider<List<Setlist>>((ref) => [
      for (final s in ref.watch(setlistsStreamProvider).value ??
          const <Setlist>[])
        if (!s.archived && !s.template) s,
    ]);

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
