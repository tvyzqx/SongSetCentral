import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/editions.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';

import 'package:songsetcentral/features/songs/data/ink.dart' show InkStroke;
import 'package:songsetcentral/features/songs/data/song_extras.dart';

import 'editions_sync.dart';
import 'merge.dart';
import 'private_library.dart';
import 'pocketbase_api.dart' show decodeJsonMap;
import 'record_mapping.dart';
import 'server_api.dart';
import 'server_repository.dart';
import 'session_store.dart';

part 'calendar_sync.dart';
part 'ink_sync.dart';
part 'media_sync.dart';

/// [Servers.features] of a server that knows board, recordings and marks for
/// a group, lineup, timetable and turning pages together (0.1.5).
const String groupWorkFeature = 'group';

/// Why something on this device changed without the person doing it; stored as
/// a notification (`AppNotifications`, type `sync.<name>`), so it is not only
/// a flash on the screen.
enum SyncNotice {
  /// A version was locked, deleted or closed to the person while they changed
  /// it: their change is now an own version.
  versionKeptAsCopy,

  /// The person may not change the song (any more): their change is now an own
  /// version.
  songKeptAsVersion,

  /// A set was deleted or taken away while they changed it: their change is
  /// now a set of their own.
  setKeptAsCopy,

  /// The same with a date, a rehearsal or a poll.
  dateKeptAsCopy,

  /// A post for the board that could not be sent; the message has its text.
  postNotSent,

  /// Something they deleted had been changed by someone else: it stays.
  deletionUndone,

  /// A deletion the server did not allow.
  deletionRefused,

  /// A song was withdrawn before their change was sent.
  songWithdrawn,
}

/// What one run did.
class SyncReport {
  SyncReport();

  SyncProblem? problem;
  int received = 0;
  int sent = 0;
  int files = 0;
  int conflicts = 0;
  int removed = 0;
  int waiting = 0;

  bool get ok => problem == null;

  @override
  String toString() => 'SyncReport(${problem?.name ?? 'ok'}, received $received, '
      'sent $sent, files $files, conflicts $conflicts, removed $removed, '
      'waiting $waiting)';
}

/// The collections the sync receives.
const List<String> syncedContent = [
  'song_shares', 'songs', 'attachments', 'song_versions', 'setlists', //
  'events', 'rehearsals', 'polls', 'event_replies', 'poll_answers', //
  'annotations', 'posts', 'post_reads', 'song_media', 'group_marks', //
];
const List<String> syncedStructure = [
  'organizations', 'org_memberships', 'bands', 'memberships', //
];

/// What has to be there before a collection is received: a record of a song
/// that is not here yet would be passed over.
const _songs = {'song_shares', 'songs'};
const Map<String, Set<String>> _needs = {
  'songs': _songs,
  'attachments': _songs,
  'song_versions': _songs,
  'song_media': _songs,
  'annotations': {..._songs, 'attachments', 'song_versions'},
  'group_marks': {..._songs, 'attachments', 'song_versions'},
  'events': {},
  'polls': {},
  'posts': {},
  'rehearsals': {..._songs, 'events'},
  'setlists': {..._songs, 'song_versions', 'events'},
  'event_replies': {'events', 'rehearsals'},
  'poll_answers': {'polls'},
  'post_reads': {'posts'},
};

/// What to receive after the server named [changed]; null = everything. In a
/// rehearsal many devices ask at the same moment, often through one line, so
/// they ask for no more than they need.
Set<String>? collectionsFor(Iterable<String> changed) {
  final result = <String>{};
  for (final c in changed) {
    final needs = _needs[c];
    if (needs == null) return null;
    result
      ..add(c)
      ..addAll(needs);
  }
  return result;
}

/// Keeps this device in step with one server.
///
/// One run: check the session → receive organizations, groups and rights →
/// send what changed here → receive what changed there → remove what was
/// withdrawn → fetch missing files. Every step leaves a consistent state, so a
/// run can stop anywhere (no network, app closed) and the next one goes on:
/// a collection's cursor moves in the same transaction as the records it
/// stands for, and files are fetched for rows that have none.
///
/// Conflicts are never decided here. What both sides changed keeps the local
/// value, stores the server's beside it (`conflictJson`) and is not sent until
/// the person has chosen.
class SyncEngine {
  SyncEngine(this._db, this._files, this._api, this.serverId,
      {this.onTransfer});

  final AppDatabase _db;
  final FileStore _files;
  final ServerApi _api;
  final String serverId;

  /// How far a large file (a recording) is: 0..1, null = done or stopped.
  final void Function(String attachment, double? part)? onTransfer;

  static const _page = 200;

  late SyncReport _report;
  bool _sendAgain = false;

  /// Whether the server has dates and polls; null = not asked yet.
  bool? _calendar;

  /// The same with [groupWorkFeature].
  bool? _groupWork;

  /// Per organization: how far each collection was received.
  late Map<String, Map<String, Object?>> _cursors;

  /// Remote ids of organizations, with the own role.
  final Map<String, String> _orgRoles = {};

  /// Remote ids of the groups the person is in, with their role.
  final Map<String, String> _groupRoles = {};

  bool _manages(String org) =>
      _orgRoles[org] == 'admin' || _orgRoles[org] == 'librarian';

  Future<SyncReport> run() async {
    _report = SyncReport();
    try {
      // With an outdated session PocketBase answers like to a guest: with
      // empty lists. They must not be taken for "everything was withdrawn".
      await _api.refresh();
      final server = await (_db.select(_db.servers)
            ..where((t) => t.id.equals(serverId)))
          .getSingle();
      _cursors = {
        for (final e in decodeJsonMap(server.cursorsJson).entries)
          e.key: {...(e.value! as Map).cast<String, Object?>()},
      };
      await _receiveStructure();
      await _library();
      await syncEditions(_db);
      // A change made on an older state is merged first and then sent again.
      for (var round = 0; round < 3; round++) {
        _sendAgain = false;
        await _send();
        await _receiveContent();
        // What both have now is what the next change is measured by.
        if (await syncEditions(_db)) _sendAgain = true;
        if (!_sendAgain) break;
      }
      await _removeWithdrawn();
      await _fetchFiles();
      await _linkSetItems();
      _report.waiting = await pendingChanges(_db, serverId);
    } on ServerException catch (e) {
      _report.problem = e.problem;
    }
    await (_db.update(_db.servers)..where((t) => t.id.equals(serverId))).write(
      ServersCompanion(
        lastError: Value(_report.problem?.name),
        lastSyncAt:
            _report.ok ? Value(DateTime.now()) : const Value.absent(),
      ),
    );
    return _report;
  }

  /// The library can only be read any more: nothing of it is sent.
  LibraryPlace? _frozen;

  /// Fills the private library, or gives back what it held when it is gone.
  Future<void> _library() async {
    final place = await libraryOn(_db, serverId);
    if (place == null) {
      await releaseLibrary(_db, _files, serverId);
      return;
    }
    if (place.organization.privateUntil != null) {
      _frozen = place;
      return;
    }
    _frozen = null;
    final server = await (_db.select(_db.servers)
          ..where((t) => t.id.equals(serverId)))
        .getSingle();
    if (!server.libraryHere) return;
    final repo = ServerRepository(
        _db, _files, MemorySessionStore(), SongRepository(_db, files: _files));
    await fillLibrary(
      _db,
      place,
      (id) => repo.shareSong(id,
          organization: place.organization,
          groups: [place.group],
          allGroups: false),
    );
  }

  /// Only receives what others changed, after the server said so
  /// ([ServerApi.live]). Rights and groups are taken as they were last time;
  /// when those change, or something is to be sent, [run] is needed. An ended
  /// session does no harm here: a guest gets empty lists, and nothing is
  /// removed because of an empty list.
  Future<SyncReport> receive({Set<String>? only}) async {
    _only = only;
    _report = SyncReport();
    try {
      final server = await (_db.select(_db.servers)
            ..where((t) => t.id.equals(serverId)))
          .getSingle();
      _cursors = {
        for (final e in decodeJsonMap(server.cursorsJson).entries)
          e.key: {...(e.value! as Map).cast<String, Object?>()},
      };
      for (final o in await (_db.select(_db.organizations)
            ..where((t) => t.serverId.equals(serverId)))
          .get()) {
        // Never received in full: that is for [run].
        if (_cursors.containsKey(o.remoteId)) {
          _orgRoles[o.remoteId!] = o.myRole ?? 'member';
        }
      }
      for (final g in await (_db.select(_db.workspaces)
            ..where((t) => t.serverId.equals(serverId) & t.myRole.isNotNull()))
          .get()) {
        _groupRoles[g.remoteId!] = g.myRole!;
      }
      await _receiveContent();
      await syncEditions(_db);
      await _removeWithdrawn();
      await _fetchFiles();
      await _linkSetItems();
      _report.waiting = await pendingChanges(_db, serverId);
    } on ServerException catch (e) {
      // The next full sync says what is wrong.
      _report.problem = e.problem;
    }
    return _report;
  }

  /// Whether this device already has [change], usually because it was made
  /// here.
  static Future<bool> knows(
      AppDatabase db, String serverId, LiveChange change) async {
    final table = <String, TableInfo>{
      'songs': db.songs,
      'attachments': db.songAttachments,
      'song_versions': db.songVersions,
      'setlists': db.setlists,
      'song_shares': db.songShares,
      'events': db.events,
      'rehearsals': db.rehearsals,
      'polls': db.availabilityPolls,
      'event_replies': db.eventRsvps,
      'poll_answers': db.availabilityResponses,
      'posts': db.posts,
      'post_reads': db.postReads,
      'song_media': db.songAttachments,
    }[change.collection];
    if (table == null) return false;
    final row = await db.customSelect(
      'SELECT revision FROM ${table.actualTableName} '
      'WHERE server_id = ? AND remote_id = ?',
      variables: [Variable(serverId), Variable(change.id)],
    ).getSingleOrNull();
    return row != null && (row.data['revision'] as int) >= change.revision;
  }

  // ---- Helpers ----

  Future<void> _saveCursors() =>
      (_db.update(_db.servers)..where((t) => t.id.equals(serverId)))
          .write(ServersCompanion(cursorsJson: Value(jsonEncode(_cursors))));

  Map<String, Object?> _orgState(String org) =>
      _cursors.putIfAbsent(org, () => {});

  /// Repeats a write the server refused only because someone else wrote at the
  /// same moment.
  Future<T> _write<T>(Future<T> Function() request) async {
    for (var i = 0;; i++) {
      try {
        return await request();
      } on ServerException catch (e) {
        if (e.problem != SyncProblem.stale || i >= 10) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 20 * (i + 1)));
      }
    }
  }

  /// Creates a record. When the answer to an earlier try got lost, the server
  /// has it already: then that one counts.
  Future<Record> _create(String collection, Record body,
      {UploadFile? file}) async {
    try {
      return await _write(() => _api.create(collection, body, file: file));
    } on ServerException catch (e) {
      if (e.problem == SyncProblem.invalid && e.codes.containsKey('id')) {
        return _api.view(collection, body['id']! as String);
      }
      rethrow;
    }
  }

  Future<void> _notice(SyncNotice kind, Map<String, Object?> args) =>
      _db.into(_db.appNotifications).insert(AppNotificationsCompanion.insert(
            id: newId(),
            type: 'sync.${kind.name}',
            title: '${args['name'] ?? ''}',
            body: Value(jsonEncode({...args, 'server': serverId})),
            createdAt: Value(DateTime.now()),
          ));

  /// All pages of a list that is small enough to be read whole.
  Future<List<Record>> _all(String collection,
      {String? filter, Map<String, Object?> params = const {}, String sort = 'revision'}) async {
    final result = <Record>[];
    for (var page = 1;; page++) {
      final part = await _api.list(collection,
          filter: filter, params: params, page: page, perPage: _page, sort: sort);
      result.addAll(part);
      if (part.length < _page) return result;
    }
  }

  /// The local id for a new row: the server's, unless another server on this
  /// device uses the same one (a copy of a server, for example).
  Future<String> _freeId(String table, String remoteId) async {
    final used = await _db.customSelect(
      'SELECT 1 FROM $table WHERE id = ?',
      variables: [Variable(remoteId)],
    ).get();
    return used.isEmpty ? remoteId : newId();
  }

  // ---- Organizations, groups, people ----

  Future<void> _receiveStructure() async {
    final orgs = [
      for (final o in await _all('organizations'))
        if (!isDeleted(o)) o,
    ];
    final roles = await _all(
      'org_memberships',
      filter: 'user = {:me} && deleted = false',
      params: {'me': _api.session!.userId},
    );
    final groups = [
      for (final g in await _all('bands'))
        if (!isDeleted(g)) g,
    ];
    final memberships = await _all('memberships', filter: 'deleted = false');
    final people = {
      for (final u in await _all('users', sort: 'id')) u['id']: u,
    };
    // Nothing at all looks the same as a session that just ended.
    if (orgs.isEmpty) await _api.refresh();

    _orgRoles
      ..clear()
      ..addAll({
        for (final r in roles) text(r['organization']): text(r['role']),
      });
    _groupRoles
      ..clear()
      ..addAll({
        for (final m in memberships)
          if (m['user'] == _api.session!.userId)
            text(m['band']): text(m['role']),
      });

    await _db.transaction(() async {
      final orgIds = <String, String>{};
      for (final o in orgs) {
        final remote = text(o['id']);
        final row = await _org(remote);
        final id = row?.id ?? await _freeId('organizations', remote);
        orgIds[remote] = id;
        await _db.into(_db.organizations).insertOnConflictUpdate(
              OrganizationsCompanion.insert(
                id: id,
                name: text(o['name']),
                myRole: Value(_orgRoles[remote]),
                privateLibraries: Value(o['private_libraries'] as bool?),
                copies: Value(textOrNull(o['copies_rule'])),
                personal: Value(o['personal'] == true),
                privateUntil: Value(
                    DateTime.tryParse(text(o['private_until']))?.toLocal()),
                serverId: Value(serverId),
                remoteId: Value(remote),
                revision: Value(revisionOf(o)),
                deleted: const Value(false),
              ),
            );
      }
      final groupIds = <String, String>{};
      for (final g in groups) {
        final remote = text(g['id']);
        final org = orgIds[text(g['organization'])];
        if (org == null) continue;
        final row = await _group(remote);
        final id = row?.id ?? await _freeId('workspaces', remote);
        groupIds[remote] = id;
        await _db.into(_db.workspaces).insertOnConflictUpdate(
              WorkspacesCompanion.insert(
                id: id,
                name: text(g['name']),
                kind: Value(text(g['kind']).isEmpty ? 'other' : text(g['kind'])),
                versionPolicy: Value(textOrNull(g['version_policy'])),
                // Not there at all: an older server.
                leaveCopies: Value(g['leave_copies'] as String?),
                shareNotice: Value(g['share_notice'] as String?),
                myRole: Value(_groupRoles[remote]),
                organizationId: Value(org),
                serverId: Value(serverId),
                remoteId: Value(remote),
                revision: Value(revisionOf(g)),
                deleted: const Value(false),
              ),
            );
      }
      // People: replaced as a whole, nothing local refers to them.
      await (_db.delete(_db.workspaceMembers)
            ..where((t) => t.serverId.equals(serverId)))
          .go();
      for (final m in memberships) {
        final group = groupIds[text(m['band'])];
        if (group == null) continue;
        final remote = text(m['id']);
        await _db.into(_db.workspaceMembers).insertOnConflictUpdate(
              WorkspaceMembersCompanion.insert(
                id: await _freeId('workspace_members', remote),
                workspaceId: group,
                userId: text(m['user']),
                displayName: Value(textOrNull(people[m['user']]?['name'])),
                role: Value(text(m['role'])),
                serverId: Value(serverId),
                remoteId: Value(remote),
              ),
            );
      }
      // Groups and organizations the person is not in any more. Their content
      // goes in _removeWithdrawn, after what is unsent was looked at.
      await (_db.delete(_db.workspaces)
            ..where((t) =>
                t.serverId.equals(serverId) &
                t.remoteId.isNotIn(groupIds.keys)))
          .go();
      await (_db.delete(_db.organizations)
            ..where((t) =>
                t.serverId.equals(serverId) & t.remoteId.isNotIn(orgIds.keys)))
          .go();
      _cursors.removeWhere((org, _) => !orgIds.containsKey(org));
      // Named after its address so far: the organization says more.
      if (orgs.where((o) => o['personal'] != true).length == 1) {
        await (_db.update(_db.servers)
              ..where((t) =>
                  t.id.equals(serverId) &
                  t.name.equals(Uri.parse(_api.url).host)))
            .write(ServersCompanion(
                name: Value(text(orgs
                    .singleWhere((o) => o['personal'] != true)['name']))));
      }

      // Other rights than last time: look at everything once more. Records
      // the person could not see before are older than the cursor.
      for (final org in orgIds.keys) {
        final mine = [
          for (final g in groups)
            if (g['organization'] == org && _groupRoles.containsKey(g['id']))
              text(g['id']),
        ]..sort();
        final scope = '${_orgRoles[org] == 'admin' ? 'admin' : _manages(org) ? 'manage' : 'member'}'
            ':${mine.join(',')}';
        if (_orgState(org)['scope'] != scope) _cursors[org] = {'scope': scope};
      }
      await _saveCursors();
    });
  }

  Future<Organization?> _org(String remote) => (_db.select(_db.organizations)
        ..where((t) => t.serverId.equals(serverId) & t.remoteId.equals(remote)))
      .getSingleOrNull();

  Future<Workspace?> _group(String? remote) => remote == null
      ? Future.value()
      : (_db.select(_db.workspaces)
            ..where(
                (t) => t.serverId.equals(serverId) & t.remoteId.equals(remote)))
          .getSingleOrNull();

  Future<Song?> _song(String remote) => (_db.select(_db.songs)
        ..where((t) => t.serverId.equals(serverId) & t.remoteId.equals(remote)))
      .getSingleOrNull();

  // ---- Receiving ----

  /// Null = all collections.
  Set<String>? _only;

  Future<void> _receiveContent() async {
    for (final org in _orgRoles.keys.toList()) {
      if (await _org(org) == null) continue;
      await _pull(org, 'song_shares', 'organization = {:org}', _applyShare);
      await _fetchNewlyShared(org);
      await _pull(org, 'songs', 'organization = {:org}', _applySong);
      await _pull(org, 'attachments', 'organization = {:org}', _applyAttachment);
      await _pull(org, 'song_versions', 'band.organization = {:org}', _applyVersion);
      await _receiveCalendar(org);
      await _pull(org, 'setlists', 'band.organization = {:org}', _applySetlist);
      await _receiveInk(org);
      if (_only case final only?
          when !only.contains('song_media') && !only.contains('group_marks')) {
        continue;
      }
      if (await _hasGroupWork()) {
        await _pull(org, 'song_media', 'organization = {:org}', _applyMedia);
        await _pull(org, 'group_marks', 'band.organization = {:org}', _applyInk);
      }
    }
  }

  /// Receives what changed in [collection] since the cursor, page by page.
  /// Revisions grow with every write on the server and become visible in
  /// order, so "after the last one seen" misses nothing.
  Future<void> _pull(
    String org,
    String collection,
    String scope,
    Future<void> Function(Record) apply,
  ) async {
    if (!(_only?.contains(collection) ?? true)) return;
    for (;;) {
      final since = number(_orgState(org)[collection]) ?? 0;
      final records = await _api.list(
        collection,
        filter: '$scope && revision > {:since}',
        params: {'org': org, 'since': since},
        perPage: _page,
      );
      if (records.isEmpty) return;
      _versionIdCache = null;
      await _db.transaction(() async {
        for (final r in records) {
          await apply(r);
        }
        _orgState(org)[collection] = revisionOf(records.last);
        await _saveCursors();
      });
      _report.received += records.length;
      if (records.length < _page) return;
    }
  }

  Future<void> _applyShare(Record r) async {
    final song = text(r['song']);
    final all = r['all_groups'] == true;
    final group = all ? null : await _group(text(r['band']));
    // A group of the organization the person is not in (managers see all
    // shares): kept, so the choice of groups can be shown.
    final groupId = all ? null : group?.id ?? text(r['band']);
    final row = await (_db.select(_db.songShares)
          ..where((t) =>
              t.serverId.equals(serverId) &
              t.songRemoteId.equals(song) &
              (all ? t.allGroups.equals(true) : t.workspaceId.equals(groupId!))))
        .getSingleOrNull();
    final active = !isDeleted(r);
    final known = row != null && !row.deleted && row.revision != notOnServer;
    final pending = row != null && row.dirty && row.revision != notOnServer;
    final remote = text(r['id']);
    if (row != null && row.id != remote && row.remoteId != remote) {
      await (_db.delete(_db.songShares)..where((t) => t.id.equals(row.id))).go();
    }
    await _db.into(_db.songShares).insertOnConflictUpdate(
          SongSharesCompanion.insert(
            id: row != null && row.remoteId == remote
                ? row.id
                : await _freeId('song_shares', remote),
            organizationId: (await _org(text(r['organization'])))!.id,
            songRemoteId: song,
            workspaceId: Value(groupId),
            allGroups: Value(all),
            serverId: Value(serverId),
            remoteId: Value(remote),
            revision: Value(revisionOf(r)),
            deleted: Value(pending ? row.deleted : !active),
            dirty: Value(pending && row.deleted == active),
          ),
        );
    final state = _orgState(text(r['organization']));
    // Everything is received from the start anyway: nothing to look up.
    final running = ['songs', 'attachments', 'song_versions']
        .any((c) => (number(state[c]) ?? 0) > 0);
    if (active && !known && running) {
      final todo = {...?(state['todo'] as List?), song};
      state['todo'] = todo.toList();
    }
  }

  /// Songs that were shared with (another of) the person's groups. The song
  /// and its files and versions may be older than the cursors, so they are
  /// fetched by song. The list is stored with the cursors: after an
  /// interruption the rest follows.
  Future<void> _fetchNewlyShared(String org) async {
    for (;;) {
      final todo = [...?(_orgState(org)['todo'] as List?)?.cast<String>()];
      if (todo.isEmpty) return;
      final part = todo.take(30).toList();
      Future<List<Record>> of(String collection, String field) => _all(
            collection,
            filter: '(${[
              for (var i = 0; i < part.length; i++) '$field = {:s$i}',
            ].join(' || ')})',
            params: {for (final (i, id) in part.indexed) 's$i': id},
          );
      final songs = await of('songs', 'id');
      final attachments = await of('attachments', 'song');
      final versions = await of('song_versions', 'song');
      final more = await _hasGroupWork();
      final media = more ? await of('song_media', 'song') : const <Record>[];
      final marks = more ? await of('group_marks', 'song') : const <Record>[];
      await _db.transaction(() async {
        for (final r in songs) {
          await _applySong(r);
        }
        for (final r in attachments) {
          await _applyAttachment(r);
        }
        for (final r in versions) {
          await _applyVersion(r);
        }
        for (final r in media) {
          await _applyMedia(r);
        }
        for (final r in marks) {
          await _applyInk(r);
        }
        _orgState(org)['todo'] = todo.skip(part.length).toList();
        await _saveCursors();
      });
      _report.received += songs.length + attachments.length + versions.length;
    }
  }

  Future<void> _applySong(Record r) async {
    final remote = text(r['id']);
    final row = await _song(remote);
    if (isDeleted(r)) {
      if (row == null) return;
      final base = decodeJsonMap(row.baseJson);
      final mine = songFieldsOf(row, base);
      if (row.dirty && !row.deleted && changedFields(mine, base).isNotEmpty) {
        await _keepAsVersion(row, SyncNotice.songKeptAsVersion);
      }
      // Someone else deleted it for the group; the person's own copy stays.
      if (row.originInstance == ownSongOrigin &&
          r['updated_by'] != _api.session!.userId) {
        await makeSongPersonal(_db, row);
        return;
      }
      await _dropSong(row);
      return;
    }
    final fields = songFields(r);
    final home = (await _org(text(r['organization'])))!;
    final org = home.id;
    if (row == null) {
      final id = await _freeId('songs', remote);
      await _db.into(_db.songs).insert(songCompanion(fields).copyWith(
            id: Value(id),
            serverId: Value(serverId),
            remoteId: Value(remote),
            organizationId: Value(org),
            inLibrary: Value(home.personal),
            ownerUserId: Value(textOrNull(r['created_by'])),
            revision: Value(revisionOf(r)),
            baseJson: Value(jsonEncode(fields)),
            createdAt: Value(DateTime.now()),
            updatedAt: Value(DateTime.now()),
          ));
      return;
    }
    if (revisionOf(r) < row.revision) return; // An older state, seen before.
    final base = row.revision == notOnServer ? null : decodeJsonMap(row.baseJson);
    if (row.deleted) {
      if (base != null && changedFields(fields, base).isNotEmpty) {
        await _notice(SyncNotice.deletionUndone, {'name': row.title});
      } else {
        // Nothing changed there: the deletion goes on as planned.
        await _touch(_db.songs, row.id, revisionOf(r));
        return;
      }
    }
    final mine = row.deleted ? {...base!} : songFieldsOf(row, base ?? fields);
    if (home.personal && !row.deleted) {
      // Two devices gave the song to different groups: both count.
      const key = 'meta.editions';
      mine[key] = joinEditions(mine[key], fields[key], base?[key]);
      base?[key] = fields[key];
    }
    final merge = mergeRecord(local: mine, base: base, remote: fields);
    final open = openConflicts(merge, _conflict(row.conflictJson));
    if (open.isNotEmpty) _report.conflicts++;
    await (_db.update(_db.songs)..where((t) => t.id.equals(row.id))).write(
      songCompanion(merge.local).copyWith(
        organizationId: Value(org),
        inLibrary: Value(home.personal),
        ownerUserId: Value(textOrNull(r['created_by'])),
        revision: Value(revisionOf(r)),
        baseJson: Value(jsonEncode(merge.base)),
        conflictJson: Value(open.isEmpty ? null : jsonEncode(open)),
        dirty: Value(merge.changes.isNotEmpty),
        deleted: const Value(false),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Fields? _conflict(String? json) => json == null ? null : decodeJsonMap(json);

  Future<void> _touch(TableInfo table, String id, int revision) =>
      _db.customStatement(
        'UPDATE ${table.actualTableName} SET revision = ? WHERE id = ?',
        [revision, id],
      );

  /// The server has accepted [fields]: from now on they are the common state.
  /// Without this, something typed while the request was on its way would look
  /// like a conflict with one's own change.
  Future<void> _acknowledge(TableInfo table, String id, Fields fields,
          [int? revision]) =>
      _db.customStatement(
        'UPDATE ${table.actualTableName} SET base_json = ?'
        '${revision == null ? '' : ', revision = $revision'} WHERE id = ?',
        [jsonEncode(fields), id],
      );

  /// Nothing to send any more; looked at once more in the transaction, the row
  /// may have been changed meanwhile.
  Future<void> _settled(
    TableInfo table,
    String id,
    Future<bool> Function() unchanged,
  ) =>
      _db.transaction(() async {
        if (!await unchanged()) return;
        await _db.customStatement(
          'UPDATE ${table.actualTableName} SET dirty = 0 WHERE id = ?',
          [id],
        );
      });

  Future<void> _applyAttachment(Record r) async {
    final remote = text(r['id']);
    final row = await (_db.select(_db.songAttachments)
          ..where(
              (t) => t.serverId.equals(serverId) & t.remoteId.equals(remote)))
        .getSingleOrNull();
    if (isDeleted(r)) {
      if (row != null) await _dropAttachment(row);
      return;
    }
    final song = await _song(text(r['song']));
    if (song == null) return; // Its song comes with the shares.
    final file = text(r['file']);
    final name = text(r['name']);
    if (row != null && row.dirty && row.revision != notOnServer) {
      // Renamed or deleted here, not sent yet: the own change goes on top.
      await _touch(_db.songAttachments, row.id, revisionOf(r));
      return;
    }
    await _db.into(_db.songAttachments).insertOnConflictUpdate(
          SongAttachmentsCompanion.insert(
            id: row?.id ?? await _freeId('song_attachments', remote),
            songId: song.id,
            kind: r['kind'] == 'score' ? 'score' : _kindOf(file),
            title: Value(name),
            sha256: Value(textOrNull(r['sha256'])),
            sizeBytes: Value(number(r['size_bytes'])),
            serverId: Value(serverId),
            remoteId: Value(remote),
            revision: Value(revisionOf(r)),
            baseJson: Value(jsonEncode({'name': name, 'file': file})),
            fileKey: row == null ? const Value.absent() : Value(row.fileKey),
            createdAt: Value(DateTime.tryParse(
                    text(r['created']).replaceFirst(' ', 'T')) ??
                DateTime.now()),
            updatedAt: Value(DateTime.now()),
            dirty: const Value(false),
            deleted: const Value(false),
          ),
        );
  }

  static String _kindOf(String file) =>
      switch (file.substring(file.lastIndexOf('.') + 1).toLowerCase()) {
        'pdf' => 'pdf',
        'musicxml' || 'xml' || 'mxl' => 'score',
        _ => 'image',
      };

  Future<SongVersion?> _version(String remote) =>
      (_db.select(_db.songVersions)
            ..where((t) =>
                t.serverId.equals(serverId) & t.remoteId.equals(remote)))
          .getSingleOrNull();

  Future<void> _applyVersion(Record r) async {
    final remote = text(r['id']);
    final row = await _version(remote);
    if (isDeleted(r)) {
      if (row == null) return;
      if (_hasOwnChanges(row)) {
        await _copyVersion(row, SyncNotice.versionKeptAsCopy);
      }
      await _dropVersion(row);
      return;
    }
    final song = await _song(text(r['song']));
    final group = await _group(text(r['band']));
    if (song == null || group == null) return;
    final fields = versionFields(r);
    if (row == null) {
      await _db.into(_db.songVersions).insert(versionCompanion(fields, null).copyWith(
            id: Value(await _freeId('song_versions', remote)),
            songId: Value(song.id),
            workspaceId: Value(group.id),
            serverId: Value(serverId),
            remoteId: Value(remote),
            revision: Value(revisionOf(r)),
            baseJson: Value(jsonEncode(fields)),
            createdBy: Value(textOrNull(r['created_by'])),
            createdAt: Value(DateTime.tryParse(
                    text(r['created']).replaceFirst(' ', 'T')) ??
                DateTime.now()),
            updatedAt: Value(DateTime.now()),
          ));
      return;
    }
    if (revisionOf(r) < row.revision) return;
    final base = row.revision == notOnServer ? null : decodeJsonMap(row.baseJson);
    if (row.deleted) {
      final content = changedFields(fields, base ?? const {})
        ..remove('is_default');
      if (base != null && content.isNotEmpty) {
        await _notice(SyncNotice.deletionUndone, {'name': row.name});
      } else {
        await _touch(_db.songVersions, row.id, revisionOf(r));
        return;
      }
    }
    final mine = row.deleted ? {...?base} : versionFieldsOf(row);
    for (final f in ['joined', 'in_set', 'capo']) {
      if (!fields.containsKey(f)) mine.remove(f);
    }
    final merge = mergeRecord(local: mine, base: base, remote: fields);
    // Who may edit and which version is the default are not worth a
    // question: the later choice counts.
    final open = openConflicts(merge, _conflict(row.conflictJson))
      ..remove('is_default')
      ..remove('edit_policy');
    if (open.isNotEmpty) _report.conflicts++;
    final oldFile = row.scoreFileKey;
    final next = versionCompanion(merge.local, row);
    await (_db.update(_db.songVersions)..where((t) => t.id.equals(row.id)))
        .write(next.copyWith(
      revision: Value(revisionOf(r)),
      baseJson: Value(jsonEncode(merge.base)),
      conflictJson: Value(open.isEmpty ? null : jsonEncode(open)),
      dirty: Value(merge.changes.isNotEmpty),
      deleted: const Value(false),
      updatedAt: Value(DateTime.now()),
    ));
    if (oldFile != null && next.scoreFileKey.present) {
      await _files.delete(oldFile);
    }
  }

  bool _hasOwnChanges(SongVersion v) {
    if (v.deleted) return false;
    final changes =
        changedFields(versionFieldsOf(v), decodeJsonMap(v.baseJson))
          ..remove('is_default')
          ..remove('edit_policy');
    return changes.isNotEmpty;
  }

  Future<Setlist?> _set(String remote) => (_db.select(_db.setlists)
        ..where((t) => t.serverId.equals(serverId) & t.remoteId.equals(remote)))
      .getSingleOrNull();

  Future<bool> _isLibrary(Workspace group) async =>
      (await libraryOn(_db, serverId))?.group.id == group.id;

  Future<List<SetlistItem>> _items(String setlistId) =>
      (_db.select(_db.setlistItems)
            ..where((t) => t.setlistId.equals(setlistId) & t.deleted.equals(false))
            ..orderBy([(t) => OrderingTerm(expression: t.position)]))
          .get();

  Map<String, String>? _versionIdCache;

  /// Local → server ids of versions; read once per batch of sets.
  Future<Map<String, String>> _versionIds() async =>
      _versionIdCache ??= await _versionIdsOf(_db, serverId);

  Future<void> _applySetlist(Record r) async {
    final remote = text(r['id']);
    final row = await _set(remote);
    final versions = await _versionIds();
    Future<Fields> mineOf(Setlist s) async =>
        setlistFieldsOf(s, await _items(s.id), (v) => _remoteVersion(versions, v),
            event: await _remoteOf(_db, 'events', s.eventId));
    if (isDeleted(r)) {
      if (row == null) return;
      if (!row.deleted &&
          changedFields(await mineOf(row), decodeJsonMap(row.baseJson))
              .isNotEmpty) {
        await _keepSet(row);
      } else {
        await _dropSet(row.id);
      }
      return;
    }
    final group = await _group(text(r['band']));
    if (group == null) return;
    final fields = setlistFields(r);
    if (row == null) {
      final id = await _freeId('setlists', remote);
      await _db.into(_db.setlists).insert(SetlistsCompanion.insert(
            id: id,
            workspaceId: group.id,
            name: text(fields['name']),
            gigDate: Value(parseServerDate(fields['gig_date'])),
            venue: Value(textOrNull(fields['venue'])),
            archived: Value(fields['archived'] == true),
            template: Value(fields['template'] == true),
            eventId: Value(await _localOf('events', text(fields['event']))),
            castJson: Value(jsonOrNull(fields['cast'])),
            inLibrary: Value(await _isLibrary(group)),
            serverId: Value(serverId),
            remoteId: Value(remote),
            revision: Value(revisionOf(r)),
            baseJson: Value(jsonEncode(fields)),
            createdAt: Value(DateTime.now()),
            updatedAt: Value(DateTime.now()),
          ));
      await _writeItems(id, fields['items']);
      return;
    }
    if (revisionOf(r) < row.revision) return;
    final base = row.revision == notOnServer ? null : decodeJsonMap(row.baseJson);
    // Not known there: the archive is this device's own.
    if (!fields.containsKey('archived')) {
      fields['archived'] = row.archived;
      base?['archived'] = row.archived;
    }
    if (!fields.containsKey('template')) {
      final event = await _remoteOf(_db, 'events', row.eventId);
      fields['template'] = row.template;
      base?['template'] = row.template;
      fields['event'] = event;
      base?['event'] = event;
    }
    if (row.deleted) {
      if (base != null && changedFields(fields, base).isNotEmpty) {
        await _notice(SyncNotice.deletionUndone, {'name': row.name});
      } else {
        await _touch(_db.setlists, row.id, revisionOf(r));
        return;
      }
    }
    final mine = row.deleted ? {...?base} : await mineOf(row);
    if (!fields.containsKey('cast')) mine.remove('cast');
    final merge = mergeRecord(local: mine, base: base, remote: fields);
    final open = openConflicts(merge, _conflict(row.conflictJson));
    if (open.isNotEmpty) _report.conflicts++;
    await (_db.update(_db.setlists)..where((t) => t.id.equals(row.id))).write(
      SetlistsCompanion(
        name: Value(text(merge.local['name'])),
        gigDate: Value(parseServerDate(merge.local['gig_date'])),
        venue: Value(textOrNull(merge.local['venue'])),
        archived: Value(merge.local['archived'] == true),
        template: Value(merge.local['template'] == true),
        // A date of the person alone is not known there.
        eventId: row.inLibrary && text(merge.local['event']).isEmpty
            ? const Value.absent()
            : Value(await _localOf('events', text(merge.local['event']))),
        castJson: merge.local.containsKey('cast')
            ? Value(jsonOrNull(merge.local['cast']))
            : const Value.absent(),
        revision: Value(revisionOf(r)),
        baseJson: Value(jsonEncode(merge.base)),
        conflictJson: Value(open.isEmpty ? null : jsonEncode(open)),
        dirty: Value(merge.changes.isNotEmpty),
        deleted: const Value(false),
        updatedAt: Value(DateTime.now()),
      ),
    );
    if (row.deleted || !sameValue(merge.local['items'], mine['items'])) {
      await _writeItems(row.id, merge.local['items']);
    }
  }

  Future<void> _writeItems(String setlistId, Object? items) =>
      writeSetlistItems(_db, serverId, setlistId, items);

  /// Songs and versions of a set may arrive after the set.
  Future<void> _linkSetItems() => _db.transaction(() async {
        final sets = await (_db.select(_db.setlists)
              ..where((t) =>
                  t.serverId.equals(serverId) & t.deleted.equals(false)))
            .get();
        for (final s in sets) {
          for (final i in await _items(s.id)) {
            if (i.songRemoteId == null) continue;
            final song = await _song(i.songRemoteId!);
            final id = song == null || song.deleted ? null : song.id;
            if (id == i.songId) continue;
            await (_db.update(_db.setlistItems)..where((t) => t.id.equals(i.id)))
                .write(SetlistItemsCompanion(songId: Value(id)));
          }
        }
      });

  // ---- Sending ----

  Expression<bool> _open(GeneratedColumn<bool> inLibrary) =>
      _frozen == null ? const Constant(true) : inLibrary.equals(false);

  JoinedSelectStatement _frozenSongs() => _db.selectOnly(_db.songs)
    ..addColumns([_db.songs.id])
    ..where(_db.songs.organizationId.equals(_frozen?.organization.id ?? ''));

  Future<void> _send() async {
    // Each record on its own: one the server refuses must not hold up the
    // others. Only a lost connection ends the run.
    Future<void> each<T>(
      List<T> rows,
      TableInfo table,
      String Function(T) id,
      Future<void> Function(T) send,
    ) async {
      for (final row in rows) {
        try {
          await send(row);
          await _setError(table, id(row), null);
        } on ServerException catch (e) {
          if (const {
            SyncProblem.offline,
            SyncProblem.signedOut,
            SyncProblem.appOutdated,
          }.contains(e.problem)) {
            rethrow;
          }
          // Stays marked as changed; the next run tries again.
          await _setError(table, id(row), e.code ?? e.problem.name);
        }
      }
    }

    final songs = await (_db.select(_db.songs)
          ..where((t) =>
              t.serverId.equals(serverId) &
              t.dirty.equals(true) &
              _open(t.inLibrary) &
              t.conflictJson.isNull()))
        .get();
    await each(songs, _db.songs, (s) => s.id, _sendSong);

    final shares = await (_db.select(_db.songShares)
          ..where((t) =>
              t.serverId.equals(serverId) &
              t.dirty.equals(true) &
              t.organizationId
                  .equals(_frozen?.organization.id ?? '')
                  .not()))
        .get();
    await each(shares, _db.songShares, (s) => s.id, _sendShare);

    final attachments = await (_db.select(_db.songAttachments)
          ..where((t) =>
              t.serverId.equals(serverId) &
              t.dirty.equals(true) &
              t.songId.isNotInQuery(_frozenSongs())))
        .get();
    await each(attachments, _db.songAttachments, (a) => a.id, _sendAttachment);

    final versions = await (_db.select(_db.songVersions)
          ..where((t) =>
              t.serverId.equals(serverId) &
              t.workspaceId.isNotNull() &
              t.workspaceId.equals(_frozen?.group.id ?? '').not() &
              t.dirty.equals(true) &
              t.conflictJson.isNull())
          // The version that becomes the default last: the server clears the
          // others itself.
          ..orderBy([(t) => OrderingTerm(expression: t.isDefault)]))
        .get();
    await each(versions, _db.songVersions, (v) => v.id, _sendVersion);

    await _sendCalendar(each);

    final sets = await (_db.select(_db.setlists)
          ..where((t) =>
              t.serverId.equals(serverId) &
              t.dirty.equals(true) &
              _open(t.inLibrary) &
              t.conflictJson.isNull()))
        .get();
    await each(sets, _db.setlists, (s) => s.id, _sendSet);
    await _sendInk();
  }

  /// Written, and announced to the screens, only when it changed.
  Future<void> _setError(TableInfo table, String id, String? code) async {
    final name = table.actualTableName;
    final row = await _db.customSelect(
      'SELECT sync_error FROM $name WHERE id = ?',
      variables: [Variable(id)],
    ).getSingleOrNull();
    if (row == null || row.data['sync_error'] == code) return;
    await _db.customUpdate(
      'UPDATE $name SET sync_error = ? WHERE id = ?',
      variables: [Variable(code), Variable(id)],
      updates: {table},
      updateKind: UpdateKind.update,
    );
  }

  Future<void> _sendSong(Song s) async {
    if (s.revision == notOnServer) {
      if (s.deleted) return _dropSong(s);
      final org = await (_db.select(_db.organizations)
            ..where((t) => t.id.equals(s.organizationId ?? '')))
          .getSingleOrNull();
      if (org == null) return; // Left the organization; see _removeWithdrawn.
      final shares = await (_db.select(_db.songShares)
            ..where((t) =>
                t.serverId.equals(serverId) &
                t.songRemoteId.equals(s.remoteId!) &
                t.deleted.equals(false)))
          .get();
      final groups = <String>[];
      for (final x in shares) {
        final g = await (_db.select(_db.workspaces)
              ..where((t) => t.id.equals(x.workspaceId ?? '')))
            .getSingleOrNull();
        if (g?.remoteId != null) groups.add(g!.remoteId!);
      }
      final fields = songFieldsOf(s, const {});
      final r = await _create('songs', {
        'id': s.remoteId,
        'organization': org.remoteId,
        ...songBody(fields, fields),
        'share_groups':
            shares.any((x) => x.allGroups) ? 'all' : groups,
      });
      _report.sent++;
      await _db.transaction(() async {
        await _acknowledge(_db.songs, s.id, fields, 1);
        // The real shares come with the next lists.
        await (_db.update(_db.songShares)
              ..where((t) =>
                  t.serverId.equals(serverId) &
                  t.songRemoteId.equals(s.remoteId!)))
            .write(const SongSharesCompanion(dirty: Value(false)));
        await _applySong(r);
      });
      return;
    }
    final base = decodeJsonMap(s.baseJson);
    if (s.deleted) {
      try {
        await _write(() => _api.update('songs', s.remoteId!, {
              'deleted': true,
              'revision': s.revision,
            }));
        _report.sent++;
        await _dropSong(s);
      } on ServerException catch (e) {
        // Changed there meanwhile: receiving decides (and says so).
        if (e.problem == SyncProblem.conflict) return;
        if (_refused(e)) {
          await _notice(SyncNotice.deletionRefused, {'name': s.title});
          await (_db.update(_db.songs)..where((t) => t.id.equals(s.id))).write(
              const SongsCompanion(deleted: Value(false), dirty: Value(false)));
          return;
        }
        rethrow;
      }
      return;
    }
    final mine = songFieldsOf(s, base);
    final changes = changedFields(mine, base);
    if (changes.isEmpty) {
      // A favourite, a changed mastery: nothing for the server.
      await _settled(_db.songs, s.id, () async {
        final now = await _song(s.remoteId!);
        return now != null &&
            !now.deleted &&
            changedFields(songFieldsOf(now, base), base).isEmpty;
      });
      return;
    }
    try {
      final r = await _write(() => _api.update('songs', s.remoteId!, {
            ...songBody(changes, mine),
            'revision': s.revision,
          }));
      _report.sent++;
      await _db.transaction(() async {
        await _acknowledge(_db.songs, s.id, {...base, ...changes});
        await _applySong(r);
      });
    } on ServerException catch (e) {
      if (e.problem == SyncProblem.conflict) {
        _sendAgain = true;
        await _applySong(await _api.view('songs', s.remoteId!));
        return;
      }
      if (_refused(e)) {
        // Deleted, withdrawn or no right to change it: keep the work.
        await _keepAsVersion(s, SyncNotice.songKeptAsVersion);
        await (_db.update(_db.songs)..where((t) => t.id.equals(s.id))).write(
            songCompanion(base).copyWith(dirty: const Value(false)));
        return;
      }
      rethrow;
    }
  }

  static bool _refused(ServerException e) =>
      e.problem == SyncProblem.forbidden || e.problem == SyncProblem.notFound;

  Future<void> _sendShare(SongShare s) async {
    final song = await _song(s.songRemoteId);
    // Shares of a new song go with it.
    if (song != null && song.revision == notOnServer) return;
    final group = s.workspaceId == null
        ? null
        : await (_db.select(_db.workspaces)
              ..where((t) => t.id.equals(s.workspaceId!)))
            .getSingleOrNull();
    final org = await (_db.select(_db.organizations)
          ..where((t) => t.id.equals(s.organizationId)))
        .getSingleOrNull();
    if (org == null || (!s.allGroups && group == null)) return;
    try {
      final Record r;
      if (s.revision == notOnServer) {
        if (s.deleted) {
          await (_db.delete(_db.songShares)..where((t) => t.id.equals(s.id)))
              .go();
          return;
        }
        r = await _createShare(s, org, group);
      } else {
        r = await _write(() => _api
            .update('song_shares', s.remoteId!, {'deleted': s.deleted}));
      }
      _report.sent++;
      await _db.transaction(() async {
        await (_db.update(_db.songShares)
              ..where((t) => t.id.equals(s.id) & t.deleted.equals(s.deleted)))
            .write(const SongSharesCompanion(dirty: Value(false)));
        await _applyShare(r);
        await _saveCursors();
      });
    } on ServerException catch (e) {
      if (!_refused(e) && e.problem != SyncProblem.invalid) rethrow;
      // Not allowed: back to what the server has.
      await (_db.update(_db.songShares)..where((t) => t.id.equals(s.id)))
          .write(SongSharesCompanion(
        dirty: const Value(false),
        deleted: Value(s.revision == notOnServer || !s.deleted),
      ));
      rethrow;
    }
  }

  Future<Record> _createShare(
      SongShare s, Organization org, Workspace? group) async {
    try {
      return await _create('song_shares', {
        'id': s.remoteId,
        'organization': org.remoteId,
        'song': s.songRemoteId,
        if (group != null) 'band': group.remoteId else 'all_groups': true,
      });
    } on ServerException catch (e) {
      if (e.problem != SyncProblem.invalid) rethrow;
      // Shared before and withdrawn, on another device: bring that one back.
      final old = await _api.list(
        'song_shares',
        filter: 'song = {:s} && band = {:b} && all_groups = {:all}',
        params: {
          's': s.songRemoteId,
          'b': group?.remoteId ?? '',
          'all': group == null,
        },
      );
      if (old.isEmpty) rethrow;
      if (!isDeleted(old.first)) return old.first;
      return _write(() => _api
          .update('song_shares', text(old.first['id']), {'deleted': false}));
    }
  }

  static const _uploadable = {'score', 'pdf', 'image'};

  Future<void> _sendAttachment(SongAttachment a) async {
    if (a.workspaceId != null) return _sendMedia(a);
    if (!_uploadable.contains(a.kind)) {
      // Links, audio and video stay on the device; the server does not take
      // them.
      await (_db.update(_db.songAttachments)..where((t) => t.id.equals(a.id)))
          .write(const SongAttachmentsCompanion(dirty: Value(false)));
      return;
    }
    final song = await (_db.select(_db.songs)
          ..where((t) => t.id.equals(a.songId)))
        .getSingleOrNull();
    if (song == null || song.remoteId == null || song.revision == notOnServer) {
      return;
    }
    if (a.revision == notOnServer) {
      if (a.deleted) return _dropAttachment(a);
      final bytes = a.fileKey == null ? null : await _files.read(a.fileKey!);
      if (bytes == null) return;
      final org = await (_db.select(_db.organizations)
            ..where((t) => t.id.equals(song.organizationId ?? '')))
          .getSingleOrNull();
      if (org == null) return;
      final id = a.remoteId ?? newId();
      if (a.remoteId == null) {
        // Fixed before sending, so a lost answer does not make a second file.
        await (_db.update(_db.songAttachments)..where((t) => t.id.equals(a.id)))
            .write(SongAttachmentsCompanion(remoteId: Value(id)));
      }
      final name = a.title ?? 'Datei';
      final r = await _create(
        'attachments',
        {
          'id': id,
          'organization': org.remoteId,
          'song': song.remoteId,
          'name': name,
          'sha256': a.sha256 ?? sha256Hex(bytes),
        },
        file: UploadFile(name: _fileName(name, a.fileKey!), bytes: bytes),
      );
      _report.sent++;
      await (_db.update(_db.songAttachments)..where((t) => t.id.equals(a.id)))
          .write(SongAttachmentsCompanion(
        revision: Value(revisionOf(r)),
        baseJson: Value(jsonEncode({'name': name, 'file': text(r['file'])})),
        dirty: const Value(false),
      ));
      return;
    }
    try {
      final r = await _write(() => _api.update('attachments', a.remoteId!, {
            if (a.deleted) 'deleted': true else 'name': a.title ?? 'Datei',
          }));
      _report.sent++;
      if (a.deleted) return _dropAttachment(a);
      await (_db.update(_db.songAttachments)..where((t) => t.id.equals(a.id)))
          .write(SongAttachmentsCompanion(
        revision: Value(revisionOf(r)),
        dirty: const Value(false),
      ));
    } on ServerException catch (e) {
      if (!_refused(e)) rethrow;
      if (a.deleted) {
        await _notice(SyncNotice.deletionRefused, {'name': a.title ?? ''});
      }
      await (_db.update(_db.songAttachments)..where((t) => t.id.equals(a.id)))
          .write(SongAttachmentsCompanion(
        title: Value(text(decodeJsonMap(a.baseJson)['name'])),
        deleted: const Value(false),
        dirty: const Value(false),
      ));
    }
  }

  /// [name] with the extension of the stored file: the server and the other
  /// devices tell the type by it.
  static String _fileName(String name, String key) {
    final ext = key.contains('.') ? key.substring(key.lastIndexOf('.')) : '';
    return name.toLowerCase().endsWith(ext) ? name : '$name$ext';
  }

  Future<void> _sendVersion(SongVersion v) async {
    final song = await (_db.select(_db.songs)
          ..where((t) => t.id.equals(v.songId)))
        .getSingleOrNull();
    final group = await (_db.select(_db.workspaces)
          ..where((t) => t.id.equals(v.workspaceId!)))
        .getSingleOrNull();
    if (song == null || song.revision == notOnServer || group == null) return;

    var row = v;
    if (row.revision == notOnServer) {
      if (row.deleted) return _dropVersion(row);
      final id = row.remoteId ?? newId();
      if (row.remoteId == null) {
        await (_db.update(_db.songVersions)..where((t) => t.id.equals(v.id)))
            .write(SongVersionsCompanion(remoteId: Value(id)));
      }
      final fields = versionFieldsOf(row);
      try {
        final r = await _withinAnOctave(
            {
              'id': id,
              'band': group.remoteId,
              'song': song.remoteId,
              ..._versionBody(fields)..remove('score_file'),
            },
            (body) => _create('song_versions', body));
        _report.sent++;
        await (_db.update(_db.songVersions)..where((t) => t.id.equals(v.id)))
            .write(SongVersionsCompanion(
          revision: Value(revisionOf(r)),
          // What the server decided itself (policy, first one is the
          // default) comes in below, through the usual merge.
          baseJson: Value(jsonEncode(versionFields(r))),
          editPolicy: Value(text(r['edit_policy'])),
          isDefault: Value(r['is_default'] == true),
        ));
        row = (await _version(id))!;
      } on ServerException catch (e) {
        if (!_refused(e)) rethrow;
        if (v.inSet) {
          // The set is refused, too, and becomes one of one's own; that is
          // told once. Its version comes along.
          await (_db.update(_db.songVersions)..where((t) => t.id.equals(v.id)))
              .write(const SongVersionsCompanion(
            workspaceId: Value(null),
            serverId: Value(null),
            remoteId: Value(null),
            baseJson: Value(null),
            editPolicy: Value('all'),
          ));
          return;
        }
        await _copyVersion(v, SyncNotice.versionKeptAsCopy);
        await _dropVersion(v);
        return;
      }
    }
    final base = decodeJsonMap(row.baseJson);
    if (row.deleted) {
      try {
        // With the state it was deleted in: a newer change of the content
        // makes receiving undo the deletion instead.
        final now = await _api.view('song_versions', row.remoteId!);
        final newer = changedFields(versionFields(now), base)
          ..remove('is_default')
          ..remove('edit_policy');
        if (newer.isNotEmpty) return;
        await _write(() =>
            _api.update('song_versions', row.remoteId!, {'deleted': true}));
        _report.sent++;
        await _dropVersion(row);
      } on ServerException catch (e) {
        if (!_refused(e)) rethrow;
        await _notice(SyncNotice.deletionRefused, {'name': row.name});
        await (_db.update(_db.songVersions)..where((t) => t.id.equals(row.id)))
            .write(versionCompanion(base, row)
                .copyWith(deleted: const Value(false), dirty: const Value(false)));
      }
      return;
    }
    final changes = changedFields(versionFieldsOf(row), base);
    if (changes.isEmpty) {
      await _settled(_db.songVersions, row.id, () async {
        final now = await _version(row.remoteId!);
        return now != null &&
            !now.deleted &&
            changedFields(versionFieldsOf(now), base).isEmpty;
      });
      return;
    }
    try {
      // Unlocking has to be its own step before the content.
      if (changes['edit_policy'] case final policy?
          when text(base['edit_policy']) == 'locked' && changes.length > 1) {
        final r = await _write(() => _api
            .update('song_versions', row.remoteId!, {'edit_policy': policy}));
        await _applyVersion(r);
        row = (await _version(row.remoteId!))!;
        if (row.conflictJson != null) return;
        changes.remove('edit_policy');
      }
      if (changes['score_file'] case final String score
          when score.startsWith(localScorePrefix)) {
        changes['score_file'] = await _uploadVersionScore(row, song);
      }
      final accepted = {...decodeJsonMap(row.baseJson), ...changes};
      final policy = changes.remove('edit_policy');
      Record? r;
      if (changes.isNotEmpty) {
        r = await _withinAnOctave(
            {..._versionBody(changes), 'revision': row.revision},
            (body) => _write(() =>
                _api.update('song_versions', row.remoteId!, body)));
      }
      if (policy != null) {
        // Locking comes last, or the content would be refused.
        r = await _write(() => _api
            .update('song_versions', row.remoteId!, {'edit_policy': policy}));
      }
      _report.sent++;
      final answer = r;
      if (answer == null) return;
      await _db.transaction(() async {
        await _acknowledge(_db.songVersions, row.id, accepted);
        await _applyVersion(answer);
      });
    } on ServerException catch (e) {
      if (e.problem == SyncProblem.conflict) {
        _sendAgain = true;
        await _applyVersion(await _api.view('song_versions', row.remoteId!));
        return;
      }
      if (!_refused(e)) rethrow;
      final now = (await _version(row.remoteId!)) ?? row;
      // The name of a set's version follows the set and is not worth a copy.
      if (_hasOwnChanges(now) &&
          !(now.inSet &&
              changedFields(versionFieldsOf(now), base)
                  .keys
                  .every((k) => k == 'name'))) {
        await _copyVersion(now, SyncNotice.versionKeptAsCopy);
      }
      await (_db.update(_db.songVersions)..where((t) => t.id.equals(row.id)))
          .write(versionCompanion(base, now).copyWith(dirty: const Value(false)));
    }
  }

  /// Servers before 0.1.15 only take versions moved by less than an octave:
  /// there it is at least the right key.
  Future<Record> _withinAnOctave(Map<String, Object?> body,
      Future<Record> Function(Map<String, Object?> body) send) async {
    try {
      return await send(body);
    } on ServerException catch (e) {
      final steps = body['transpose'];
      if (steps is! int || steps.abs() < 12 || !e.codes.containsKey('transpose')) {
        rethrow;
      }
      return send({...body, 'transpose': steps.remainder(12)});
    }
  }

  Map<String, Object?> _versionBody(Fields f) => {
        for (final e in f.entries)
          e.key: switch (e.key) {
            'transpose' || 'tempo' || 'capo' => e.value ?? 0,
            'sequence' => e.value,
            'is_default' || 'joined' || 'in_set' => e.value == true,
            _ => e.value ?? '',
          },
      };

  Future<String> _uploadVersionScore(SongVersion v, Song song) async {
    final bytes = await _files.read(v.scoreFileKey!);
    if (bytes == null) {
      throw const ServerException(SyncProblem.other, codes: {'file': 'missing'});
    }
    final org = await (_db.select(_db.organizations)
          ..where((t) => t.id.equals(song.organizationId!)))
        .getSingle();
    final r = await _create(
      'version_files',
      {
        'id': newId(),
        'organization': org.remoteId,
        'song': song.remoteId,
        'version': v.remoteId,
        'sha256': sha256Hex(bytes),
      },
      file: UploadFile(name: _fileName('noten', v.scoreFileKey!), bytes: bytes),
    );
    final id = text(r['id']);
    await (_db.update(_db.songVersions)..where((t) => t.id.equals(v.id)))
        .write(SongVersionsCompanion(scoreFileRemoteId: Value(id)));
    return id;
  }

  Future<void> _sendSet(Setlist s) async {
    _versionIdCache = null;
    final group = await (_db.select(_db.workspaces)
          ..where((t) => t.id.equals(s.workspaceId)))
        .getSingleOrNull();
    if (group == null) return;
    final versions = await _versionIds();
    final mine = setlistFieldsOf(s, await _items(s.id), (v) => _remoteVersion(versions, v),
            event: await _remoteOf(_db, 'events', s.eventId));
    if (s.revision == notOnServer) {
      if (s.deleted) return _dropSet(s.id);
      final id = s.remoteId ?? newId();
      if (s.remoteId == null) {
        await (_db.update(_db.setlists)..where((t) => t.id.equals(s.id)))
            .write(SetlistsCompanion(remoteId: Value(id)));
      }
      try {
        final r = await _create('setlists', {
          'id': id,
          'band': group.remoteId,
          for (final e in mine.entries) e.key: e.value ?? '',
        });
        _report.sent++;
        await (_db.update(_db.setlists)..where((t) => t.id.equals(s.id))).write(
          SetlistsCompanion(
            revision: Value(revisionOf(r)),
            baseJson: Value(jsonEncode(setlistFields(r))),
            dirty: const Value(false),
          ),
        );
      } on ServerException catch (e) {
        if (!_refused(e) && e.problem != SyncProblem.invalid) rethrow;
        await _keepSet(s);
      }
      return;
    }
    final base = decodeJsonMap(s.baseJson);
    if (s.deleted) {
      try {
        final now = await _api.view('setlists', s.remoteId!);
        if (changedFields(setlistFields(now), base).isNotEmpty) return;
        await _write(
            () => _api.update('setlists', s.remoteId!, {'deleted': true}));
        _report.sent++;
        await _dropSet(s.id);
      } on ServerException catch (e) {
        if (!_refused(e)) rethrow;
        await _notice(SyncNotice.deletionRefused, {'name': s.name});
        await _resetSet(s, base);
      }
      return;
    }
    final changes = changedFields(mine, base);
    if (changes.isEmpty) {
      return _settled(_db.setlists, s.id, () async {
        final now = await _set(s.remoteId!);
        if (now == null || now.deleted) return false;
        final fields = setlistFieldsOf(now, await _items(now.id), (v) => _remoteVersion(versions, v),
            event: await _remoteOf(_db, 'events', now.eventId));
        return changedFields(fields, base).isEmpty;
      });
    }
    try {
      final r = await _write(() => _api.update('setlists', s.remoteId!, {
            for (final e in changes.entries) e.key: e.value ?? '',
            'revision': s.revision,
          }));
      _report.sent++;
      await _db.transaction(() async {
        await _acknowledge(_db.setlists, s.id, {...base, ...changes});
        await _applySetlist(r);
      });
    } on ServerException catch (e) {
      if (e.problem == SyncProblem.conflict) {
        _sendAgain = true;
        final now = await _api.view('setlists', s.remoteId!);
        await _db.transaction(() => _applySetlist(now));
        return;
      }
      if (!_refused(e)) rethrow;
      await _copySet(s, SyncNotice.setKeptAsCopy);
      await _resetSet(s, base);
    }
  }

  Future<void> _resetSet(Setlist s, Fields base) => _db.transaction(() async {
        await (_db.update(_db.setlists)..where((t) => t.id.equals(s.id))).write(
          SetlistsCompanion(
            name: Value(text(base['name'])),
            gigDate: Value(parseServerDate(base['gig_date'])),
            venue: Value(textOrNull(base['venue'])),
            archived: Value(base['archived'] == true),
            template: Value(base['template'] == true),
            castJson: base.containsKey('cast')
                ? Value(jsonOrNull(base['cast']))
                : const Value.absent(),
            deleted: const Value(false),
            dirty: const Value(false),
          ),
        );
        await _writeItems(s.id, base['items']);
      });

  // ---- Keeping work that cannot be sent ----

  /// The content of a group's version as a version of one's own.
  Future<void> _copyVersion(SongVersion v, SyncNotice kind) async {
    await _db.into(_db.songVersions).insert(v.toCompanion(false).copyWith(
          id: Value(newId()),
          workspaceId: const Value(null),
          serverId: const Value(null),
          remoteId: const Value(null),
          revision: const Value(notOnServer),
          baseJson: const Value(null),
          conflictJson: const Value(null),
          syncError: const Value(null),
          scoreFileRemoteId: const Value(null),
          scoreFileKey: Value(await _copyFile(v.scoreFileKey)),
          isDefault: const Value(false),
          inSet: const Value(false),
          editPolicy: const Value('all'),
          deleted: const Value(false),
          dirty: const Value(true),
        ));
    await _notice(kind, {'name': v.name, 'song': v.songId});
  }

  Future<String?> _copyFile(String? key) async {
    if (key == null) return null;
    final bytes = await _files.read(key);
    if (bytes == null) return null;
    final copy = FileStore.newKey(FileStore.localSpace, key);
    await _files.write(copy, bytes);
    return copy;
  }

  /// An own change of a song that may not be sent, as a version of one's own.
  Future<void> _keepAsVersion(Song s, SyncNotice kind) async {
    await _db.into(_db.songVersions).insert(SongVersionsCompanion.insert(
          id: newId(),
          songId: s.id,
          name: s.title,
          songKey: Value(s.songKey),
          bpm: Value(s.bpm),
          bodyChordPro: Value(s.bodyChordPro),
          createdAt: Value(DateTime.now()),
          updatedAt: Value(DateTime.now()),
          dirty: const Value(true),
        ));
    await _notice(kind, {'name': s.title, 'song': s.id});
  }

  /// Turns the set into one of one's own.
  Future<void> _keepSet(Setlist s) async {
    await (_db.update(_db.setlists)..where((t) => t.id.equals(s.id))).write(
      const SetlistsCompanion(
        workspaceId: Value('local'),
        serverId: Value(null),
        remoteId: Value(null),
        revision: Value(notOnServer),
        baseJson: Value(null),
        conflictJson: Value(null),
        syncError: Value(null),
      ),
    );
    await _notice(SyncNotice.setKeptAsCopy, {'name': s.name, 'set': s.id});
  }

  Future<void> _copySet(Setlist s, SyncNotice kind) =>
      _db.transaction(() async {
        final id = newId();
        await _db.into(_db.setlists).insert(SetlistsCompanion.insert(
              id: id,
              workspaceId: 'local',
              name: s.name,
              gigDate: Value(s.gigDate),
              venue: Value(s.venue),
              castJson: Value(s.castJson),
              createdAt: Value(DateTime.now()),
              updatedAt: Value(DateTime.now()),
              dirty: const Value(true),
            ));
        for (final i in await _items(s.id)) {
          await _db.into(_db.setlistItems).insert(
              i.toCompanion(false).copyWith(id: Value(newId()), setlistId: Value(id)));
        }
        await _notice(kind, {'name': s.name, 'set': id});
      });

  // ---- Removing ----

  /// Removes what the person may not see any more: songs without a share for
  /// one of their groups, with files and versions, and the versions and sets
  /// of groups they left. Shares and memberships say so; that a record is
  /// missing in a list would not be enough.
  Future<void> _removeWithdrawn() async {
    final orgs = {
      for (final o in await (_db.select(_db.organizations)
            ..where((t) => t.serverId.equals(serverId)))
          .get())
        o.id: o,
    };
    final groups = {
      for (final g in await (_db.select(_db.workspaces)
            ..where((t) => t.serverId.equals(serverId)))
          .get())
        g.id: g,
    };
    // Shares of organizations the person left are worth nothing.
    await (_db.delete(_db.songShares)
          ..where((t) =>
              t.serverId.equals(serverId) &
              t.organizationId.isNotIn(orgs.keys)))
        .go();
    final all = <String>{};
    final byGroup = <String, Set<String>>{};
    for (final s in await (_db.select(_db.songShares)
          ..where((t) => t.serverId.equals(serverId) & t.deleted.equals(false)))
        .get()) {
      if (s.allGroups) {
        all.add(s.songRemoteId);
      } else {
        byGroup.putIfAbsent(s.workspaceId!, () => {}).add(s.songRemoteId);
      }
    }
    bool inGroup(Workspace g, String song) =>
        all.contains(song) || (byGroup[g.id]?.contains(song) ?? false);

    for (final song in await (_db.select(_db.songs)
          ..where((t) => t.serverId.equals(serverId)))
        .get()) {
      final org = orgs[song.organizationId];
      final manages = org?.myRole == 'admin' || org?.myRole == 'librarian';
      final visible = org != null &&
          (manages ||
              all.contains(song.remoteId) ||
              groups.values.any((g) =>
                  g.myRole != null &&
                  g.organizationId == org.id &&
                  inGroup(g, song.remoteId!)));
      if (!visible) {
        await _withdraw(song);
        continue;
      }
      if (org.myRole == 'admin') continue;
      for (final v in await (_db.select(_db.songVersions)
            ..where((t) => t.songId.equals(song.id) & t.serverId.equals(serverId)))
          .get()) {
        final g = groups[v.workspaceId];
        if (g == null || g.myRole == null || !inGroup(g, song.remoteId!)) {
          if (_hasOwnChanges(v)) {
            await _copyVersion(v, SyncNotice.versionKeptAsCopy);
          }
          await _dropVersion(v);
          _report.removed++;
        }
      }
    }
    await _removeGroupContent((id, song) {
      final g = groups[id];
      if (g == null) return false;
      if (orgs[g.organizationId]?.myRole == 'admin') return true;
      return g.myRole != null && inGroup(g, song);
    });
    _versionIdCache = null;
    final versions = await _versionIds();
    for (final s in await (_db.select(_db.setlists)
          ..where((t) => t.serverId.equals(serverId)))
        .get()) {
      final g = groups[s.workspaceId];
      if (g != null &&
          (g.myRole != null || orgs[g.organizationId]?.myRole == 'admin')) {
        continue;
      }
      final mine = setlistFieldsOf(s, await _items(s.id), (v) => _remoteVersion(versions, v),
            event: await _remoteOf(_db, 'events', s.eventId));
      if (!s.deleted &&
          changedFields(mine, decodeJsonMap(s.baseJson)).isNotEmpty) {
        await _keepSet(s);
      } else {
        await _dropSet(s.id);
      }
      _report.removed++;
    }
    await _removeCalendar((id) {
      final g = groups[id];
      return g != null &&
          (g.myRole != null || orgs[g.organizationId]?.myRole == 'admin');
    });
  }

  Future<void> _withdraw(Song song) async {
    _report.removed++;
    // The person's own song from this device: it was theirs before it was
    // the group's and becomes personal again.
    if (song.originInstance == ownSongOrigin) {
      await makeSongPersonal(_db, song);
      return;
    }
    final base = decodeJsonMap(song.baseJson);
    if (song.dirty &&
        !song.deleted &&
        changedFields(songFieldsOf(song, base), base).isNotEmpty) {
      await _notice(SyncNotice.songWithdrawn, {'name': song.title});
    }
    await _dropSong(song);
  }

  /// Removes a song with its files and the group's versions. Own versions
  /// stay, without the notes, which belong to the song: when it is shared
  /// again they are back.
  /// What was not sent yet is kept as an own version too.
  Future<void> _dropSong(Song song) async {
    await _db.transaction(() async {
      for (final a in await (_db.select(_db.songAttachments)
            ..where((t) => t.songId.equals(song.id)))
          .get()) {
        if (a.dirty && !a.deleted && a.revision == notOnServer && !song.deleted) {
          await _notice(SyncNotice.songWithdrawn, {'name': a.title ?? song.title});
        }
        // Recordings and links only this device has are the person's own, like
        // own versions: when the song is shared again they are back.
        if (a.workspaceId == null &&
            a.revision == notOnServer &&
            !a.deleted &&
            !_uploadable.contains(a.kind)) {
          continue;
        }
        await _dropAttachment(a);
      }
      for (final v in await (_db.select(_db.songVersions)
            ..where((t) =>
                t.songId.equals(song.id) &
                t.serverId.isNotNull() &
                t.dirty.equals(true)))
          .get()) {
        if (!song.deleted && _hasOwnChanges(v)) {
          await _copyVersion(v, SyncNotice.versionKeptAsCopy);
        }
      }
      for (final v in await (_db.select(_db.songVersions)
            ..where((t) => t.songId.equals(song.id)))
          .get()) {
        if (v.serverId != null) {
          await _dropVersion(v);
        } else if (v.scoreDoc != null || v.scoreFileKey != null) {
          if (v.scoreFileKey != null) await _files.delete(v.scoreFileKey!);
          await (_db.update(_db.songVersions)..where((t) => t.id.equals(v.id)))
              .write(const SongVersionsCompanion(
            scoreDoc: Value(null),
            scoreFileKey: Value(null),
          ));
        }
      }
      await (_db.update(_db.setlistItems)
            ..where((t) => t.songId.equals(song.id)))
          .write(const SetlistItemsCompanion(songId: Value(null)));
      await (_db.delete(_db.songParts)..where((t) => t.songId.equals(song.id)))
          .go();
      await (_db.delete(_db.songs)..where((t) => t.id.equals(song.id))).go();
    });
  }

  Future<void> _dropAttachment(SongAttachment a) async {
    if (a.fileKey != null) await _files.delete(a.fileKey!);
    await (_db.delete(_db.songAttachments)..where((t) => t.id.equals(a.id)))
        .go();
  }

  Future<void> _dropVersion(SongVersion v) async {
    // Entries keep naming it as the server does, so that they do not look
    // changed on this device.
    if (v.remoteId case final remote? when v.serverId == serverId) {
      await (_db.update(_db.setlistItems)
            ..where((t) => t.versionId.equals(v.id)))
          .write(SetlistItemsCompanion(versionId: Value(remote)));
    }
    if (v.scoreFileKey != null) await _files.delete(v.scoreFileKey!);
    await (_db.delete(_db.songVersions)..where((t) => t.id.equals(v.id))).go();
  }

  Future<void> _dropSet(String id) => _db.transaction(() async {
        await (_db.delete(_db.setlistItems)
              ..where((t) => t.setlistId.equals(id)))
            .go();
        await (_db.delete(_db.setlists)..where((t) => t.id.equals(id))).go();
      });

  // ---- Files ----

  Future<void> _fetchFiles() async {
    final missing = await (_db.select(_db.songAttachments)
          ..where((t) =>
              t.serverId.equals(serverId) &
              t.fileKey.isNull() &
              t.deleted.equals(false) &
              t.revision.isBiggerThanValue(notOnServer)))
        .get();
    for (final a in missing) {
      final name = text(decodeJsonMap(a.baseJson)['file']);
      if (name.isEmpty) continue;
      final bytes = await _download(
          a.workspaceId == null ? 'attachments' : 'song_media',
          a.remoteId!,
          name,
          a.sha256,
          progress: a.workspaceId == null ? null : a.id);
      if (bytes == null) continue;
      final key = FileStore.newKey(serverId, name);
      await _files.write(key, bytes);
      await (_db.update(_db.songAttachments)..where((t) => t.id.equals(a.id)))
          .write(SongAttachmentsCompanion(
        fileKey: Value(key),
        sizeBytes: Value(bytes.length),
        sha256: Value(a.sha256 ?? sha256Hex(bytes)),
      ));
      _report.files++;
    }
    await _deriveScores();

    final versions = await (_db.select(_db.songVersions)
          ..where((t) =>
              t.serverId.equals(serverId) &
              t.scoreFileKey.isNull() &
              t.scoreFileRemoteId.isNotNull() &
              t.deleted.equals(false)))
        .get();
    for (final v in versions) {
      final Record file;
      try {
        file = await _api.view('version_files', v.scoreFileRemoteId!);
      } on ServerException catch (e) {
        if (e.problem == SyncProblem.notFound) continue;
        rethrow;
      }
      final name = text(file['file']);
      final bytes = await _download(
          'version_files', v.scoreFileRemoteId!, name, textOrNull(file['sha256']));
      if (bytes == null) continue;
      final key = FileStore.newKey(serverId, name);
      await _files.write(key, bytes);
      final score = _parse(bytes);
      await (_db.update(_db.songVersions)
            // Only if it is still the score the version has.
            ..where((t) =>
                t.id.equals(v.id) &
                t.scoreFileRemoteId.equals(v.scoreFileRemoteId!)))
          .write(SongVersionsCompanion(
        scoreFileKey: Value(key),
        scoreDoc: Value(score == null ? null : encodeSongScore(score)),
        scoreFormatVersion: const Value(songScoreFormatVersion),
      ));
      _report.files++;
    }
  }

  Future<Uint8List?> _download(
      String collection, String id, String name, String? sum,
      {String? progress}) async {
    try {
      final bytes = await _api.download(collection, id, name,
          onProgress: progress == null
              ? null
              : (part) => onTransfer?.call(progress, part));
      // Cut off on the way: next time.
      if (sum != null && sum.isNotEmpty && sha256Hex(bytes) != sum) return null;
      return bytes;
    } on ServerException catch (e) {
      // Deleted or withdrawn since the list was read.
      if (_refused(e)) return null;
      rethrow;
    } finally {
      if (progress != null) onTransfer?.call(progress, null);
    }
  }

  static SongScore? _parse(Uint8List bytes) {
    try {
      return MusicXmlScoreImport.fromBytes(bytes);
    } catch (_) {
      return null;
    }
  }

  /// The notes shown for a song come from its newest score file.
  Future<void> _deriveScores() async {
    final rows = await (_db.select(_db.songAttachments)
          ..where((t) =>
              t.serverId.equals(serverId) &
              t.kind.equals('score') &
              t.deleted.equals(false) &
              t.fileKey.isNotNull())
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .get();
    final newest = {for (final a in rows) a.songId: a};
    for (final a in newest.values) {
      final song = await (_db.select(_db.songs)
            ..where((t) => t.id.equals(a.songId)))
          .getSingleOrNull();
      if (song == null || song.scoreSource == a.sha256) continue;
      final score = _parse((await _files.read(a.fileKey!))!);
      await (_db.update(_db.songs)..where((t) => t.id.equals(song.id))).write(
        SongsCompanion(
          scoreDoc: Value(score == null ? null : encodeSongScore(score)),
          scoreFormatVersion: const Value(songScoreFormatVersion),
          scoreSource: Value(a.sha256),
        ),
      );
    }
    // The score was deleted: no notes either.
    for (final s in await (_db.select(_db.songs)
          ..where((t) =>
              t.serverId.equals(serverId) & t.scoreSource.isNotNull()))
        .get()) {
      if (newest.containsKey(s.id)) continue;
      final any = await (_db.select(_db.songAttachments)
            ..where((t) =>
                t.songId.equals(s.id) &
                t.kind.equals('score') &
                t.deleted.equals(false)))
          .get();
      if (any.isNotEmpty) continue;
      await (_db.update(_db.songs)..where((t) => t.id.equals(s.id))).write(
          const SongsCompanion(scoreDoc: Value(null), scoreSource: Value(null)));
    }
  }
}

/// [Songs.originInstance] of songs that were added to a server from this
/// device.
const String ownSongOrigin = 'local';

/// Writes the entries of a set from their stored form.
Future<void> writeSetlistItems(
  AppDatabase db,
  String serverId,
  String setlistId,
  Object? items,
) =>
    db.transaction(() async {
      // Versions only this device has are not named there; they stay.
      final own = {
        for (final r in await (db.select(db.setlistItems).join([
          innerJoin(db.songVersions,
              db.songVersions.id.equalsExp(db.setlistItems.versionId)),
        ])
              ..where(db.setlistItems.setlistId.equals(setlistId) &
                  db.songVersions.serverId.isNull()))
            .get())
          (
            r.readTable(db.setlistItems).id.split('/').last,
            r.readTable(db.setlistItems).songRemoteId,
          ): r.readTable(db.songVersions).id,
      };
      await (db.delete(db.setlistItems)
            ..where((t) => t.setlistId.equals(setlistId)))
          .go();
      if (items is! List) return;
      for (final (position, raw) in items.indexed) {
        if (raw is! Map) continue;
        final json = raw.cast<String, Object?>();
        final song = textOrNull(json['song']);
        final songRow = song == null
            ? null
            : await (db.select(db.songs)
                  ..where((t) =>
                      t.serverId.equals(serverId) & t.remoteId.equals(song)))
                .getSingleOrNull();
        final version = json['version'];
        final versionRow = version is! String || version.isEmpty
            ? null
            : await (db.select(db.songVersions)
                  ..where((t) =>
                      t.serverId.equals(serverId) & t.remoteId.equals(version)))
                .getSingleOrNull();
        var id = text(json['id']);
        if (id.isEmpty) id = newId();
        final taken = await (db.select(db.setlistItems)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        await db.into(db.setlistItems).insert(setlistItemCompanion(
              json,
              // Two servers with the same data: the entry's id is free only
              // once.
              id: taken == null ? id : '$setlistId/$id',
              // An unknown version is kept by its id; the group's default is
              // shown until it arrives.
              versionId: version is String
                  ? (version.isEmpty ? '' : versionRow?.id ?? version)
                  : own[(id, song)],
              setlistId: setlistId,
              position: position,
              songId: songRow?.id,
            ));
      }
    });

/// Cuts a song's tie to its server; it stays on this device with its files.
/// The versions of groups are not the person's and go.
Future<void> makeSongPersonal(AppDatabase db, Song song) =>
    db.transaction(() async {
      await (db.delete(db.songVersions)
            ..where((t) => t.songId.equals(song.id) & t.serverId.isNotNull()))
          .go();
      // Files others added belong to the group.
      await (db.delete(db.songAttachments)
            ..where((t) =>
                t.songId.equals(song.id) & t.fileKey.like('${song.serverId}/%')))
          .go();
      await (db.update(db.songAttachments)
            ..where((t) => t.songId.equals(song.id)))
          .write(const SongAttachmentsCompanion(
        workspaceId: Value(null),
        serverId: Value(null),
        remoteId: Value(null),
        revision: Value(notOnServer),
        baseJson: Value(null),
        syncError: Value(null),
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
        deleted: Value(false),
      ));
    });

/// Whether pen marks could be sent. They are not named among what waits: those
/// on a version only this device has never leave it.
Future<bool> inkWaiting(AppDatabase db, String serverId) async =>
    await (db.select(db.inkLayers).join([
      innerJoin(db.songs, db.songs.id.equalsExp(db.inkLayers.songId)),
    ])
          ..where(db.songs.serverId.equals(serverId) &
              db.songs.revision.isBiggerThanValue(notOnServer) &
              db.inkLayers.dirty.equals(true))
          ..limit(1))
        .getSingleOrNull() !=
    null;

/// How many changes wait to be sent to [serverId].
Future<int> pendingChanges(AppDatabase db, String serverId) async =>
    (await pendingNames(db, serverId)).length;

/// What waits to be sent, by name: shown before a server is removed.
Future<List<String>> pendingNames(AppDatabase db, String serverId) async {
  final names = <String>[];
  for (final s in await (db.select(db.songs)
        ..where((t) => t.serverId.equals(serverId) & t.dirty.equals(true)))
      .get()) {
    final base = decodeJsonMap(s.baseJson);
    if (s.deleted ||
        s.revision == notOnServer ||
        changedFields(songFieldsOf(s, base), base).isNotEmpty) {
      names.add(s.title);
    }
  }
  for (final v in await (db.select(db.songVersions)
        ..where((t) => t.serverId.equals(serverId) & t.dirty.equals(true)))
      .get()) {
    if (v.deleted ||
        v.revision == notOnServer ||
        changedFields(versionFieldsOf(v), decodeJsonMap(v.baseJson))
            .isNotEmpty) {
      names.add(v.name);
    }
  }
  final attachments = await (db.select(db.songAttachments)
        ..where((t) =>
            t.serverId.equals(serverId) &
            t.dirty.equals(true) &
            (t.kind.isIn(SyncEngine._uploadable) | t.workspaceId.isNotNull())))
      .get();
  names.addAll([for (final a in attachments) a.title ?? a.kind]);
  final shares = await (db.select(db.songShares).join([
    innerJoin(
        db.songs,
        db.songs.remoteId.equalsExp(db.songShares.songRemoteId) &
            db.songs.serverId.equalsExp(db.songShares.serverId)),
  ])
        ..where(db.songShares.serverId.equals(serverId) &
            db.songShares.dirty.equals(true) &
            db.songs.revision.isBiggerThanValue(notOnServer)))
      .get();
  names.addAll([for (final s in shares) s.readTable(db.songs).title]);
  final versionIds = await _versionIdsOf(db, serverId);
  for (final s in await (db.select(db.setlists)
        ..where((t) => t.serverId.equals(serverId) & t.dirty.equals(true)))
      .get()) {
    final items = await (db.select(db.setlistItems)
          ..where((t) => t.setlistId.equals(s.id) & t.deleted.equals(false))
          ..orderBy([(t) => OrderingTerm(expression: t.position)]))
        .get();
    if (s.deleted ||
        s.revision == notOnServer ||
        changedFields(setlistFieldsOf(s, items, (v) => _remoteVersion(versionIds, v),
                    event: await _remoteOf(db, 'events', s.eventId)),
                decodeJsonMap(s.baseJson))
            .isNotEmpty) {
      names.add(s.name);
    }
  }
  names.addAll(await _pendingCalendar(db, serverId));
  return names;
}

/// Local → server ids of versions; '' for those [serverId] does not have.
Future<Map<String, String>> _versionIdsOf(
    AppDatabase db, String serverId) async {
  // Without the texts and notes.
  final v = db.songVersions;
  final rows = await (db.selectOnly(v)
        ..addColumns([v.id, v.serverId, v.remoteId]))
      .get();
  return {
    for (final r in rows)
      r.read(v.id)!: r.read(v.serverId) == serverId
          ? r.read(v.remoteId) ?? ''
          : '',
  };
}

/// The server's id of the version [id] of an entry. One that is not on this
/// device (not yet, or deleted) is kept by the server's id already.
String? _remoteVersion(Map<String, String> versions, String id) =>
    switch (versions[id]) { null => id, '' => null, final remote => remote };
