part of 'sync_engine.dart';

/// Pen marks of one layer by a key made of what they are: a stroke is never
/// changed, only made or erased, so the same stroke has the same key on every
/// device.
Map<String, Object?> inkByKey(String layer, String? strokesJson) {
  final out = <String, Object?>{};
  final list = strokesJson == null ? null : _decoded(strokesJson);
  if (list is! List) return out;
  for (final s in list) {
    final key =
        sha1.convert(utf8.encode('$layer\n${jsonEncode(_canonical(s))}'));
    out['$key'.substring(0, 20)] = s;
  }
  return out;
}

/// The server may send 1.0 as 1 and the fields in another order; the key must
/// not depend on that.
Object? _canonical(Object? v) => switch (v) {
      double() when v == v.roundToDouble() && v.abs() < 1e15 => v.toInt(),
      List() => [for (final x in v) _canonical(x)],
      Map() => {
          for (final k in [for (final k in v.keys) '$k']..sort())
            k: _canonical(v[k]),
        },
      _ => v,
    };

/// Joins the marks of this device with those of the server. [base] = the keys
/// both had last time. What one side erased is gone, what one side drew is
/// there; nothing else can happen.
Map<String, Object?> mergeInk({
  required Map<String, Object?> local,
  required Set<String> base,
  required Map<String, Object?> remote,
}) =>
    {
      for (final e in local.entries)
        if (remote.containsKey(e.key) || !base.contains(e.key)) e.key: e.value,
      for (final e in remote.entries)
        if (!local.containsKey(e.key) && !base.contains(e.key)) e.key: e.value,
    };

/// The layer of a page for stamps, text and other widths. Versions before
/// 0.1.17 do not know it and leave it alone; in the layer 'pdf' they would
/// take away what they cannot read as soon as someone draws there.
const _newerPages = 'pdf+';

/// The layer that holds how the pages of a file are shown ([pageLayer]):
/// margins, order, bookmarks, jumps. Versions that do not know it leave it
/// alone.
const _pageLook = 'page';

extension _InkSync on SyncEngine {
  Set<String> _keys(String? json) => {
        for (final k in (json == null ? null : _decoded(json)) as List? ??
            const <Object?>[])
          '$k',
      };

  /// What a layer is called on the server, and the record it goes to; null
  /// when it cannot leave this device: on a version only this device has.
  Future<({String layer, String attachment})?> _inkPlace(InkLayer l) async {
    final all = l.id.split('/');
    final parts = l.workspaceId == null ? all : all.sublist(2);
    if (parts.first == 'pdf') {
      final a = await _remoteOf(_db, 'song_attachments', parts[1]);
      return a.isEmpty ? null : (layer: 'pdf', attachment: a);
    }
    if (parts.first == _pageLook) {
      final a = await _remoteOf(_db, 'song_attachments', parts[1]);
      return a.isEmpty ? null : (layer: _pageLook, attachment: a);
    }
    if (parts.length < 4) return null;
    final version = parts[2];
    var remote = '';
    if (version.isNotEmpty) {
      remote = await _remoteOf(_db, 'song_versions', version);
      if (remote.isEmpty) return null;
    }
    return (
      layer: 'score/$remote/${parts.skip(3).join('/')}',
      attachment: '',
    );
  }

  /// The local id of a layer of the server; null when what it is drawn on is
  /// not here.
  Future<String?> _inkId(String layer, String song, String attachment) async {
    if (layer == 'pdf' || layer == _pageLook) {
      final a = await _localOf('song_attachments', attachment);
      return a == null ? null : '$layer/$a';
    }
    final parts = layer.split('/');
    if (parts.length < 3) return null;
    var version = '';
    if (parts[1].isNotEmpty) {
      final v = await _localOf('song_versions', parts[1]);
      if (v == null) return null;
      version = v;
    }
    return 'score/$song/$version/${parts.skip(2).join('/')}';
  }

  Future<void> _receiveInk(String org) async {
    // First, so that the later of two is kept.
    await sendOldPageLooks(_db);
    await _pull(org, 'annotations', 'song.organization = {:org}', _applyInk);
  }

  /// Own marks (`annotations`) or those of the leaders (`group_marks`): the
  /// latter say for which group.
  Future<void> _applyInk(Record r) async {
    final song = await _localOf('songs', text(r['song']));
    if (song == null) return;
    final band = text(r['band']);
    final group = band.isEmpty ? null : await _localOf('workspaces', band);
    if (band.isNotEmpty && group == null) return;
    final attachment = text(r['attachment']);
    final data = r['data'];
    final byLayer = <String, Map<String, Object?>>{};
    if (data is Map && !isDeleted(r)) {
      data.forEach((key, v) {
        if (v is Map && v['l'] is String && v['s'] != null) {
          final layer = v['l'] == _newerPages ? 'pdf' : v['l'] as String;
          byLayer.putIfAbsent(layer, () => {})['$key'] = v['s'];
        }
      });
    }
    final remote = text(r['id']);
    final here = await (_db.select(_db.inkLayers)
          ..where((t) =>
              t.serverId.equals(serverId) & t.remoteId.equals(remote)))
        .get();
    final done = <String>{};
    Future<void> put(String id, Map<String, Object?> theirs) async {
      done.add(id);
      final row = await (_db.select(_db.inkLayers)
            ..where((t) => t.id.equals(id)))
          .getSingleOrNull();
      final layer = row == null ? null : await _inkPlace(row);
      final local = row == null
          ? const <String, Object?>{}
          : inkByKey(layer?.layer ?? '', row.strokesJson);
      final next = mergeInk(
          local: local, base: _keys(row?.baseJson), remote: theirs);
      final same = next.length == theirs.length &&
          next.keys.every(theirs.containsKey);
      if (id.startsWith('$_pageLook/')) {
        final look = newestPageLook(jsonEncode([...next.values]));
        await showPageLook(
            _db, id.substring(_pageLook.length + 1), look?.look ?? const PageLook(),
            at: look == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(look.at));
      }
      if (next.isEmpty && same) {
        await (_db.delete(_db.inkLayers)..where((t) => t.id.equals(id))).go();
        return;
      }
      await _db.into(_db.inkLayers).insertOnConflictUpdate(
            InkLayersCompanion.insert(
              id: id,
              songId: song,
              strokesJson: jsonEncode([...next.values]),
              updatedAt: DateTime.now(),
              workspaceId: Value(group),
              serverId: Value(serverId),
              remoteId: Value(remote),
              revision: Value(revisionOf(r)),
              dirty: Value(!same),
              baseJson: Value(jsonEncode([...theirs.keys])),
            ),
          );
    }

    for (final e in byLayer.entries) {
      final id = await _inkId(e.key, song, attachment);
      if (id != null) {
        await put(group == null ? id : 'group/$group/$id', e.value);
      }
    }
    for (final l in here) {
      if (!done.contains(l.id)) await put(l.id, const {});
    }
  }

  Future<void> _sendInk() async {
    final rows = await (_db.select(_db.inkLayers).join([
      innerJoin(_db.songs, _db.songs.id.equalsExp(_db.inkLayers.songId)),
    ])
          ..where(_db.songs.serverId.equals(serverId) &
              _db.songs.revision.isBiggerThanValue(notOnServer) &
              _db.songs.deleted.equals(false) &
              _open(_db.songs.inLibrary) &
              (_db.inkLayers.dirty.equals(true) |
                  _db.inkLayers.baseJson.isNull())))
        .get();
    // One record for the notes of a song and one for each PDF.
    final records = <(String, String, String), List<(InkLayer, String)>>{};
    final marks = await _hasGroupWork();
    for (final r in rows) {
      final l = r.readTable(_db.inkLayers);
      final place = await _inkPlace(l);
      if (place == null) continue;
      var group = '';
      if (l.workspaceId case final id?) {
        group = await _remoteOf(_db, 'workspaces', id);
        if (group.isEmpty || !marks) continue;
      }
      records.putIfAbsent(
          (r.readTable(_db.songs).remoteId!, place.attachment, group),
          () => []).add((l, place.layer));
    }
    final me = (await (_db.select(_db.servers)
              ..where((t) => t.id.equals(serverId)))
            .getSingle())
        .userId;
    for (final e in records.entries) {
      final changes = <String, Object?>{};
      final now = <String, List<String>>{};
      for (final (l, layer) in e.value) {
        final local = inkByKey(layer, l.strokesJson);
        final base = _keys(l.baseJson);
        for (final s in local.entries) {
          if (!base.contains(s.key)) {
            changes[s.key] = {
              'l': layer == 'pdf' && InkStroke.isNewer(s.value)
                  ? _newerPages
                  : layer,
              's': s.value,
            };
          }
        }
        for (final k in base) {
          if (!local.containsKey(k)) {
            changes[k] = {
              'deleted': true,
              't': DateTime.now().millisecondsSinceEpoch,
            };
          }
        }
        now[l.id] = [...local.keys];
      }
      final (song, attachment, group) = e.key;
      final collection = group.isEmpty ? 'annotations' : 'group_marks';
      try {
        final known = await _api.list(
          collection,
          filter: 'song = {:song} && attachment = {:attachment}'
              '${group.isEmpty ? '' : ' && band = {:band}'}',
          params: {
            'song': song,
            'attachment': attachment,
            if (group.isNotEmpty) 'band': group,
          },
          perPage: 1,
        );
        final Record r;
        if (known.isEmpty) {
          if (changes.isEmpty) continue;
          r = await _create(collection, {
            'id': newId(),
            if (group.isEmpty) 'user': me else 'band': group,
            'song': song,
            'attachment': attachment,
            'data': changes,
          });
        } else {
          r = changes.isEmpty
              ? known.first
              : await _write(() => _api.update(collection,
                  text(known.first['id']), {'data': changes, 'deleted': false}));
        }
        _report.sent++;
        for (final (l, _) in e.value) {
          await _db.transaction(() async {
            // Drawn on while it was on its way: goes with the next run.
            final after = await (_db.select(_db.inkLayers)
                  ..where((t) => t.id.equals(l.id)))
                .getSingleOrNull();
            if (after == null) return;
            await (_db.update(_db.inkLayers)..where((t) => t.id.equals(l.id)))
                .write(InkLayersCompanion(
              serverId: Value(serverId),
              remoteId: Value(text(r['id'])),
              baseJson: Value(jsonEncode(now[l.id])),
              dirty: Value(after.strokesJson != l.strokesJson),
            ));
          });
        }
      } on ServerException catch (x) {
        if (const {
          SyncProblem.offline,
          SyncProblem.signedOut,
          SyncProblem.appOutdated,
        }.contains(x.problem)) {
          rethrow;
        }
        // Not allowed for this song, or too much: the marks stay here. Those
        // for a group are the group's: back to what it has.
        if (group.isNotEmpty && SyncEngine._refused(x)) {
          for (final (l, _) in e.value) {
            await (_db.delete(_db.inkLayers)..where((t) => t.id.equals(l.id)))
                .go();
          }
          for (final r in await _api.list(
            collection,
            filter: 'song = {:song} && band = {:band}',
            params: {'song': song, 'band': group},
          )) {
            await _db.transaction(() => _applyInk(r));
          }
        }
      }
    }
  }
}
