part of 'sync_engine.dart';

/// How a field is kept on both sides.
enum _Kind { text, date, flag, json, group, event, rehearsal, poll, post, user }

/// A collection whose records are plain rows: dates, rehearsals, polls, posts
/// and what members reply. Songs, versions and sets have rules of their own; these have
/// not, so one description each is enough.
class PlainTable {
  const PlainTable._(this.collection, this.table, this.fields, {
    this.fixed = const {},
    this.own = false,
  });

  final String collection;
  final String table;

  /// Server field → (column, kind). What can change.
  final Map<String, (String, _Kind)> fields;

  /// What a record belongs to; set once.
  final Map<String, (String, _Kind)> fixed;

  /// Replies: each belongs to one person, and their last word counts.
  final bool own;

  static const _band = {'band': ('workspace_id', _Kind.group)};

  static const events = PlainTable._('events', 'events', {
    'title': ('title', _Kind.text),
    'type': ('type', _Kind.text),
    'starts_at': ('starts_at', _Kind.date),
    'ends_at': ('ends_at', _Kind.date),
    'location': ('location', _Kind.text),
    'meeting_point': ('meeting_point', _Kind.text),
    'contact': ('contact', _Kind.text),
    'clothing': ('clothing', _Kind.text),
    'equipment': ('equipment', _Kind.text),
    'travel': ('travel', _Kind.text),
    'parking': ('parking', _Kind.text),
    'catering': ('catering', _Kind.text),
    'notes': ('notes', _Kind.text),
    'cast': ('cast_json', _Kind.json),
  }, fixed: _band);

  static const rehearsals = PlainTable._('rehearsals', 'rehearsals', {
    'title': ('title', _Kind.text),
    'starts_at': ('starts_at', _Kind.date),
    'event': ('event_id', _Kind.event),
    'agenda': ('agenda', _Kind.text),
    'goals': ('goals', _Kind.text),
    'follow_up': ('follow_up', _Kind.text),
    // Songs and to-dos, from `workspace_tasks`.
    'tasks': ('', _Kind.json),
    'plan': ('plan_json', _Kind.json),
  }, fixed: _band);

  static const polls = PlainTable._('polls', 'availability_polls', {
    'title': ('title', _Kind.text),
    'options': ('options_json', _Kind.json),
    'closed': ('closed', _Kind.flag),
  }, fixed: _band);

  static const replies = PlainTable._('event_replies', 'event_rsvps', {
    'status': ('status', _Kind.text),
    'note': ('note', _Kind.text),
  }, fixed: {
    'user': ('user_id', _Kind.user),
    'event': ('event_id', _Kind.event),
    'rehearsal': ('event_id', _Kind.rehearsal),
  }, own: true);

  static const answers = PlainTable._('poll_answers', 'availability_responses', {
    'answers': ('answers_json', _Kind.json),
  }, fixed: {
    'user': ('user_id', _Kind.user),
    'poll': ('poll_id', _Kind.poll),
  }, own: true);

  static const posts = PlainTable._('posts', 'posts', {
    'title': ('title', _Kind.text),
    'body': ('body', _Kind.text),
    'pinned': ('pinned', _Kind.flag),
    'posted_at': ('posted_at', _Kind.date),
  }, fixed: {..._band, 'created_by': ('created_by', _Kind.user)});

  static const reads = PlainTable._('post_reads', 'post_reads', {
    'status': ('status', _Kind.text),
  }, fixed: {
    'user': ('user_id', _Kind.user),
    'post': ('post_id', _Kind.post),
  }, own: true);

  /// What others belong to first.
  static const calendar = [events, rehearsals, polls, replies, answers];

  /// Since server 0.1.5.
  static const board = [posts, reads];
  static const all = [...calendar, ...board];

  /// The column of what a reply belongs to.
  String get target => switch (collection) {
        'poll_answers' => 'poll_id',
        'post_reads' => 'post_id',
        _ => 'event_id',
      };

  static PlainTable? of(String collection) =>
      all.where((t) => t.collection == collection).firstOrNull;
}

typedef _Row = Map<String, Object?>;

/// The changeable fields of a row as the server has them.
Future<Fields> plainFieldsOf(
    AppDatabase db, PlainTable t, Map<String, Object?> row) async {
  final out = <String, Object?>{};
  for (final e in t.fields.entries) {
    final (column, kind) = e.value;
    out[e.key] = e.key == 'tasks'
        ? await _tasksOf(db, row['id']! as String)
        : await _toServer(db, kind, row[column]);
  }
  return out;
}

Future<Object?> _toServer(AppDatabase db, _Kind kind, Object? v) async =>
    switch (kind) {
      _Kind.text || _Kind.user => v ?? '',
      _Kind.date => v is int
          ? serverDate(DateTime.fromMillisecondsSinceEpoch(v * 1000))
          : '',
      _Kind.flag => v == 1,
      _Kind.json => v is String ? _decoded(v) : null,
      _Kind.group => await _remoteOf(db, 'workspaces', v),
      _Kind.event => await _remoteOf(db, 'events', v),
      _Kind.rehearsal => await _remoteOf(db, 'rehearsals', v),
      _Kind.poll => await _remoteOf(db, 'availability_polls', v),
      _Kind.post => await _remoteOf(db, 'posts', v),
    };

Object? _decoded(String v) {
  try {
    return jsonDecode(v);
  } catch (_) {
    return null;
  }
}

Future<String> _remoteOf(AppDatabase db, String table, Object? id) async {
  if (id is! String || id.isEmpty) return '';
  final r = await db.customSelect(
    'SELECT remote_id FROM $table WHERE id = ?',
    variables: [Variable(id)],
  ).getSingleOrNull();
  return r?.data['remote_id'] as String? ?? '';
}

Future<List<Map<String, Object?>>> _tasksOf(
    AppDatabase db, String rehearsal) async {
  final rows = await (db.select(db.workspaceTasks)
        ..where((t) => t.rehearsalId.equals(rehearsal) & t.deleted.equals(false))
        ..orderBy([
          (t) => OrderingTerm(expression: t.createdAt),
          // Made in the same second: in the order they were made.
          (_) => OrderingTerm(expression: const CustomExpression<int>('rowid')),
        ]))
      .get();
  return [
    for (final r in rows)
      {
        'id': r.id,
        'title': r.title,
        if (r.songId != null || r.originInstance != null)
          'song': r.songId == null
              ? r.originInstance
              : await () async {
                  final remote = await _remoteOf(db, 'songs', r.songId);
                  return remote.isEmpty ? r.originInstance ?? '' : remote;
                }(),
        'status': r.status,
      },
  ];
}

extension _CalendarSync on SyncEngine {
  TableInfo _info(PlainTable t) =>
      _db.allTables.firstWhere((x) => x.actualTableName == t.table);

  Future<_Row?> _plainRow(PlainTable t, String remote) async =>
      (await _db.customSelect(
        'SELECT * FROM ${t.table} WHERE server_id = ? AND remote_id = ?',
        variables: [Variable(serverId), Variable(remote)],
      ).getSingleOrNull())
          ?.data;

  Future<String?> _localOf(String table, String remote) async {
    if (remote.isEmpty) return null;
    final r = await _db.customSelect(
      'SELECT id FROM $table WHERE server_id = ? AND remote_id = ?',
      variables: [Variable(serverId), Variable(remote)],
    ).getSingleOrNull();
    return r?.data['id'] as String?;
  }

  Future<Object?> _toLocal(_Kind kind, Object? v) async => switch (kind) {
        _Kind.text => textOrNull(v),
        _Kind.user => text(v),
        _Kind.date => switch (parseServerDate(v)) {
            final d? => d.millisecondsSinceEpoch ~/ 1000,
            _ => null,
          },
        _Kind.flag => v == true ? 1 : 0,
        _Kind.json => v == null || v == '' ? null : jsonEncode(v),
        _Kind.group => await _localOf('workspaces', text(v)),
        _Kind.event => await _localOf('events', text(v)),
        _Kind.rehearsal => await _localOf('rehearsals', text(v)),
        _Kind.poll => await _localOf('availability_polls', text(v)),
        _Kind.post => await _localOf('posts', text(v)),
      };

  /// Not all columns may be empty.
  static const _needed = {
    'title': '–',
    'type': 'other',
    'starts_at': 0,
    'options_json': '[]',
    'answers_json': '{}',
    'status': 'maybe',
    'pinned': 0,
    'closed': 0,
  };

  Future<_Row> _columns(PlainTable t, Fields fields) async {
    final out = <String, Object?>{};
    for (final e in t.fields.entries) {
      final (column, kind) = e.value;
      if (column.isEmpty || !fields.containsKey(e.key)) continue;
      var v = await _toLocal(kind, fields[e.key]);
      if (v == null &&
          !(t == PlainTable.rehearsals && column == 'starts_at')) {
        v = _needed[column];
      }
      out[column] = v;
    }
    return out;
  }

  Future<void> _writeRow(PlainTable t, String id, _Row columns) async {
    final names = columns.keys.toList();
    await _db.customUpdate(
      'UPDATE ${t.table} SET ${names.map((n) => '$n = ?').join(', ')} '
      'WHERE id = ?',
      variables: [for (final n in names) Variable(columns[n]), Variable(id)],
      updates: {_info(t)},
    );
  }

  static int _now() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  /// Whether the server has a calendar; earlier versions have none. What was
  /// made for a group then waits here.
  Future<bool> _hasCalendar() async {
    if (_calendar case final known?) return known;
    try {
      await _api.list('events', perPage: 1);
      return _calendar = true;
    } on ServerException catch (e) {
      if (e.problem != SyncProblem.notFound &&
          e.problem != SyncProblem.forbidden) {
        rethrow;
      }
      return _calendar = false;
    }
  }

  Future<void> _receiveCalendar(String org) async {
    final only = _only;
    // A server that names them has them.
    if (only == null && !await _hasCalendar()) return;
    for (final t in [
      ...PlainTable.calendar,
      if (only != null || await _hasGroupWork()) ...PlainTable.board,
    ]) {
      await _pull(org, t.collection, 'band.organization = {:org}',
          (r) => _applyPlain(t, r));
    }
  }

  /// Whether the server knows board, recordings and marks for a group (0.1.5).
  /// The screens read it from the server's row.
  Future<bool> _hasGroupWork() async {
    if (_groupWork case final known?) return known;
    final server = await (_db.select(_db.servers)
          ..where((t) => t.id.equals(serverId)))
        .getSingleOrNull();
    // Servers only get newer.
    if (server?.features == groupWorkFeature) return _groupWork = true;
    var has = true;
    try {
      await _api.list('posts', perPage: 1);
    } on ServerException catch (e) {
      if (e.problem != SyncProblem.notFound &&
          e.problem != SyncProblem.forbidden) {
        rethrow;
      }
      has = false;
    }
    final features = has ? groupWorkFeature : '';
    await (_db.update(_db.servers)
          ..where((t) =>
              t.id.equals(serverId) &
              (t.features.isNull() | t.features.equals(features).not())))
        .write(ServersCompanion(features: Value(features)));
    return _groupWork = has;
  }

  Future<void> _applyPlain(PlainTable t, Record r) async {
    final remote = text(r['id']);
    var row = await _plainRow(t, remote);
    final fields = <String, Object?>{
      for (final f in t.fields.keys)
        if (r.containsKey(f))
          f: t.fields[f]!.$2 == _Kind.date
              ? serverDate(parseServerDate(r[f]))
              : r[f],
    };
    if (isDeleted(r)) {
      if (row == null) return;
      final base = decodeJsonMap(row['base_json'] as String?);
      if (!t.own &&
          row['deleted'] == 0 &&
          changedFields(await plainFieldsOf(_db, t, row), base).isNotEmpty) {
        await _keepPlain(t, row);
      } else {
        await _dropPlain(t, row['id']! as String);
      }
      return;
    }
    final fixed = <String, Object?>{};
    for (final e in t.fixed.entries) {
      if (text(r[e.key]).isEmpty) continue;
      final (column, kind) = e.value;
      final v = await _toLocal(kind, r[e.key]);
      if (v == null) return; // of a group the person is not in
      fixed[column] = v;
    }
    if (row == null && t.own) {
      // The same person replied on two devices before they were in step.
      final target = t.target;
      row = (await _db.customSelect(
        'SELECT * FROM ${t.table} WHERE server_id = ? AND user_id = ? '
        'AND $target = ? LIMIT 1',
        variables: [
          Variable(serverId),
          Variable(fixed['user_id']),
          Variable(fixed[target]),
        ],
      ).getSingleOrNull())
          ?.data;
      if (row != null) {
        await _writeRow(t, row['id']! as String, {'remote_id': remote});
      }
    }
    if (row == null) {
      final id = await _freeId(t.table, remote);
      final columns = <String, Object?>{
        'id': id,
        ...fixed,
        ...await _columns(t, fields),
        'server_id': serverId,
        'remote_id': remote,
        'revision': revisionOf(r),
        'base_json': jsonEncode(fields),
        'created_at': _now(),
        'updated_at': _now(),
      };
      await _db.customInsert(
        'INSERT INTO ${t.table} (${columns.keys.join(', ')}) '
        'VALUES (${List.filled(columns.length, '?').join(', ')})',
        variables: [for (final v in columns.values) Variable(v)],
        updates: {_info(t)},
      );
      await _writeTasks(t, id, fields);
      return;
    }
    final id = row['id']! as String;
    final revision = row['revision']! as int;
    if (revisionOf(r) < revision) return;
    final base = revision == notOnServer
        ? null
        : decodeJsonMap(row['base_json'] as String?);
    final gone = row['deleted'] == 1;
    if (gone) {
      if (base == null || changedFields(fields, base).isEmpty || t.own) {
        await _touch(_info(t), id, revisionOf(r));
        return;
      }
      await _notice(SyncNotice.deletionUndone, {'name': '${row['title'] ?? ''}'});
    }
    // What an earlier server does not know stays here and is not taken for
    // something others removed; it is sent once the server knows it.
    Fields known(Fields f) =>
        {for (final e in f.entries) if (fields.containsKey(e.key)) e.key: e.value};
    final mine = known(gone ? {...?base} : await plainFieldsOf(_db, t, row));
    final merge = mergeRecord(
      local: mine,
      base: t.own && row['dirty'] == 0 ? mine : base,
      remote: fields,
    );
    final open = t.own
        ? const <String, Object?>{}
        : openConflicts(merge, _conflict(row['conflict_json'] as String?));
    if (open.isNotEmpty) _report.conflicts++;
    await _writeRow(t, id, {
      ...await _columns(t, merge.local),
      'revision': revisionOf(r),
      'base_json': jsonEncode(merge.base),
      'conflict_json': open.isEmpty ? null : jsonEncode(open),
      'dirty': merge.changes.isEmpty ? 0 : 1,
      'deleted': 0,
      'updated_at': _now(),
    });
    if (gone || !sameValue(merge.local['tasks'], mine['tasks'])) {
      await _writeTasks(t, id, merge.local);
    }
  }

  Future<void> _writeTasks(PlainTable t, String id, Fields fields) async {
    if (t != PlainTable.rehearsals || !fields.containsKey('tasks')) return;
    await writeRehearsalTasks(_db, serverId, id, fields['tasks']);
  }

  // ---- Sending ----

  Future<void> _sendCalendar(
    Future<void> Function<T>(
      List<T> rows,
      TableInfo table,
      String Function(T) id,
      Future<void> Function(T) send,
    ) each,
  ) async {
    if (!await _hasCalendar()) return;
    for (final t in [
      ...PlainTable.calendar,
      if (await _hasGroupWork()) ...PlainTable.board,
    ]) {
      final rows = await _db.customSelect(
        'SELECT * FROM ${t.table} WHERE server_id = ? AND dirty = 1 '
        'AND conflict_json IS NULL',
        variables: [Variable(serverId)],
      ).get();
      await each<_Row>([for (final r in rows) r.data], _info(t),
          (r) => r['id']! as String, (r) => _sendPlain(t, r));
    }
  }

  Future<void> _sendPlain(PlainTable t, _Row row) async {
    final id = row['id']! as String;
    final mine = await plainFieldsOf(_db, t, row);
    final revision = row['revision']! as int;
    if (revision == notOnServer) {
      if (row['deleted'] == 1) return _dropPlain(t, id);
      final remote = row['remote_id'] as String? ?? newId();
      if (row['remote_id'] == null) {
        await _writeRow(t, id, {'remote_id': remote});
      }
      final body = <String, Object?>{'id': remote};
      for (final e in t.fixed.entries) {
        final (column, kind) = e.value;
        final v = await _toServer(_db, kind, row[column]);
        if (v != '') body[e.key] = v;
      }
      if (t.own) {
        final target =
            body['event'] ?? body['rehearsal'] ?? body['poll'] ?? body['post'];
        // What it belongs to is not there yet.
        if (target == null) return;
        final parent = t == PlainTable.answers
            ? 'availability_polls'
            : t == PlainTable.reads
            ? 'posts'
            : body['event'] != null
                ? 'events'
                : 'rehearsals';
        final group = await _db.customSelect(
          'SELECT workspace_id FROM $parent WHERE server_id = ? AND remote_id = ?',
          variables: [Variable(serverId), Variable(target)],
        ).getSingleOrNull();
        body['band'] =
            await _remoteOf(_db, 'workspaces', group?.data['workspace_id']);
      }
      if ((body['band'] ?? '') == '') return;
      try {
        final r = await _create(t.collection, {
          ...body,
          for (final e in mine.entries) e.key: e.value ?? '',
        });
        _report.sent++;
        await _writeRow(t, id, {
          'revision': revisionOf(r),
          'base_json': jsonEncode({
            for (final f in t.fields.keys)
              if (r.containsKey(f))
                f: t.fields[f]!.$2 == _Kind.date
                    ? serverDate(parseServerDate(r[f]))
                    : r[f],
          }),
          'dirty': 0,
        });
      } on ServerException catch (e) {
        if (t.own) {
          // Too late: closed, deleted, or not a member any more.
          if (!_pointless(e)) rethrow;
          return _dropPlain(t, id);
        }
        if (!SyncEngine._refused(e) && e.problem != SyncProblem.invalid) {
          rethrow;
        }
        await _keepPlain(t, row);
      }
      return;
    }
    final remote = row['remote_id']! as String;
    final base = decodeJsonMap(row['base_json'] as String?);
    if (row['deleted'] == 1) {
      try {
        if (!t.own) {
          final now = await _api.view(t.collection, remote);
          final theirs = <String, Object?>{
            for (final f in base.keys) f: now[f],
          };
          if (changedFields(_dates(t, theirs), base).isNotEmpty) return;
        }
        await _write(() => _api.update(t.collection, remote, {'deleted': true}));
        _report.sent++;
        await _dropPlain(t, id);
      } on ServerException catch (e) {
        if (!SyncEngine._refused(e)) rethrow;
        if (!t.own) {
          await _notice(
              SyncNotice.deletionRefused, {'name': '${row['title'] ?? ''}'});
        }
        await _resetPlain(t, id, base);
      }
      return;
    }
    final changes = changedFields(mine, base);
    if (changes.isEmpty) {
      return _settled(_info(t), id, () async {
        final now = await _plainRow(t, remote);
        return now != null &&
            now['deleted'] == 0 &&
            changedFields(await plainFieldsOf(_db, t, now), base).isEmpty;
      });
    }
    try {
      final r = await _write(() => _api.update(t.collection, remote, {
            for (final e in changes.entries) e.key: e.value ?? '',
            if (!t.own) 'revision': revision,
          }));
      _report.sent++;
      await _db.transaction(() async {
        await _acknowledge(_info(t), id, {...base, ...changes});
        await _applyPlain(t, r);
      });
    } on ServerException catch (e) {
      if (e.problem == SyncProblem.conflict) {
        _sendAgain = true;
        final now = await _api.view(t.collection, remote);
        await _db.transaction(() => _applyPlain(t, now));
        return;
      }
      if (!SyncEngine._refused(e) && !(t.own && _pointless(e))) rethrow;
      if (!t.own) await _copyPlain(t, row);
      await _resetPlain(t, id, base);
    }
  }

  /// A reply the server will never take, however often it is sent.
  static bool _pointless(ServerException e) =>
      SyncEngine._refused(e) || e.has('closed') || e.has('deleted');

  Fields _dates(PlainTable t, Fields fields) => {
        for (final e in fields.entries)
          e.key: t.fields[e.key]?.$2 == _Kind.date
              ? serverDate(parseServerDate(e.value))
              : e.value,
      };

  Future<void> _resetPlain(PlainTable t, String id, Fields base) async {
    await _writeRow(t, id, {
      ...await _columns(t, base),
      'deleted': 0,
      'dirty': 0,
    });
    await _writeTasks(t, id, base);
  }

  /// Turns a row into one of this device only: nothing gets lost when the
  /// group does not have it any more or the person may not change it.
  Future<void> _keepPlain(PlainTable t, _Row row) async {
    if (t == PlainTable.posts) {
      // A post without its group has no place; its text goes into the message.
      await _notice(SyncNotice.postNotSent,
          {'name': '${row['title'] ?? ''}', 'text': '${row['body'] ?? ''}'});
      return _dropPlain(t, row['id']! as String);
    }
    await _writeRow(t, row['id']! as String, {
      'workspace_id': 'local',
      'server_id': null,
      'remote_id': null,
      'revision': notOnServer,
      'base_json': null,
      'conflict_json': null,
      'sync_error': null,
      'deleted': 0,
      if (t == PlainTable.rehearsals) 'event_id': null,
    });
    await _notice(SyncNotice.dateKeptAsCopy, {'name': '${row['title'] ?? ''}'});
  }

  Future<void> _copyPlain(PlainTable t, _Row row) async {
    if (t == PlainTable.posts) {
      return _notice(SyncNotice.postNotSent,
          {'name': '${row['title'] ?? ''}', 'text': '${row['body'] ?? ''}'});
    }
    final id = newId();
    final columns = {
      ...row,
      'id': id,
      'workspace_id': 'local',
      'server_id': null,
      'remote_id': null,
      'revision': notOnServer,
      'base_json': null,
      'conflict_json': null,
      'sync_error': null,
      if (t == PlainTable.rehearsals) 'event_id': null,
    };
    await _db.customInsert(
      'INSERT INTO ${t.table} (${columns.keys.join(', ')}) '
      'VALUES (${List.filled(columns.length, '?').join(', ')})',
      variables: [for (final v in columns.values) Variable(v)],
      updates: {_info(t)},
    );
    await _notice(SyncNotice.dateKeptAsCopy, {'name': '${row['title'] ?? ''}'});
  }

  Future<void> _dropPlain(PlainTable t, String id) async {
    if (t == PlainTable.rehearsals) {
      await (_db.delete(_db.workspaceTasks)
            ..where((x) => x.rehearsalId.equals(id)))
          .go();
    }
    // Replies go with what they reply to.
    if (!t.own) {
      final (child, column) = t == PlainTable.polls
          ? (_db.availabilityResponses as TableInfo, 'poll_id')
          : t == PlainTable.posts
          ? (_db.postReads as TableInfo, 'post_id')
          : (_db.eventRsvps as TableInfo, 'event_id');
      await _db.customUpdate(
        'DELETE FROM ${child.actualTableName} WHERE $column = ?',
        variables: [Variable(id)],
        updates: {child},
        updateKind: UpdateKind.delete,
      );
    }
    await _db.customUpdate(
      'DELETE FROM ${t.table} WHERE id = ?',
      variables: [Variable(id)],
      updates: {_info(t)},
      updateKind: UpdateKind.delete,
    );
  }

  /// What belongs to groups the person is not in any more.
  Future<void> _removeCalendar(bool Function(String? group) mayRead) async {
    for (final t in PlainTable.all.where((t) => !t.own)) {
      final rows = await _db.customSelect(
        'SELECT * FROM ${t.table} WHERE server_id = ?',
        variables: [Variable(serverId)],
      ).get();
      for (final r in rows) {
        final row = r.data;
        if (mayRead(row['workspace_id'] as String?)) continue;
        if (row['deleted'] == 0 &&
            changedFields(await plainFieldsOf(_db, t, row),
                    decodeJsonMap(row['base_json'] as String?))
                .isNotEmpty) {
          await _keepPlain(t, row);
        } else {
          await _dropPlain(t, row['id']! as String);
        }
        _report.removed++;
      }
    }
  }
}

/// Writes the songs and to-dos of a rehearsal as received.
Future<void> writeRehearsalTasks(
    AppDatabase db, String serverId, String rehearsal, Object? json) async {
  await (db.delete(db.workspaceTasks)
        ..where((t) => t.rehearsalId.equals(rehearsal)))
      .go();
  if (json is! List) return;
  final start = DateTime(2020);
  for (final (i, e) in json.whereType<Map<Object?, Object?>>().indexed) {
    final remote = textOrNull(e['song']);
    final song = remote == null
        ? null
        : await (db.select(db.songs)
              ..where((t) =>
                  t.serverId.equals(serverId) & t.remoteId.equals(remote)))
            .getSingleOrNull();
    // An id only counts when it is not one of another rehearsal here.
    final given = textOrNull(e['id']);
    final taken = given != null &&
        await (db.select(db.workspaceTasks)..where((t) => t.id.equals(given)))
                .getSingleOrNull() !=
            null;
    await db.into(db.workspaceTasks).insert(
          WorkspaceTasksCompanion.insert(
            id: given == null || taken ? newId() : given,
            workspaceId: '',
            rehearsalId: Value(rehearsal),
            songId: Value(song?.id),
            title: text(e['title']),
            status: Value(textOrNull(e['status']) ?? 'open'),
            // The song on the server, kept when this device may not see it.
            originInstance: Value(remote),
            createdAt: Value(start.add(Duration(seconds: i))),
          ),
        );
  }
}

/// Applies the person's decision in a conflict of a date, rehearsal or poll.
Future<void> resolvePlain(
    AppDatabase db, PlainTable t, String id, Set<String> theirs) =>
    db.transaction(() async {
      final info =
          db.allTables.firstWhere((x) => x.actualTableName == t.table);
      final row = (await db.customSelect(
        'SELECT * FROM ${t.table} WHERE id = ?',
        variables: [Variable(id)],
      ).getSingle())
          .data;
      final conflict = decodeJsonMap(row['conflict_json'] as String?);
      final set = <String, Object?>{'conflict_json': null, 'dirty': 1};
      for (final f in theirs) {
        if (!conflict.containsKey(f)) continue;
        final (column, kind) = t.fields[f]!;
        final v = conflict[f];
        if (f == 'tasks') {
          await writeRehearsalTasks(db, row['server_id']! as String, id, v);
        } else {
          set[column] = switch (kind) {
            _Kind.date => switch (parseServerDate(v)) {
                final d? => d.millisecondsSinceEpoch ~/ 1000,
                _ => t == PlainTable.rehearsals ? null : row[column],
              },
            _Kind.flag => v == true ? 1 : 0,
            _Kind.json => v == null ? null : jsonEncode(v),
            _Kind.event => (await db.customSelect(
                'SELECT id FROM events WHERE server_id = ? AND remote_id = ?',
                variables: [Variable(row['server_id']), Variable(text(v))],
              ).getSingleOrNull())
                  ?.data['id'],
            _ => f == 'title' ? (textOrNull(v) ?? row[column]) : textOrNull(v),
          };
        }
      }
      await db.customUpdate(
        'UPDATE ${t.table} SET ${set.keys.map((k) => '$k = ?').join(', ')} '
        'WHERE id = ?',
        variables: [for (final v in set.values) Variable(v), Variable(id)],
        updates: {info},
      );
    });

/// Names of dates, rehearsals, polls and replies that wait to be sent.
Future<List<String>> _pendingCalendar(AppDatabase db, String serverId) async {
  final names = <String>[];
  for (final t in PlainTable.all) {
    for (final r in await db.customSelect(
      'SELECT * FROM ${t.table} WHERE server_id = ? AND dirty = 1',
      variables: [Variable(serverId)],
    ).get()) {
      final row = r.data;
      if (row['deleted'] == 1 ||
          row['revision'] == notOnServer ||
          changedFields(await plainFieldsOf(db, t, row),
                  decodeJsonMap(row['base_json'] as String?))
              .isNotEmpty) {
        names.add('${row['title'] ?? row['status'] ?? '✓'}');
      }
    }
  }
  return names;
}
