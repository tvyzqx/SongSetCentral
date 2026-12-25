import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart'
    show setlistGroupsProvider;
import 'package:songsetcentral/features/songs/data/version_providers.dart';

/// The person on this device where no group is involved.
const String localUser = 'local-user';

/// Where something of [workspaceId] lives: the server of the group and the
/// person's account there, or this device only.
Future<({String? serverId, String me})> placeOf(
    AppDatabase db, String workspaceId) async {
  final g = await (db.select(db.workspaces)
        ..where((t) => t.id.equals(workspaceId)))
      .getSingleOrNull();
  if (g?.serverId == null) return (serverId: null, me: localUser);
  final s = await (db.select(db.servers)
        ..where((t) => t.id.equals(g!.serverId!)))
      .getSingleOrNull();
  return (serverId: g!.serverId, me: s?.userId ?? localUser);
}

/// Whether the person may plan for [workspaceId]: their own things always, in a
/// group as its leader or planner. The server checks it again.
final mayPlanProvider = Provider.family<bool, String>((ref, workspaceId) =>
    ref.watch(setlistGroupsProvider).any((g) => g.id == workspaceId) ||
    !(ref.watch(groupsProvider).value ?? const [])
        .any((g) => g.id == workspaceId));

final groupNameProvider = Provider.family<String?, String>((ref, id) => ref
    .watch(groupsProvider)
    .value
    ?.where((g) => g.id == id)
    .firstOrNull
    ?.name);

/// What someone replied.
typedef Reply = ({String name, bool me, String status, String note});

/// Replies to a date or a rehearsal with names, and who has not replied.
class Replies {
  const Replies(this.all, this.open);

  final List<Reply> all;
  final List<String> open;

  int count(String status) => all.where((r) => r.status == status).length;
  Reply? get mine => all.where((r) => r.me).firstOrNull;
}

class ReplyRepository {
  ReplyRepository(this._db);

  final AppDatabase _db;

  Stream<Replies> watch(String targetId, String workspaceId) {
    final replies = _db.select(_db.eventRsvps)
      ..where((t) => t.eventId.equals(targetId) & t.deleted.equals(false));
    return replies.watch().asyncMap((rows) async {
      final place = await placeOf(_db, workspaceId);
      final names = await memberNames(_db, workspaceId);
      final all = <Reply>[
        for (final r in rows)
          (
            name: names[r.userId] ?? '',
            me: r.userId == place.me,
            status: r.status,
            note: r.note ?? '',
          ),
      ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      final replied = {for (final r in rows) r.userId};
      return Replies(all, [
        for (final e in names.entries)
          if (!replied.contains(e.key)) e.value,
      ]..sort());
    });
  }

  /// Sets the person's own reply.
  Future<void> reply(String targetId, String workspaceId, String status,
      {String? note}) async {
    final place = await placeOf(_db, workspaceId);
    final now = DateTime.now();
    await _db.transaction(() async {
      final there = await (_db.select(_db.eventRsvps)
            ..where((t) =>
                t.eventId.equals(targetId) &
                t.userId.isIn([place.me, localUser]))
            ..limit(1))
          .getSingleOrNull();
      if (there == null) {
        await _db.into(_db.eventRsvps).insert(EventRsvpsCompanion.insert(
              id: newId(),
              eventId: targetId,
              userId: place.me,
              serverId: Value(place.serverId),
              status: Value(status),
              note: Value(note),
              dirty: const Value(true),
              createdAt: Value(now),
              updatedAt: Value(now),
            ));
        return;
      }
      await (_db.update(_db.eventRsvps)..where((t) => t.id.equals(there.id)))
          .write(EventRsvpsCompanion(
        status: Value(status),
        note: note == null ? const Value.absent() : Value(note),
        userId: Value(place.me),
        serverId: Value(place.serverId),
        deleted: const Value(false),
        dirty: const Value(true),
        updatedAt: Value(now),
      ));
    });
  }
}

/// Names of the members of a group, by their id on the server.
Future<Map<String, String>> memberNames(
    AppDatabase db, String workspaceId) async {
  final rows = await (db.select(db.workspaceMembers)
        ..where((t) =>
            t.workspaceId.equals(workspaceId) & t.deleted.equals(false)))
      .get();
  return {for (final m in rows) m.userId: m.displayName ?? ''};
}

final replyRepositoryProvider =
    Provider((ref) => ReplyRepository(ref.watch(appDatabaseProvider)));

/// Replies by (target, workspace).
final repliesProvider =
    StreamProvider.family<Replies, (String, String)>((ref, key) {
  // Members come and go; the names follow.
  ref.watch(groupsProvider);
  return ref.watch(replyRepositoryProvider).watch(key.$1, key.$2);
});
