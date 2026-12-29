import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/sync/private_library.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/group_rules.dart';
import 'package:songsetcentral/features/songs/data/version_rights.dart';

/// All groups on this device, by name.
final groupsProvider = StreamProvider<List<Workspace>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.workspaces)
        ..where((t) =>
            t.deleted.equals(false) &
            t.serverId.isNotNull() &
            // The private library is no group.
            t.organizationId.isNotInQuery(db.selectOnly(db.organizations)
              ..addColumns([db.organizations.id])
              ..where(db.organizations.personal.equals(true))))
        ..orderBy([(t) => OrderingTerm(expression: t.name)]))
      .watch();
});

final organizationsProvider = StreamProvider<List<Organization>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.organizations)
        ..where((t) => t.deleted.equals(false) & t.personal.equals(false))
        ..orderBy([(t) => OrderingTerm(expression: t.name)]))
      .watch();
});

final organizationProvider = Provider.family<Organization?, String?>(
  (ref, id) => ref
      .watch(organizationsProvider)
      .value
      ?.where((o) => o.id == id)
      .firstOrNull,
);

/// The groups that see [songId], or that play it because it is shared with
/// everyone. Empty for personal songs.
final songGroupsProvider =
    StreamProvider.family<List<Workspace>, Song>((ref, song) {
  final db = ref.watch(appDatabaseProvider);
  final groups = ref.watch(groupsProvider).value ?? const [];
  if (song.serverId == null || song.remoteId == null) {
    return Stream.value(const []);
  }
  return (db.select(db.songShares)
        ..where((t) =>
            t.serverId.equals(song.serverId!) &
            t.songRemoteId.equals(song.remoteId!) &
            t.deleted.equals(false)))
      .watch()
      .map((shares) {
    final all = shares.any((s) => s.allGroups);
    final ids = {for (final s in shares) s.workspaceId};
    return [
      for (final g in groups)
        if (g.organizationId == song.organizationId &&
            (all || ids.contains(g.id)))
          g,
    ];
  });
});

final versionRightsProvider = Provider.family<VersionRights, SongVersion>(
  (ref, version) {
    final group = ref
        .watch(groupsProvider)
        .value
        ?.where((g) => g.id == version.workspaceId)
        .firstOrNull;
    return VersionRights.of(
      version,
      group: group,
      organization: ref.watch(organizationProvider(group?.organizationId)),
    );
  },
);

/// Whether the person may change the song itself: always when it is personal,
/// on a server as librarian or admin, or as the leader who created it.
final songEditableProvider = Provider.family<bool, Song>((ref, song) {
  if (song.isPersonal) return true;
  final role = ref.watch(organizationProvider(song.organizationId))?.myRole;
  if (role == 'admin' || role == 'librarian') return true;
  final db = ref.watch(ownSongProvider(song.id)).value ?? false;
  return db;
});

/// Whether the person may copy [song] of a group for themselves: who may change
/// it, and otherwise what one of their groups that has it allows.
final songCopyableProvider = Provider.family<bool, Song>((ref, song) {
  if (song.isPersonal) return false;
  final organization = ref.watch(organizationProvider(song.organizationId));
  if (copiesRule(organization) == false) return false;
  if (ref.watch(songEditableProvider(song))) return true;
  return (ref.watch(songGroupsProvider(song)).value ?? const [])
      .any((g) => g.myRole != null && mayCopyFrom(g, organization));
});

/// Whether the signed-in person created the song and leads a group: leaders
/// maintain their own songs.
final ownSongProvider = StreamProvider.family<bool, String>((ref, id) {
  final db = ref.watch(appDatabaseProvider);
  final groups = ref.watch(groupsProvider).value ?? const [];
  final query = db.select(db.songs).join([
    innerJoin(db.servers, db.servers.id.equalsExp(db.songs.serverId)),
  ])
    ..where(db.songs.id.equals(id) &
        db.songs.ownerUserId.equalsExp(db.servers.userId));
  return query.watch().map((rows) =>
      rows.isNotEmpty &&
      groups.any((g) =>
          g.myRole == 'admin' &&
          g.organizationId == rows.first.readTable(db.songs).organizationId));
});
