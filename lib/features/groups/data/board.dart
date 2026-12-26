import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/sync/sync_engine.dart' show groupWorkFeature;
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/data/version_rights.dart';

/// Whether the server of a group knows board, recordings, marks for all,
/// lineup, timetable and turning pages together (0.1.5). Not asked yet counts
/// as yes: what is made meanwhile waits on the device.
final groupWorkProvider = Provider.family<bool, String>((ref, groupId) {
  final group = ref
      .watch(groupsProvider)
      .value
      ?.where((g) => g.id == groupId)
      .firstOrNull;
  if (group?.serverId == null) return false;
  final features = ref.watch(serverFeaturesProvider(group!.serverId!)).value;
  return features == null || features.split(',').contains(groupWorkFeature);
});

final serverFeaturesProvider =
    StreamProvider.family<String?, String>((ref, serverId) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.servers)..where((t) => t.id.equals(serverId)))
      .watchSingleOrNull()
      .map((s) => s?.features);
});

/// Whether the person leads [groupId], as its leader or an admin of its
/// organization. The server checks it again.
final leadsGroupProvider = Provider.family<bool, String>((ref, groupId) {
  final group = ref
      .watch(groupsProvider)
      .value
      ?.where((g) => g.id == groupId)
      .firstOrNull;
  return group != null &&
      leadsGroup(group, ref.watch(organizationProvider(group.organizationId)));
});

/// A post with who has read it.
class BoardPost {
  const BoardPost({
    required this.post,
    required this.author,
    required this.read,
    required this.readers,
    required this.open,
  });

  final Post post;
  final String author;

  /// By the person; their own posts count as read.
  final bool read;

  /// Names of the others, as far as this person may know (leaders).
  final List<String> readers;
  final List<String> open;
}

/// The board of a group: leaders write, everyone reads and says so.
class BoardRepository {
  BoardRepository(this._db);

  final AppDatabase _db;

  Stream<List<BoardPost>> watch(String groupId) {
    // Both tables and the names of the members matter.
    return _db
        .customSelect(
          'SELECT 1',
          readsFrom: {_db.posts, _db.postReads, _db.workspaceMembers},
        )
        .watch()
        .asyncMap((_) => _load(groupId));
  }

  Future<List<BoardPost>> _load(String groupId) async {
    final posts = await (_db.select(_db.posts)
          ..where((t) => t.workspaceId.equals(groupId) & t.deleted.equals(false))
          ..orderBy([
            (t) => OrderingTerm(expression: t.pinned, mode: OrderingMode.desc),
            (t) => OrderingTerm(expression: t.postedAt, mode: OrderingMode.desc),
          ]))
        .get();
    if (posts.isEmpty) return const [];
    final place = await placeOf(_db, groupId);
    final names = await memberNames(_db, groupId);
    final reads = await (_db.select(_db.postReads)
          ..where((t) =>
              t.postId.isIn([for (final p in posts) p.id]) &
              t.deleted.equals(false)))
        .get();
    return [
      for (final p in posts)
        () {
          final by = {
            for (final r in reads)
              if (r.postId == p.id) r.userId,
          };
          final others = names.entries
              .where((e) => e.key != p.createdBy && e.key != place.me);
          return BoardPost(
            post: p,
            author: names[p.createdBy] ?? '',
            read: p.createdBy == place.me || by.contains(place.me),
            readers: [
              for (final e in others)
                if (by.contains(e.key)) e.value,
            ]..sort(),
            open: [
              for (final e in others)
                if (!by.contains(e.key)) e.value,
            ]..sort(),
          );
        }(),
    ];
  }

  Future<String> write(
    String groupId, {
    required String title,
    String body = '',
    bool pinned = false,
  }) async {
    final id = newId();
    final now = DateTime.now();
    final place = await placeOf(_db, groupId);
    await _db.into(_db.posts).insert(PostsCompanion.insert(
          id: id,
          workspaceId: groupId,
          serverId: Value(place.serverId),
          title: title.trim(),
          body: Value(body.trim().isEmpty ? null : body.trim()),
          pinned: Value(pinned),
          postedAt: Value(now),
          createdBy: Value(place.me),
          createdAt: Value(now),
          updatedAt: Value(now),
          dirty: const Value(true),
        ));
    return id;
  }

  Future<void> change(String id, PostsCompanion c) =>
      (_db.update(_db.posts)..where((t) => t.id.equals(id))).write(c.copyWith(
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ));

  Future<void> delete(String id) =>
      change(id, const PostsCompanion(deleted: Value(true)));

  Future<void> markRead(Post post) async {
    final place = await placeOf(_db, post.workspaceId);
    if (post.createdBy == place.me) return;
    await _db.transaction(() async {
      final there = await (_db.select(_db.postReads)
            ..where((t) => t.postId.equals(post.id) & t.userId.equals(place.me))
            ..limit(1))
          .get();
      if (there.isNotEmpty) return;
      final now = DateTime.now();
      await _db.into(_db.postReads).insert(PostReadsCompanion.insert(
            id: newId(),
            postId: post.id,
            userId: place.me,
            serverId: Value(place.serverId),
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ));
    });
  }
}

final boardRepositoryProvider =
    Provider((ref) => BoardRepository(ref.watch(appDatabaseProvider)));

final boardProvider = StreamProvider.family<List<BoardPost>, String>(
    (ref, groupId) => ref.watch(boardRepositoryProvider).watch(groupId));

/// How many posts of the group the person has not read.
final unreadPostsProvider = Provider.family<int, String>((ref, groupId) =>
    (ref.watch(boardProvider(groupId)).value ?? const [])
        .where((p) => !p.read)
        .length);
