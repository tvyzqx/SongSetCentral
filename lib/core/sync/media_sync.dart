part of 'sync_engine.dart';

/// Recordings and links a group shares (`song_media`). On the device they are
/// attachments with a group; the files of a song itself have none.
extension _MediaSync on SyncEngine {
  Future<void> _applyMedia(Record r) async {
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
    final group = await _group(text(r['band']));
    if (song == null || group == null) return;
    if (row != null && row.dirty && row.revision != notOnServer) {
      await _touch(_db.songAttachments, row.id, revisionOf(r));
      return;
    }
    final name = text(r['name']);
    final link = r['kind'] == 'link';
    await _db.into(_db.songAttachments).insertOnConflictUpdate(
          SongAttachmentsCompanion.insert(
            id: row?.id ?? await _freeId('song_attachments', remote),
            songId: song.id,
            workspaceId: Value(group.id),
            kind: link ? 'link' : 'audio',
            title: Value(name),
            remoteUrl: Value(link ? textOrNull(r['url']) : null),
            sha256: Value(textOrNull(r['sha256'])),
            sizeBytes: Value(number(r['size_bytes'])),
            userId: Value(textOrNull(r['created_by'])),
            serverId: Value(serverId),
            remoteId: Value(remote),
            revision: Value(revisionOf(r)),
            baseJson: Value(jsonEncode({'name': name, 'file': text(r['file'])})),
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

  Future<void> _sendMedia(SongAttachment a) async {
    if (!await _hasGroupWork()) return;
    final song = await (_db.select(_db.songs)
          ..where((t) => t.id.equals(a.songId)))
        .getSingleOrNull();
    if (song == null || song.remoteId == null || song.revision == notOnServer) {
      return;
    }
    Future<void> change(SongAttachmentsCompanion c) =>
        (_db.update(_db.songAttachments)..where((t) => t.id.equals(a.id)))
            .write(c);
    if (a.revision == notOnServer) {
      if (a.deleted) return _dropAttachment(a);
      final group = await _remoteOf(_db, 'workspaces', a.workspaceId);
      final org = await _remoteOf(_db, 'organizations', song.organizationId);
      final link = a.kind == 'link';
      final bytes =
          link || a.fileKey == null ? null : await _files.read(a.fileKey!);
      if (group.isEmpty || org.isEmpty || (!link && bytes == null)) return;
      final id = a.remoteId ?? newId();
      if (a.remoteId == null) {
        await change(SongAttachmentsCompanion(remoteId: Value(id)));
      }
      final name = a.title ?? '–';
      try {
        final r = await _write(() => _createMedia(a, {
              'id': id,
              'organization': org,
              'band': group,
              'song': song.remoteId,
              'kind': link ? 'link' : 'audio',
              'name': name,
              if (link) 'url': a.remoteUrl,
              if (bytes != null) 'sha256': a.sha256 ?? sha256Hex(bytes),
            }, bytes));
        _report.sent++;
        await change(SongAttachmentsCompanion(
          revision: Value(revisionOf(r)),
          userId: Value(textOrNull(r['created_by'])),
          baseJson: Value(jsonEncode({'name': name, 'file': text(r['file'])})),
          dirty: const Value(false),
        ));
      } on ServerException catch (e) {
        // Too large, not allowed, no space: it stays the person's own, and
        // the page says why (`syncError`).
        if (!SyncEngine._refused(e) && e.problem != SyncProblem.invalid) {
          rethrow;
        }
        await change(const SongAttachmentsCompanion(
          workspaceId: Value(null),
          remoteId: Value(null),
          dirty: Value(false),
        ));
        rethrow;
      } finally {
        onTransfer?.call(a.id, null);
      }
      return;
    }
    try {
      final r = await _write(() => _api.update('song_media', a.remoteId!, {
            if (a.deleted) 'deleted': true else 'name': a.title ?? '–',
          }));
      _report.sent++;
      if (a.deleted) return _dropAttachment(a);
      await change(SongAttachmentsCompanion(
        revision: Value(revisionOf(r)),
        dirty: const Value(false),
      ));
    } on ServerException catch (e) {
      if (!SyncEngine._refused(e)) rethrow;
      if (a.deleted) {
        await _notice(SyncNotice.deletionRefused, {'name': a.title ?? ''});
      }
      await change(SongAttachmentsCompanion(
        title: Value(text(decodeJsonMap(a.baseJson)['name'])),
        deleted: const Value(false),
        dirty: const Value(false),
      ));
    }
  }

  Future<Record> _createMedia(
      SongAttachment a, Record body, Uint8List? bytes) async {
    try {
      return await _api.create('song_media', body,
          file: bytes == null
              ? null
              : UploadFile(
                  name: SyncEngine._fileName('aufnahme', a.fileKey!),
                  bytes: bytes),
          onProgress: (part) => onTransfer?.call(a.id, part));
    } on ServerException catch (e) {
      if (e.problem == SyncProblem.invalid && e.codes.containsKey('id')) {
        return _api.view('song_media', body['id']! as String);
      }
      rethrow;
    }
  }

  /// Recordings and marks of groups that do not see the song any more, or the
  /// person is not in.
  Future<void> _removeGroupContent(
      bool Function(String? group, String song) mayRead) async {
    final songs = {
      for (final s in await (_db.select(_db.songs)
            ..where((t) => t.serverId.equals(serverId)))
          .get())
        s.id: s.remoteId,
    };
    for (final a in await (_db.select(_db.songAttachments)
          ..where(
              (t) => t.serverId.equals(serverId) & t.workspaceId.isNotNull()))
        .get()) {
      final song = songs[a.songId];
      if (song != null && mayRead(a.workspaceId, song)) continue;
      _report.removed++;
      if (a.revision == notOnServer && !a.deleted) {
        // Not sent yet: it is still only the person's.
        await (_db.update(_db.songAttachments)..where((t) => t.id.equals(a.id)))
            .write(const SongAttachmentsCompanion(
          workspaceId: Value(null),
          remoteId: Value(null),
          dirty: Value(false),
        ));
      } else {
        await _dropAttachment(a);
      }
    }
    final marks = await (_db.select(_db.inkLayers)
          ..where((t) => t.workspaceId.isNotNull()))
        .get();
    final here = {
      for (final g in await (_db.select(_db.workspaces)
            ..where((t) => t.serverId.equals(serverId)))
          .get())
        g.id,
    };
    for (final l in marks) {
      final song = songs[l.songId];
      final mine = l.serverId == serverId || here.contains(l.workspaceId);
      if (!mine || (song != null && mayRead(l.workspaceId, song))) continue;
      await (_db.delete(_db.inkLayers)..where((t) => t.id.equals(l.id))).go();
    }
  }
}
