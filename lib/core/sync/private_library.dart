import 'package:drift/drift.dart';

import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart'
    show viewSong;

import 'record_mapping.dart';

/// The person's private library on a server (docs/MEINE-BIBLIOTHEK.md in the
/// server's repository): their own songs and sets, on all their devices. On
/// the server it is an organization with one group and one member; on the
/// device its songs stay what they were, the person's own ([SongHome]).
///
/// Two rules above all: nothing leaves the device before the person said so
/// ([Servers.libraryHere]), and nothing disappears from it because the library
/// on the server ends.

extension SongHome on Song {
  /// Only the person's: on this device alone, or in their private library.
  bool get isPersonal => serverId == null || inLibrary;
}

extension SetlistHome on Setlist {
  bool get isPersonal => serverId == null || inLibrary;
}

/// As the pages see it: what is in the library is simply the person's own. Only
/// the sync and the repositories look at the record behind it.
extension OwnSong on Song {
  Song get asOwn => inLibrary
      ? copyWith(
          serverId: const Value(null),
          remoteId: const Value(null),
          organizationId: const Value(null))
      : this;
}

extension OwnSetlist on Setlist {
  Setlist get asOwn => inLibrary
      ? copyWith(
          serverId: const Value(null),
          remoteId: const Value(null),
          workspaceId: 'local')
      : this;
}

typedef LibraryPlace = ({Organization organization, Workspace group});

/// The library on [serverId], null when there is none.
Future<LibraryPlace?> libraryOn(AppDatabase db, String serverId) async {
  final row = await (db.select(db.organizations).join([
    innerJoin(db.workspaces,
        db.workspaces.organizationId.equalsExp(db.organizations.id)),
  ])
        ..where(db.organizations.serverId.equals(serverId) &
            db.organizations.personal.equals(true) &
            db.organizations.deleted.equals(false))
        ..limit(1))
      .getSingleOrNull();
  return row == null
      ? null
      : (
          organization: row.readTable(db.organizations),
          group: row.readTable(db.workspaces),
        );
}

/// Puts what is only the person's and only on this device into the library, so
/// that the next sending takes it along: songs with their files, own versions,
/// recordings and links, and sets. [share] is `ServerRepository.shareSong` for
/// one song.
///
/// Not among them: videos, and sets with a song of another server, which the
/// other devices could not play.
Future<void> fillLibrary(
  AppDatabase db,
  LibraryPlace place,
  Future<void> Function(String songId) share,
) async {
  final serverId = place.organization.serverId!;
  final group = place.group;
  for (final s in await (db.select(db.songs)
        ..where((t) => t.serverId.isNull() & t.deleted.equals(false)))
      .get()) {
    await share(s.id);
    await (db.update(db.songs)..where((t) => t.id.equals(s.id)))
        .write(const SongsCompanion(inLibrary: Value(true)));
  }
  final mine = db.selectOnly(db.songs)
    ..addColumns([db.songs.id])
    ..where(db.songs.serverId.equals(serverId) &
        db.songs.inLibrary.equals(true) &
        db.songs.deleted.equals(false));
  await (db.update(db.songVersions)
        ..where((t) =>
            t.songId.isInQuery(mine) &
            t.workspaceId.isNull() &
            t.deleted.equals(false)))
      .write(SongVersionsCompanion(
    workspaceId: Value(group.id),
    serverId: Value(serverId),
    remoteId: const Value(null),
    revision: const Value(notOnServer),
    baseJson: const Value(null),
    editPolicy: const Value('all'),
    isDefault: const Value(false),
    dirty: const Value(true),
  ));
  await (db.update(db.songAttachments)
        ..where((t) =>
            t.songId.isInQuery(mine) &
            t.workspaceId.isNull() &
            t.deleted.equals(false) &
            // Refused before (too large, no space): the page says why.
            t.syncError.isNull() &
            (t.kind.equals('audio') & t.fileKey.isNotNull() |
                t.kind.equals('link') & t.remoteUrl.isNotNull())))
      .write(SongAttachmentsCompanion(
    workspaceId: Value(group.id),
    serverId: Value(serverId),
    remoteId: const Value(null),
    revision: const Value(notOnServer),
    dirty: const Value(true),
  ));
  for (final set in await (db.select(db.setlists)
        ..where((t) => t.serverId.isNull() & t.deleted.equals(false)))
      .get()) {
    await _addSet(db, set, group);
  }
}

Future<void> _addSet(AppDatabase db, Setlist set, Workspace group) =>
    db.transaction(() async {
      final items = await (db.select(db.setlistItems)
            ..where((t) => t.setlistId.equals(set.id) & t.deleted.equals(false)))
          .get();
      final songs = <String, Song>{};
      for (final i in items) {
        if (i.songId == null) {
          if (i.songRemoteId != null) return;
          continue;
        }
        final song = await (db.select(db.songs)
              ..where((t) => t.id.equals(i.songId!)))
            .getSingleOrNull();
        if (song == null || song.serverId != group.serverId) return;
        songs[i.id] = song;
      }
      for (final i in items) {
        final song = songs[i.id];
        if (song == null) continue;
        // The version for this set of a group's song stays on this device; the
        // others get at least its key.
        final version = song.inLibrary || (i.versionId ?? '').isEmpty
            ? null
            : await (db.select(db.songVersions)
                  ..where((t) => t.id.equals(i.versionId!)))
                .getSingleOrNull();
        final key = version == null || version.serverId != null
            ? null
            : viewSong(song, version).song.songKey;
        await (db.update(db.setlistItems)..where((t) => t.id.equals(i.id)))
            .write(SetlistItemsCompanion(
          songRemoteId: Value(song.remoteId),
          keyOverride: key == null ? const Value.absent() : Value(key),
        ));
      }
      await (db.update(db.setlists)..where((t) => t.id.equals(set.id)))
          .write(SetlistsCompanion(
        workspaceId: Value(group.id),
        serverId: Value(group.serverId),
        remoteId: const Value(null),
        revision: const Value(notOnServer),
        baseJson: const Value(null),
        inLibrary: const Value(true),
        dirty: const Value(true),
      ));
    });

/// Everything of the library on [serverId] belongs to this device alone again:
/// it ended there, or the device leaves the server.
Future<void> releaseLibrary(
    AppDatabase db, FileStore files, String serverId) async {
  final songs = db.selectOnly(db.songs)
    ..addColumns([db.songs.serverId])
    ..where(db.songs.inLibrary.equals(true));
  final sets = db.selectOnly(db.setlists)
    ..addColumns([db.setlists.serverId])
    ..where(db.setlists.inLibrary.equals(true));
  final any = await (db.select(db.servers)
        ..where((t) =>
            t.id.equals(serverId) &
            (t.libraryHere.equals(true) |
                t.id.isInQuery(songs) |
                t.id.isInQuery(sets))))
      .getSingleOrNull();
  if (any == null) return;
  for (final s in await (db.select(db.songs)
        ..where((t) => t.serverId.equals(serverId) & t.inLibrary.equals(true)))
      .get()) {
    await _releaseSong(db, files, s);
  }
  await (db.delete(db.setlists)
        ..where((t) =>
            t.serverId.equals(serverId) &
            t.inLibrary.equals(true) &
            t.deleted.equals(true)))
      .go();
  await (db.update(db.setlists)
        ..where((t) => t.serverId.equals(serverId) & t.inLibrary.equals(true)))
      .write(const SetlistsCompanion(
    workspaceId: Value('local'),
    serverId: Value(null),
    remoteId: Value(null),
    revision: Value(notOnServer),
    baseJson: Value(null),
    conflictJson: Value(null),
    syncError: Value(null),
    inLibrary: Value(false),
  ));
  await (db.update(db.servers)..where((t) => t.id.equals(serverId)))
      .write(const ServersCompanion(libraryHere: Value(false)));
}

Future<void> _releaseSong(AppDatabase db, FileStore files, Song song) =>
    db.transaction(() async {
      // The space of the server is emptied when the server is removed.
      Future<String?> moved(String? key) async {
        if (key == null || !key.startsWith('${song.serverId}/')) return key;
        final bytes = await files.read(key);
        if (bytes == null) return null;
        final own = FileStore.newKey(FileStore.localSpace, key);
        await files.write(own, bytes);
        await files.delete(key);
        return own;
      }

      for (final a in await (db.select(db.songAttachments)
            ..where((t) => t.songId.equals(song.id)))
          .get()) {
        if (a.deleted || song.deleted) {
          if (a.fileKey != null) await files.delete(a.fileKey!);
          await (db.delete(db.songAttachments)..where((t) => t.id.equals(a.id)))
              .go();
          continue;
        }
        await (db.update(db.songAttachments)..where((t) => t.id.equals(a.id)))
            .write(SongAttachmentsCompanion(
          fileKey: Value(await moved(a.fileKey)),
          workspaceId: const Value(null),
          serverId: const Value(null),
          remoteId: const Value(null),
          revision: const Value(notOnServer),
          baseJson: const Value(null),
          syncError: const Value(null),
        ));
      }
      for (final v in await (db.select(db.songVersions)
            ..where((t) => t.songId.equals(song.id)))
          .get()) {
        if (v.deleted || song.deleted) {
          if (v.scoreFileKey != null) await files.delete(v.scoreFileKey!);
          await (db.delete(db.songVersions)..where((t) => t.id.equals(v.id)))
              .go();
          continue;
        }
        await (db.update(db.songVersions)..where((t) => t.id.equals(v.id)))
            .write(SongVersionsCompanion(
          scoreFileKey: Value(await moved(v.scoreFileKey)),
          scoreFileRemoteId: const Value(null),
          workspaceId: const Value(null),
          serverId: const Value(null),
          remoteId: const Value(null),
          revision: const Value(notOnServer),
          baseJson: const Value(null),
          conflictJson: const Value(null),
          syncError: const Value(null),
        ));
      }
      if (song.deleted) {
        await (db.delete(db.songParts)..where((t) => t.songId.equals(song.id)))
            .go();
        await (db.delete(db.songs)..where((t) => t.id.equals(song.id))).go();
        return;
      }
      await (db.update(db.setlistItems)
            ..where((t) => t.songId.equals(song.id)))
          .write(const SetlistItemsCompanion(songRemoteId: Value(null)));
      await (db.update(db.inkLayers)..where((t) => t.songId.equals(song.id)))
          .write(const InkLayersCompanion(
        serverId: Value(null),
        remoteId: Value(null),
        revision: Value(null),
        baseJson: Value(null),
        dirty: Value(true),
      ));
      await (db.update(db.songs)..where((t) => t.id.equals(song.id)))
          .write(const SongsCompanion(
        serverId: Value(null),
        remoteId: Value(null),
        organizationId: Value(null),
        revision: Value(notOnServer),
        baseJson: Value(null),
        conflictJson: Value(null),
        syncError: Value(null),
        originInstance: Value(null),
        // Its editions in groups go on being the same song.
        inLibrary: Value(false),
      ));
    });
