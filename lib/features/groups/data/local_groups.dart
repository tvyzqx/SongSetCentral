import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/db/app_database.dart';

/// Groups on this device: they only sort what is the person's own. Their ids
/// are never a workspace: what expects a group of a server must not get one.

/// What a group on this device can hold.
enum LocalKind { song, set, event, rehearsal }

class LocalGroupRepository {
  LocalGroupRepository(this._db);

  final AppDatabase _db;

  Stream<List<LocalGroup>> watchGroups() => (_db.select(_db.localGroups)
        ..orderBy([(t) => OrderingTerm(expression: t.name.lower())]))
      .watch();

  Stream<List<LocalGroupItem>> watchItems() =>
      _db.select(_db.localGroupItems).watch();

  Future<List<LocalGroupItem>> items() => _db.select(_db.localGroupItems).get();

  Future<String> create(String name) async {
    final id = newId();
    await _db.into(_db.localGroups).insert(LocalGroupsCompanion.insert(
        id: id, name: name.trim(), createdAt: DateTime.now()));
    return id;
  }

  Future<void> rename(String id, String name) =>
      (_db.update(_db.localGroups)..where((t) => t.id.equals(id)))
          .write(LocalGroupsCompanion(name: Value(name.trim())));

  /// Only the group goes; what was in it stays where it is.
  Future<void> delete(String id) => _db.transaction(() async {
        await (_db.delete(_db.localGroupItems)
              ..where((t) => t.groupId.equals(id)))
            .go();
        await (_db.delete(_db.localGroups)..where((t) => t.id.equals(id))).go();
      });

  /// A group that was deleted meanwhile gets nothing.
  Future<void> add(String groupId, LocalKind kind, Iterable<String> ids) =>
      _db.transaction(() async {
        final there = await (_db.select(_db.localGroups)
              ..where((t) => t.id.equals(groupId)))
            .getSingleOrNull();
        if (there == null) return;
        await _db.batch((b) => b.insertAll(
              _db.localGroupItems,
              [
                for (final id in ids)
                  LocalGroupItemsCompanion.insert(
                      groupId: groupId, kind: kind.name, itemId: id),
              ],
              mode: InsertMode.insertOrIgnore,
            ));
      });

  /// What is made from [from] belongs where that is.
  Future<void> addLike(LocalKind kind, {required String from, required String to}) =>
      copyLocalGroups(_db, from: from, to: to, kind: kind);

  Future<void> remove(String groupId, LocalKind kind, Iterable<String> ids) =>
      (_db.delete(_db.localGroupItems)
            ..where((t) =>
                t.groupId.equals(groupId) &
                t.kind.equals(kind.name) &
                t.itemId.isIn(ids)))
          .go();
}

/// Lets [to] be in every group [from] is in: two songs that become one, or a
/// copy of a set.
Future<void> copyLocalGroups(AppDatabase db,
        {required String from,
        required String to,
        LocalKind kind = LocalKind.song}) =>
    db.customUpdate(
      'INSERT OR IGNORE INTO local_group_items (group_id, kind, item_id) '
      'SELECT group_id, kind, ? FROM local_group_items '
      'WHERE kind = ? AND item_id = ?',
      variables: [Variable(to), Variable(kind.name), Variable(from)],
      updates: {db.localGroupItems},
      updateKind: UpdateKind.insert,
    );

final localGroupRepositoryProvider =
    Provider((ref) => LocalGroupRepository(ref.watch(appDatabaseProvider)));

/// The groups on this device, by name.
final localGroupsProvider = StreamProvider<List<LocalGroup>>(
    (ref) => ref.watch(localGroupRepositoryProvider).watchGroups());

final localGroupProvider = Provider.family<LocalGroup?, String?>((ref, id) => ref
    .watch(localGroupsProvider)
    .value
    ?.where((g) => g.id == id)
    .firstOrNull);

final _localItemsProvider = StreamProvider<List<LocalGroupItem>>(
    (ref) => ref.watch(localGroupRepositoryProvider).watchItems());

/// The ids of one kind in a group. What was deleted or went to a server is
/// still named here; lists show only what is the person's own.
final localGroupIdsProvider =
    Provider.family<Set<String>, (String, LocalKind)>((ref, key) => {
          for (final i in ref.watch(_localItemsProvider).value ??
              const <LocalGroupItem>[])
            if (i.groupId == key.$1 && i.kind == key.$2.name) i.itemId,
        });

/// The groups on this device something is in.
final localGroupsOfProvider =
    Provider.family<List<LocalGroup>, (LocalKind, String)>((ref, key) {
  final ids = {
    for (final i
        in ref.watch(_localItemsProvider).value ?? const <LocalGroupItem>[])
      if (i.kind == key.$1.name && i.itemId == key.$2) i.groupId,
  };
  return [
    for (final g in ref.watch(localGroupsProvider).value ?? const <LocalGroup>[])
      if (ids.contains(g.id)) g,
  ];
});
