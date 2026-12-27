import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/sync/editions_sync.dart';
import 'package:songsetcentral/core/sync/sync_engine.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

/// What leaving a group does with its songs.
typedef LeavePlan = ({
  /// Go from this device, unless a copy is kept.
  List<Song> going,

  /// Stay as they are: the person's own ones, and those another group plays.
  List<Song> staying,
});

/// Keeps copies of a group's songs for someone who leaves it. A song is not
/// copied but becomes personal where it is, so that own sets, notes and pen
/// marks stay with it.
class GroupLeaver {
  GroupLeaver(this._db, this._files, this._songs);

  final AppDatabase _db;
  final FileStore _files;
  final SongRepository _songs;

  /// By the same rules as the sync, which takes away what is not seen any more.
  Future<LeavePlan> plan(Workspace group) async {
    final organization = await (_db.select(_db.organizations)
          ..where((t) => t.id.equals(group.organizationId ?? '')))
        .getSingleOrNull();
    final manages = const {'admin', 'librarian'}.contains(organization?.myRole);
    final others = {
      for (final g in await (_db.select(_db.workspaces)
            ..where((t) =>
                t.organizationId.equals(group.organizationId ?? '') &
                t.deleted.equals(false) &
                t.myRole.isNotNull()))
          .get())
        if (g.id != group.id) g.id,
    };
    final here = <String>{}, elsewhere = <String>{};
    for (final s in await (_db.select(_db.songShares)
          ..where((t) =>
              t.serverId.equals(group.serverId ?? '') &
              t.organizationId.equals(group.organizationId ?? '') &
              t.deleted.equals(false)))
        .get()) {
      if (s.workspaceId == group.id || s.allGroups) here.add(s.songRemoteId);
      if (s.allGroups || others.contains(s.workspaceId)) {
        elsewhere.add(s.songRemoteId);
      }
    }
    // Of these the person has their own one anyway.
    final editions = {
      for (final (_, _, s) in await editionsHere(_db)) s.id,
    };
    final going = <Song>[], staying = <Song>[];
    for (final s in await (_db.select(_db.songs)
          ..where((t) =>
              t.serverId.equals(group.serverId ?? '') &
              t.deleted.equals(false))
          ..orderBy([(t) => OrderingTerm(expression: t.title)]))
        .get()) {
      if (!here.contains(s.remoteId) || editions.contains(s.id)) continue;
      final stays = manages ||
          elsewhere.contains(s.remoteId) ||
          s.originInstance == ownSongOrigin;
      (stays ? staying : going).add(s);
    }
    return (going: going, staying: staying);
  }

  /// Makes [song] personal, with the version [wanted] ('' = the original, null
  /// = the one [group] plays). Files that are not on this device are missing
  /// then; gives how many.
  Future<int> keep(Song song, Workspace group, {String? wanted}) async {
    await keepVersion(song, group, wanted: wanted, choose: true);
    var missing = 0;
    for (final a in await (_db.select(_db.songAttachments)
          ..where((t) =>
              t.songId.equals(song.id) &
              t.deleted.equals(false) &
              // Recordings given to the group are the group's.
              t.workspaceId.isNull() &
              t.fileKey.like('${song.serverId}/%')))
        .get()) {
      final bytes = await _files.read(a.fileKey!);
      if (bytes == null) {
        missing++;
        continue;
      }
      final key = FileStore.newKey(FileStore.localSpace, a.fileKey!);
      await _files.write(key, bytes);
      await (_db.update(_db.songAttachments)..where((t) => t.id.equals(a.id)))
          .write(SongAttachmentsCompanion(fileKey: Value(key)));
      await _files.delete(a.fileKey!);
    }
    await makeSongPersonal(_db, song);
    return missing;
  }

  /// Copies a group's version of [song] as an own one, for a song that stays.
  /// With [choose] the song is shown with it from now on.
  Future<void> keepVersion(Song song, Workspace group,
      {String? wanted, bool choose = false}) async {
    final all = await _songs.getVersions(song.id);
    final version = chooseVersion(
      song,
      [
        for (final v in all)
          if (v.workspaceId == null || v.workspaceId == group.id) v,
      ],
      requested: wanted,
      currentGroup: group.id,
    );
    var id = version?.id;
    if (version != null && version.serverId != null) {
      id = await _songs.createVersion(
        songId: song.id,
        name: version.name,
        copyOf: version,
      );
    }
    if (choose) await _songs.setActiveVersion(song.id, id ?? originalVersionId);
  }
}

final groupLeaverProvider = Provider<GroupLeaver>((ref) => GroupLeaver(
      ref.watch(appDatabaseProvider),
      ref.watch(fileStoreProvider),
      ref.watch(songRepositoryProvider),
    ));
