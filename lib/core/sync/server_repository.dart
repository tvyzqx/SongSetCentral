import 'dart:convert';

import 'package:drift/drift.dart';

import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/group_rules.dart';
import 'package:songsetcentral/features/songs/data/editions.dart';
import 'package:songsetcentral/features/songs/data/same_song.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';

import 'editions_sync.dart';
import 'merge.dart';
import 'private_library.dart';
import 'pocketbase_api.dart' show decodeJsonMap;
import 'record_mapping.dart';
import 'server_api.dart';
import 'session_store.dart';
import 'sync_engine.dart';

/// [Server.lastError] after the person deleted their account there.
const String accountDeletedError = 'accountDeleted';

/// The servers on this device, and what the person does with them locally:
/// adding, removing, sharing songs, deciding conflicts. Nothing here talks to
/// a server; the changes are sent by the next sync.
class ServerRepository {
  ServerRepository(this._db, this._files, this._sessions, this._songs);

  final AppDatabase _db;
  final FileStore _files;
  final SessionStore _sessions;
  final SongRepository _songs;

  // ---- Servers ----

  Stream<List<Server>> watchServers() => (_db.select(_db.servers)
        ..orderBy([
          (t) => OrderingTerm(expression: t.position),
          (t) => OrderingTerm(expression: t.addedAt),
        ]))
      .watch();

  Future<List<Server>> servers() => watchServers().first;

  Future<Server?> server(String id) =>
      (_db.select(_db.servers)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  Future<Server?> serverByUrl(String url) =>
      (_db.select(_db.servers)..where((t) => t.url.equals(url)))
          .getSingleOrNull();

  /// Adds a server with a sign-in, or signs in again on one that is there.
  /// Another account on the same server starts from nothing: the data on the
  /// device belongs to the former one.
  Future<String> signedIn(String url, ServerSession session,
      {String? name}) async {
    final known = await serverByUrl(url);
    if (known != null) {
      if (known.userId != null && known.userId != session.userId) {
        await _forgetData(known.id);
      }
      await _keepSession(known.id, session);
      await (_db.update(_db.servers)..where((t) => t.id.equals(known.id)))
          .write(ServersCompanion(
        userId: Value(session.userId),
        userName: Value(session.name),
        userEmail: Value(session.email),
        lastError: const Value(null),
      ));
      return known.id;
    }
    final id = newId();
    await _keepSession(id, session);
    await _db.into(_db.servers).insert(ServersCompanion.insert(
          id: id,
          url: url,
          name: name ?? Uri.parse(url).host,
          position: Value((await servers()).length),
          userId: Value(session.userId),
          userName: Value(session.name),
          userEmail: Value(session.email),
          addedAt: DateTime.now(),
        ));
    return id;
  }

  /// Without the session every later sync would just say "signed out".
  Future<void> _keepSession(String id, ServerSession session) async {
    await _sessions.write(id, session);
    if (await _sessions.read(id) == null) {
      throw const SessionStoreFailure('lost');
    }
  }

  Future<void> rename(String id, String name) =>
      (_db.update(_db.servers)..where((t) => t.id.equals(id)))
          .write(ServersCompanion(name: Value(name)));

  Future<void> reorder(List<String> ids) => _db.transaction(() async {
        for (final (i, id) in ids.indexed) {
          await (_db.update(_db.servers)..where((t) => t.id.equals(id)))
              .write(ServersCompanion(position: Value(i)));
        }
      });

  /// Signs out but keeps the data for reading offline.
  Future<void> signOut(String id) async {
    await _sessions.write(id, null);
    await (_db.update(_db.servers)..where((t) => t.id.equals(id)))
        .write(const ServersCompanion(lastError: Value('signedOut')));
  }

  /// The account is gone; the data stays for reading.
  Future<void> accountDeleted(String id) async {
    // The private library went with the account; here it stays.
    await releaseLibrary(_db, _files, id);
    await _sessions.write(id, null);
    await (_db.update(_db.servers)..where((t) => t.id.equals(id)))
        .write(const ServersCompanion(lastError: Value(accountDeletedError)));
  }

  /// Notes that the last sync ended with an unexpected error.
  Future<void> reportError(String id) =>
      (_db.update(_db.servers)..where((t) => t.id.equals(id)))
          .write(const ServersCompanion(lastError: Value('other')));

  /// Names of what was not sent yet; ask before [remove].
  Future<List<String>> unsent(String id) => pendingNames(_db, id);

  /// Signs out and removes the server with all its data and files from this
  /// device. Other servers and personal songs are not touched; own songs that
  /// were added from this device stay as personal songs.
  Future<void> remove(String id) async {
    await _sessions.write(id, null);
    await _forgetData(id);
    await (_db.delete(_db.servers)..where((t) => t.id.equals(id))).go();
  }

  Future<void> _forgetData(String id) async {
    await releaseLibrary(_db, _files, id);
    await _db.transaction(() async {
      for (final song in await (_db.select(_db.songs)
            ..where((t) =>
                t.serverId.equals(id) &
                t.originInstance.equals(ownSongOrigin) &
                t.deleted.equals(false)))
          .get()) {
        await makeSongPersonal(_db, song);
      }
      // Own versions of the server's songs go with the songs.
      final songs = _db.selectOnly(_db.songs)
        ..addColumns([_db.songs.id])
        ..where(_db.songs.serverId.equals(id));
      for (final v in await (_db.select(_db.songVersions)
            ..where((t) => t.songId.isInQuery(songs)))
          .get()) {
        if (v.scoreFileKey != null) await _files.delete(v.scoreFileKey!);
        await (_db.delete(_db.songVersions)..where((t) => t.id.equals(v.id)))
            .go();
      }
      for (final a in await (_db.select(_db.songAttachments)
            ..where((t) => t.songId.isInQuery(songs)))
          .get()) {
        if (a.fileKey != null) await _files.delete(a.fileKey!);
        await (_db.delete(_db.songAttachments)..where((t) => t.id.equals(a.id)))
            .go();
      }
      await (_db.delete(_db.songParts)..where((t) => t.songId.isInQuery(songs)))
          .go();
      await (_db.delete(_db.inkLayers)..where((t) => t.songId.isInQuery(songs)))
          .go();
      await (_db.delete(_db.songMerges)
            ..where((t) => t.songId.isInQuery(songs)))
          .go();
      final sets = _db.selectOnly(_db.setlists)
        ..addColumns([_db.setlists.id])
        ..where(_db.setlists.serverId.equals(id));
      await (_db.delete(_db.setlistItems)
            ..where((t) => t.setlistId.isInQuery(sets)))
          .go();
      final groups = _db.selectOnly(_db.workspaces)
        ..addColumns([_db.workspaces.id])
        ..where(_db.workspaces.serverId.equals(id));
      await (_db.delete(_db.myVoices)
            ..where((t) => t.workspaceId.isInQuery(groups)))
          .go();
      final rehearsals = _db.selectOnly(_db.rehearsals)
        ..addColumns([_db.rehearsals.id])
        ..where(_db.rehearsals.serverId.equals(id));
      await (_db.delete(_db.workspaceTasks)
            ..where((t) => t.rehearsalId.isInQuery(rehearsals)))
          .go();
      for (final table in <TableInfo>[
        _db.songs, _db.songVersions, _db.songAttachments, _db.songShares,
        _db.setlists, _db.events, _db.eventRsvps, _db.rehearsals,
        _db.availabilityPolls, _db.availabilityResponses,
        _db.posts, _db.postReads,
        _db.workspaceMembers, _db.workspaces, _db.organizations,
      ]) {
        await _db.customUpdate(
          'DELETE FROM ${table.actualTableName} WHERE server_id = ?',
          variables: [Variable(id)],
          updates: {table},
          updateKind: UpdateKind.delete,
        );
      }
      await (_db.update(_db.servers)..where((t) => t.id.equals(id)))
          .write(const ServersCompanion(cursorsJson: Value('{}')));
    });
    await _files.deleteSpace(id);
  }

  // ---- Private library ----

  /// The person's own songs of this device go to their library on [id], or
  /// with [on] false new ones no longer do; what is in it stays in sync. That it
  /// is deleted there shows in the next sync, see [releaseLibrary].
  Future<void> useLibrary(String id, {required bool on}) async {
    await _db.transaction(() async {
      // One home; moving there is leaving the other one first.
      for (final s in await servers()) {
        if (on && s.id != id && s.libraryHere) {
          throw StateError('there is a library on another server');
        }
      }
      await (_db.update(_db.servers)..where((t) => t.id.equals(id)))
          .write(ServersCompanion(libraryHere: Value(on)));
    });
  }

  // ---- Sharing ----

  /// Moves a personal song itself to [organization] for [groups], or for all
  /// groups. People give songs with [giveSong], which leaves them their own.
  /// The song with its files is sent by the next sync; until then it stays
  /// usable as it is.
  Future<void> shareSong(
    String songId, {
    required Organization organization,
    required List<Workspace> groups,
    required bool allGroups,
  }) async {
    final song = await _songs.getSong(songId);
    if (song == null || song.serverId != null) return;
    // Notes that were only written in the app become a file the others get.
    final score = await _songs.loadSongScore(songId);
    if (score != null && await _songs.originalScore(songId) == null) {
      await _songs.keepScoreAsFile(songId, score);
    }
    await _db.transaction(() async {
      final serverId = organization.serverId!;
      final remoteId =
          RegExp(r'^[0-9a-f-]{36}$').hasMatch(songId) ? songId : newId();
      final original = await _songs.originalScore(songId);
      await (_db.update(_db.songs)..where((t) => t.id.equals(songId))).write(
        SongsCompanion(
          serverId: Value(serverId),
          remoteId: Value(remoteId),
          organizationId: Value(organization.id),
          revision: const Value(notOnServer),
          baseJson: const Value(null),
          originInstance: const Value(ownSongOrigin),
          scoreSource: Value(original?.sha256),
          dirty: const Value(true),
        ),
      );
      await (_db.update(_db.songAttachments)
            ..where((t) => t.songId.equals(songId) & t.deleted.equals(false)))
          .write(SongAttachmentsCompanion(
        serverId: Value(serverId),
        remoteId: const Value(null),
        revision: const Value(notOnServer),
        dirty: const Value(true),
      ));
      await _setShares(serverId, remoteId, organization,
          groups: groups, allGroups: allGroups);
    });
  }

  /// Gives a personal song to [organization] for [groups], or for all groups.
  /// It stays the person's: the groups get an edition of their own, and both
  /// are kept together (editions_sync.dart). Returns the id of that edition.
  Future<String> giveSong(
    String songId, {
    required Organization organization,
    required List<Workspace> groups,
    required bool allGroups,
  }) =>
      _db.transaction(() async {
        final own = (await _songs.getSong(songId))!;
        if (!own.isPersonal) throw StateError('only a personal song is given');
        for (final (o, _, song) in await editionsHere(_db)) {
          if (o.id != own.id || song.organizationId != organization.id) continue;
          // The organization has it: more groups see it now.
          final now = await sharesOf(song);
          final has = {for (final s in now) s.workspaceId};
          await setShares(song, organization,
              groups: [
                ...groups,
                for (final g in await (_db.select(_db.workspaces)
                      ..where((t) => t.organizationId.equals(organization.id)))
                    .get())
                  if (has.contains(g.id) && !groups.any((x) => x.id == g.id)) g,
              ],
              allGroups: allGroups || now.any((s) => s.allGroups));
          return song.id;
        }
        final id = await copyToPersonal(own.id,
            kinds: const {'score', 'pdf', 'image'});
        await (_db.update(_db.songs)..where((t) => t.id.equals(id))).write(
            const SongsCompanion(
                editionsJson: Value(null), editionBaseJson: Value(null)));
        await shareSong(id,
            organization: organization, groups: groups, allGroups: allGroups);
        // When the group withdraws it, the person still has their own.
        await (_db.update(_db.songs)..where((t) => t.id.equals(id)))
            .write(const SongsCompanion(originInstance: Value(null)));
        await joinEdition(own.id, id);
        return id;
      });

  /// Whether the person may copy [songId] of a group for themselves and has no
  /// own edition of it yet; the pages ask `songCopyableProvider`.
  Future<bool> mayTakeCopy(String songId) async {
    final song = await _songs.getSong(songId);
    if (song == null || song.isPersonal || song.deleted) return false;
    if ((await editionsHere(_db)).any((e) => e.$3.id == songId)) return false;
    final organization = await (_db.select(_db.organizations)
          ..where((t) => t.id.equals(song.organizationId ?? '')))
        .getSingleOrNull();
    if (copiesRule(organization) == false) return false;
    if (await maySong(_db, song)) return true;
    final shares = await sharesOf(song);
    return [
      for (final g in await (_db.select(_db.workspaces)
            ..where((t) =>
                t.organizationId.equals(song.organizationId ?? '') &
                t.deleted.equals(false) &
                t.myRole.isNotNull()))
          .get())
        if (shares.any((s) => s.allGroups || s.workspaceId == g.id)) g,
    ].any((g) => mayCopyFrom(g, organization));
  }

  /// Sorts songs of groups the person wants in their own library.
  Future<CopyPlan> planCopies(List<String> songIds) async {
    final has = {for (final e in await editionsHere(_db)) e.$3.id};
    final own = [
      for (final s in await (_db.select(_db.songs)
            ..where((t) => t.deleted.equals(false)))
          .get())
        if (s.isPersonal) s,
    ];
    final plan = CopyPlan();
    final taken = <String>{};
    for (final id in songIds) {
      final song = await _songs.getSong(id);
      if (song == null || song.deleted) continue;
      if (song.isPersonal || has.contains(id)) {
        plan.here.add(song);
      } else if (!await mayTakeCopy(id)) {
        plan.refused.add(song);
      } else if (own
              .where((o) => !taken.contains(o.id) && sameSong(song, o))
              .firstOrNull
          case final same?) {
        taken.add(same.id);
        plan.same.add((song, same));
      } else {
        plan.free.add(song);
      }
    }
    return plan;
  }

  /// Makes the person an own copy of [songId] of a group, bundled with it and
  /// kept together where they may change both. Returns the id of the copy; the
  /// one there is when they have it already.
  Future<String> takeCopy(String songId) => _db.transaction(() async {
        for (final (own, _, song) in await editionsHere(_db)) {
          if (song.id == songId) return own.id;
        }
        final id = await copyToPersonal(songId);
        await joinEdition(id, songId);
        return id;
      });

  /// From now on [songId] of a group is the same song as the person's own one.
  Future<void> joinEdition(String ownId, String songId) =>
      _db.transaction(() async {
        final own = (await _songs.getSong(ownId))!;
        final song = (await _songs.getSong(songId))!;
        final server = await this.server(song.serverId!);
        final edition = Edition(server: server!.url, song: song.remoteId!);
        final list = Edition.parse(own.editionsJson);
        if (list.any((e) => e.key == edition.key)) return;
        final (mine, theirs) = (editionFields(own), editionFields(song));
        await (_db.update(_db.songs)..where((t) => t.id.equals(ownId))).write(
          SongsCompanion(
            editionsJson: Value(Edition.write([...list, edition])),
            editionBaseJson: Value(withEditionBase(own, edition, {
              for (final e in mine.entries)
                if (sameValue(e.value, theirs[e.key])) e.key: e.value,
            })),
            dirty: const Value(true),
            updatedAt: Value(DateTime.now()),
          ),
        );
      });

  /// Whether the two are kept together, or null: they are two songs.
  Future<void> setEdition(String ownId, Edition edition, {bool? together}) =>
      _db.transaction(() async {
        final own = (await _songs.getSong(ownId))!;
        await (_db.update(_db.songs)..where((t) => t.id.equals(ownId)))
            .write(SongsCompanion(
          editionsJson: Value(Edition.write([
            for (final e in Edition.parse(own.editionsJson))
              if (e.key != edition.key)
                e
              else if (together != null)
                Edition(server: e.server, song: e.song, together: together),
          ])),
          dirty: const Value(true),
          updatedAt: Value(DateTime.now()),
        ));
      });

  /// The groups a song of a server is shared with now.
  Future<List<SongShare>> sharesOf(Song song) => (_db.select(_db.songShares)
        ..where((t) =>
            t.serverId.equals(song.serverId!) &
            t.songRemoteId.equals(song.remoteId!) &
            t.deleted.equals(false)))
      .get();

  /// Changes who sees a song that is on a server.
  Future<void> setShares(
    Song song,
    Organization organization, {
    required List<Workspace> groups,
    required bool allGroups,
  }) =>
      _db.transaction(() => _setShares(
          song.serverId!, song.remoteId!, organization,
          groups: groups, allGroups: allGroups));

  Future<void> _setShares(
    String serverId,
    String songRemoteId,
    Organization organization, {
    required List<Workspace> groups,
    required bool allGroups,
  }) async {
    final wanted = <String?>{if (allGroups) null else ...groups.map((g) => g.id)};
    final rows = await (_db.select(_db.songShares)
          ..where((t) =>
              t.serverId.equals(serverId) &
              t.songRemoteId.equals(songRemoteId)))
        .get();
    final known = <String?>{};
    for (final r in rows) {
      final key = r.allGroups ? null : r.workspaceId;
      known.add(key);
      final active = wanted.contains(key);
      if (active == !r.deleted) continue;
      await (_db.update(_db.songShares)..where((t) => t.id.equals(r.id))).write(
        SongSharesCompanion(
          deleted: Value(!active),
          // Back to what the server has: nothing to send.
          dirty: Value(!r.dirty || r.revision == notOnServer),
        ),
      );
    }
    for (final key in wanted.difference(known)) {
      final id = newId();
      await _db.into(_db.songShares).insert(SongSharesCompanion.insert(
            id: id,
            organizationId: organization.id,
            songRemoteId: songRemoteId,
            workspaceId: Value(key),
            allGroups: Value(key == null),
            serverId: Value(serverId),
            remoteId: Value(id),
            dirty: const Value(true),
          ));
    }
  }

  /// Copies a song to the personal library: the way to another server.
  /// Only the files of [kinds] go along, if given.
  Future<String> copyToPersonal(String songId, {Set<String>? kinds}) async {
    final song = (await _songs.getSong(songId))!;
    final id = newId();
    await _db.transaction(() async {
      await _db.into(_db.songs).insert(song.toCompanion(false).copyWith(
            id: Value(id),
            serverId: const Value(null),
            remoteId: const Value(null),
            organizationId: const Value(null),
            workspaceId: const Value(null),
            ownerUserId: const Value(null),
            originInstance: const Value(null),
            activeVersionId: const Value(null),
            inLibrary: const Value(false),
            revision: const Value(notOnServer),
            baseJson: const Value(null),
            conflictJson: const Value(null),
            syncError: const Value(null),
            createdAt: Value(DateTime.now()),
            updatedAt: Value(DateTime.now()),
            dirty: const Value(true),
          ));
      for (final a in await (_db.select(_db.songAttachments)
            ..where((t) => t.songId.equals(songId) & t.deleted.equals(false)))
          .get()) {
        if (kinds != null && !kinds.contains(a.kind)) continue;
        // Recordings given to a group are the group's.
        if (a.workspaceId != null && !song.inLibrary) continue;
        final bytes = a.fileKey == null ? null : await _files.read(a.fileKey!);
        if (a.fileKey != null && bytes == null) continue;
        final key = bytes == null
            ? null
            : FileStore.newKey(FileStore.localSpace, a.fileKey!);
        if (bytes != null) await _files.write(key!, bytes);
        await _songs.addAttachment(
          songId: id,
          kind: a.kind,
          title: a.title,
          fileKey: key,
          sha256: a.sha256,
          remoteUrl: a.remoteUrl,
          localPath: a.localPath,
          sizeBytes: a.sizeBytes,
        );
      }
    });
    return id;
  }

  // ---- Conflicts ----

  /// The open conflicts of a song, version or set: the server's value by field.
  static Fields conflictOf(String? conflictJson) => decodeJsonMap(conflictJson);

  /// Decides every open field of a song at once or one by one: [theirs] names
  /// the fields where the server's value counts. The others stay as they are
  /// here and are sent.
  Future<void> resolveSong(String id, Set<String> theirs) =>
      _db.transaction(() async {
        final song = (await _songs.getSong(id))!;
        final base = decodeJsonMap(song.baseJson);
        final next = _resolved(
            songFieldsOf(song, base), song.conflictJson, theirs);
        await (_db.update(_db.songs)..where((t) => t.id.equals(id))).write(
          songCompanion(next).copyWith(
            conflictJson: const Value(null),
            dirty: const Value(true),
            updatedAt: Value(DateTime.now()),
          ),
        );
      });

  Future<void> resolveVersion(String id, Set<String> theirs) =>
      _db.transaction(() async {
        final version = (await _songs.getVersion(id))!;
        final next = _resolved(
            versionFieldsOf(version), version.conflictJson, theirs);
        await (_db.update(_db.songVersions)..where((t) => t.id.equals(id)))
            .write(versionCompanion(next, version).copyWith(
          conflictJson: const Value(null),
          dirty: const Value(true),
          updatedAt: Value(DateTime.now()),
        ));
      });

  Future<void> resolveSetlist(String id, Set<String> theirs) =>
      _db.transaction(() async {
        final set = await (_db.select(_db.setlists)
              ..where((t) => t.id.equals(id)))
            .getSingle();
        final conflict = decodeJsonMap(set.conflictJson);
        await (_db.update(_db.setlists)..where((t) => t.id.equals(id))).write(
          SetlistsCompanion(
            name: theirs.contains('name')
                ? Value(text(conflict['name']))
                : const Value.absent(),
            gigDate: theirs.contains('gig_date')
                ? Value(parseServerDate(conflict['gig_date']))
                : const Value.absent(),
            venue: theirs.contains('venue')
                ? Value(textOrNull(conflict['venue']))
                : const Value.absent(),
            conflictJson: const Value(null),
            dirty: const Value(true),
            updatedAt: Value(DateTime.now()),
          ),
        );
        if (theirs.contains('items')) {
          await writeSetlistItems(_db, set.serverId!, id, conflict['items']);
        }
      });

  Future<void> resolveDate(PlainTable t, String id, Set<String> theirs) =>
      resolvePlain(_db, t, id, theirs);

  /// What this device has of a date, a rehearsal or a poll.
  Future<Fields> dateFields(PlainTable t, String id) async => plainFieldsOf(
      _db,
      t,
      (await _db.customSelect('SELECT * FROM ${t.table} WHERE id = ?',
              variables: [Variable(id)]).getSingle())
          .data);

  static Fields _resolved(Fields local, String? json, Set<String> theirs) {
    final conflict = decodeJsonMap(json);
    return {
      ...local,
      for (final f in theirs)
        if (conflict.containsKey(f)) f: conflict[f],
    };
  }

  // ---- Notices ----

  Stream<List<AppNotification>> watchNotices() =>
      (_db.select(_db.appNotifications)
            ..where((t) =>
                t.type.like('sync.%') &
                t.read.equals(false) &
                t.deleted.equals(false))
            ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
          .watch();

  Future<void> dismissNotice(String id) =>
      (_db.update(_db.appNotifications)..where((t) => t.id.equals(id)))
          .write(const AppNotificationsCompanion(read: Value(true)));

  static Map<String, Object?> noticeArgs(AppNotification n) =>
      (jsonDecode(n.body ?? '{}') as Map).cast<String, Object?>();
}

/// What becomes of songs of groups that are wanted in the own library.
class CopyPlan {
  /// Can be copied.
  final List<Song> free = [];

  /// The person has a song of the same name that is not joined with it.
  final List<(Song, Song)> same = [];

  /// Is in the own library already.
  final List<Song> here = [];

  /// The group, its organization or the server does not allow it.
  final List<Song> refused = [];
}
