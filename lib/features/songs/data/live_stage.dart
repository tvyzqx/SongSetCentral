import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/sync/stage_session.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/board.dart';
import 'package:songsetcentral/features/groups/group_screen.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart'
    show setlistGroupsProvider;
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';

/// Someone else who leads a group right now.
typedef LiveStage = ({StageSession session, String name, Song? song});

/// Who leads [groupId] at the moment; null = nobody, or the person themselves.
final liveStageProvider = Provider.family<LiveStage?, String>((ref, groupId) {
  final session = ref.watch(stageSessionProvider(groupId));
  if (session == null || !session.isLive(DateTime.now())) return null;
  if (ref.watch(stageLeaderProvider)?.group == groupId) return null;
  // Led from another device of the same person: that one may be followed, too.
  final name = ref
          .watch(groupMembersProvider(groupId))
          .value
          ?.where((m) => m.userId == session.leader)
          .firstOrNull
          ?.displayName ??
      '';
  return (
    session: session,
    name: name,
    song: ref.watch(songOfServerProvider((session.serverId, session.song))).value,
  );
});

/// The last thing the server said about a group's stage, also when it ended.
final stageSessionProvider =
    Provider.family<StageSession?, String>((ref, groupId) {
  final group = ref
      .watch(groupsProvider)
      .value
      ?.where((g) => g.id == groupId)
      .firstOrNull;
  if (group == null) return null;
  return ref.watch(
      stageSessionsProvider.select((s) => s[(group.serverId, group.remoteId)]));
});

/// A song by its id on a server.
final songOfServerProvider =
    StreamProvider.family<Song?, (String, String)>((ref, key) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.songs)
        ..where((t) =>
            t.serverId.equals(key.$1) &
            t.remoteId.equals(key.$2) &
            t.deleted.equals(false))
        ..limit(1))
      .watchSingleOrNull();
});

/// The entry of a set the leader is at, for its version and key.
final setlistItemOfServerProvider =
    StreamProvider.family<SetlistItem?, (String, String, String)>((ref, key) {
  final db = ref.watch(appDatabaseProvider);
  final (server, set, item) = key;
  final query = db.select(db.setlistItems).join([
    innerJoin(db.setlists, db.setlists.id.equalsExp(db.setlistItems.setlistId)),
  ])
    ..where(db.setlists.serverId.equals(server) &
        db.setlists.remoteId.equals(set) &
        db.setlistItems.deleted.equals(false));
  return query.watch().map((rows) => rows
      .map((r) => r.readTable(db.setlistItems))
      .where((i) => i.id.split('/').last == item)
      .firstOrNull);
});

/// The groups the person can lead through [songId].
final leadableGroupsProvider =
    Provider.family<List<Workspace>, String>((ref, songId) {
  final song = ref.watch(originalSongProvider(songId)).value;
  if (song == null || song.serverId == null) return const [];
  final planned = {for (final g in ref.watch(setlistGroupsProvider)) g.id};
  return [
    for (final g in ref.watch(songGroupsProvider(song)).value ?? const [])
      if (planned.contains(g.id) && ref.watch(groupWorkProvider(g.id))) g,
  ];
});
