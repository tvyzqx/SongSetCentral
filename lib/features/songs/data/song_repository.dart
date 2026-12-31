import 'dart:convert';

import 'package:drift/drift.dart';

import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_export_musicxml.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';
import 'package:songsetcentral/core/sync/record_mapping.dart' show notOnServer;
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/data/score_import.dart';
import 'package:songsetcentral/features/songs/data/title_key.dart';
import 'package:songsetcentral/features/songs/data/library_backup.dart';
import 'package:songsetcentral/features/songs/data/song_io.dart';
import 'package:songsetcentral/features/songs/data/song_score_parts.dart';

/// Offline-first data access for songs and their related rows (sections,
/// versions, attachments, tags). All writes stamp the [SyncColumns] bookkeeping
/// so the sync engine (Phase 8) can reconcile later.
/// The largest recording a server takes; the same as in its migration
/// `group_work`.
const int maxMediaBytes = 25 * 1024 * 1024;

class SongRepository {
  SongRepository(this._db, {FileStore? files})
      : _files = files ?? MemoryFileStore();

  final AppDatabase _db;
  final FileStore _files;

  // ---- Songs ----

  /// The songs for lists. The notes are left out — a score is as big as a
  /// hundred texts, and with a large library every change would read them all
  /// again: [Song.scoreDoc] only says whether there are any ([hasNotes]).
  /// [watchSong] and [getSong] have them.
  Stream<List<Song>> watchSongs({bool includeArchived = false}) {
    final t = _db.songs;
    final columns = [
      for (final c in t.$columns)
        c == t.scoreDoc
            ? "CASE WHEN score_doc IS NULL OR score_doc = '' THEN NULL "
                "ELSE '$hasNotes' END AS score_doc"
            : c == t.baseJson
                ? 'NULL AS base_json'
                : '"${c.name}"',
    ].join(', ');
    return _db.customSelect(
      'SELECT $columns FROM songs WHERE deleted = 0'
      '${includeArchived ? '' : ' AND is_archived = 0'} ORDER BY title',
      readsFrom: {t},
    ).watch().map((rows) => [for (final r in rows) t.map(r.data)]);
  }

  /// Stands for the notes in [watchSongs].
  static const hasNotes = '1';

  Stream<Song?> watchSong(String id) {
    return (_db.select(_db.songs)..where((t) => t.id.equals(id)))
        .watchSingleOrNull();
  }

  Future<Song?> getSong(String id) {
    return (_db.select(_db.songs)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  /// Creates a new song from minimal data and returns its id.
  Future<String> createSong({
    required String title,
    String? artist,
    String? workspaceId,
    String bodyChordPro = '',
  }) async {
    final id = newId();
    final now = DateTime.now();
    await _db.into(_db.songs).insert(
          SongsCompanion.insert(
            id: id,
            title: title,
            artist: Value(artist),
            workspaceId: Value(workspaceId),
            bodyChordPro: Value(bodyChordPro),
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    return id;
  }

  /// Creates a song from raw ChordPro [content], lifting metadata from its
  /// directives. [fallbackTitle] (e.g. the file name) is used when there is no
  /// `{title}` directive. Returns the new song id.
  Future<String> importChordPro({
    required String content,
    required String fallbackTitle,
  }) async {
    final meta = parseChordProMeta(content, fallbackTitle: fallbackTitle);
    final id = newId();
    final now = DateTime.now();
    await _db.into(_db.songs).insert(
          SongsCompanion.insert(
            id: id,
            title: meta.title,
            artist: Value(meta.artist),
            composer: Value(meta.composer),
            lyricist: Value(meta.lyricist),
            songKey: Value(meta.songKey),
            bpm: Value(meta.bpm),
            genre: Value(meta.genre),
            bodyChordPro: Value(content),
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    return id;
  }

  /// The songs a new file may be the same as: the very same file, or a song
  /// with the same title that has text or notes like it.
  Future<({Song song, bool sameFile})?> duplicateOf({
    required String title,
    required bool notes,
    required bool text,
    required String sha256,
    String body = '',
  }) async {
    final file = await (_db.select(_db.songAttachments).join([
      innerJoin(_db.songs, _db.songs.id.equalsExp(_db.songAttachments.songId)),
    ])
          ..where(_db.songAttachments.sha256.equals(sha256) &
              _db.songAttachments.deleted.equals(false) &
              _db.songs.deleted.equals(false))
          ..limit(1))
        .getSingleOrNull();
    if (file != null) {
      return (song: file.readTable(_db.songs), sameFile: true);
    }
    final key = titleKey(title);
    if (key.isEmpty) return null;
    final titles = _db.selectOnly(_db.songs)
      ..addColumns([_db.songs.id, _db.songs.title])
      ..where(_db.songs.deleted.equals(false));
    final same = [
      for (final r in await titles.get())
        if (titleKey(r.read(_db.songs.title)!) == key) r.read(_db.songs.id)!,
    ];
    for (final id in same) {
      final s = (await getSong(id))!;
      final hasText = s.bodyChordPro.trim().isNotEmpty;
      final hasScore = (s.scoreDoc ?? '').isNotEmpty;
      if (text && hasText && !hasScore || notes && hasScore) {
        return (
          song: s,
          sameFile: text && s.bodyChordPro.trim() == body.trim(),
        );
      }
    }
    return null;
  }

  /// Restores songs from a library backup as **new** rows (additive merge — it
  /// never overwrites or deletes existing songs, so it is safe to run twice).
  /// Returns how many songs were inserted.
  Future<int> restoreSongs(List<SongBackup> songs) async {
    if (songs.isEmpty) return 0;
    await _db.transaction(() async {
      final now = DateTime.now();
      for (final b in songs) {
        await _db.into(_db.songs).insert(
              SongsCompanion.insert(
                id: newId(),
                title: b.title,
                artist: Value(b.artist),
                composer: Value(b.composer),
                lyricist: Value(b.lyricist),
                copyright: Value(b.copyright),
                language: Value(b.language),
                songKey: Value(b.songKey),
                bpm: Value(b.bpm),
                genre: Value(b.genre),
                difficulty: Value(b.difficulty),
                durationSeconds: Value(b.durationSeconds),
                bodyChordPro: Value(b.bodyChordPro),
                masteryLevel: Value(b.masteryLevel),
                isFavorite: Value(b.isFavorite),
                createdAt: Value(now),
                updatedAt: Value(now),
                dirty: const Value(true),
              ),
            );
      }
    });
    return songs.length;
  }

  /// Applies a partial update to a song.
  Future<void> updateSong(String id, SongsCompanion patch) async {
    final stamped = patch.copyWith(
      updatedAt: Value(DateTime.now()),
      dirty: const Value(true),
    );
    await (_db.update(_db.songs)..where((t) => t.id.equals(id))).write(stamped);
  }

  Future<void> setFavorite(String id, bool value) =>
      updateSong(id, SongsCompanion(isFavorite: Value(value)));

  Future<void> setArchived(String id, bool value) =>
      updateSong(id, SongsCompanion(isArchived: Value(value)));

  Future<void> setMastery(String id, String level) =>
      updateSong(id, SongsCompanion(masteryLevel: Value(level)));

  /// Soft-deletes a song (tombstone synced before hard removal).
  Future<void> deleteSong(String id) =>
      updateSong(id, const SongsCompanion(deleted: Value(true)));

  // ---- Sections ----

  Stream<List<SongSection>> watchSections(String songId, {String? versionId}) {
    final query = _db.select(_db.songSections)
      ..where((t) => t.songId.equals(songId) & t.deleted.equals(false));
    if (versionId != null) {
      query.where((t) => t.versionId.equals(versionId));
    }
    query.orderBy([(t) => OrderingTerm(expression: t.position)]);
    return query.watch();
  }

  Future<void> upsertSection(SongSectionsCompanion section) {
    return _db.into(_db.songSections).insertOnConflictUpdate(
          section.copyWith(
            updatedAt: Value(DateTime.now()),
            dirty: const Value(true),
          ),
        );
  }

  Future<void> deleteSection(String id) async {
    await (_db.update(_db.songSections)..where((t) => t.id.equals(id)))
        .write(SongSectionsCompanion(
      deleted: const Value(true),
      updatedAt: Value(DateTime.now()),
      dirty: const Value(true),
    ));
  }

  // ---- Versions ----

  /// For the pages: versions of a song in the private library are the person's
  /// own, without a group.
  Stream<List<SongVersion>> watchVersions(String songId) {
    final query = _db.select(_db.songVersions).join([
      leftOuterJoin(_db.songs, _db.songs.id.equalsExp(_db.songVersions.songId),
          useColumns: false),
    ])
      ..addColumns([_db.songs.inLibrary])
      ..where(_db.songVersions.songId.equals(songId) &
          _db.songVersions.deleted.equals(false))
      ..orderBy([
        OrderingTerm(expression: _db.songVersions.createdAt),
        OrderingTerm(expression: _db.songVersions.name),
      ]);
    return query.watch().map((rows) => [
          for (final r in rows)
            r.read(_db.songs.inLibrary) ?? false
                ? r
                    .readTable(_db.songVersions)
                    .copyWith(workspaceId: const Value(null))
                : r.readTable(_db.songVersions),
        ]);
  }

  Future<List<SongVersion>> getVersions(String songId) =>
      (_db.select(_db.songVersions)
            ..where((t) => t.songId.equals(songId) & t.deleted.equals(false)))
          .get();

  Future<SongVersion?> getVersion(String id) =>
      (_db.select(_db.songVersions)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  /// Creates a version of [songId]: personal, or of the group [workspaceId].
  /// It starts as the song is; what is changed later is kept in the version.
  /// With [copyOf] it starts as that version, with its own notes file.
  Future<String> createVersion({
    required String songId,
    required String name,
    String? workspaceId,
    String? editPolicy,
    SongVersion? copyOf,
    String? songKey,
    int? bpm,
    String bodyChordPro = '',
    bool joined = false,
    bool inSet = false,
    int? capo,
  }) async {
    final id = newId();
    final now = DateTime.now();
    String? fileKey;
    if (copyOf?.scoreFileKey case final from?) {
      final bytes = await _files.read(from);
      if (bytes != null) {
        fileKey = FileStore.newKey(
            from.split('/').first == FileStore.localSpace || workspaceId == null
                ? FileStore.localSpace
                : from.split('/').first,
            from);
        await _files.write(fileKey, bytes);
      }
    }
    final group = workspaceId == null
        ? null
        : await (_db.select(_db.workspaces)
              ..where((t) => t.id.equals(workspaceId)))
            .getSingleOrNull();
    await _db.into(_db.songVersions).insert(
          SongVersionsCompanion.insert(
            id: id,
            songId: songId,
            name: name,
            workspaceId: Value(workspaceId),
            serverId: Value(group?.serverId),
            editPolicy: Value(editPolicy ?? 'all'),
            songKey: Value(songKey ?? copyOf?.songKey),
            bpm: Value(bpm ?? copyOf?.bpm),
            bodyChordPro:
                Value(bodyChordPro.isEmpty ? copyOf?.bodyChordPro ?? '' : bodyChordPro),
            scoreDoc: Value(copyOf?.scoreDoc),
            scoreFormatVersion: Value(copyOf?.scoreFormatVersion),
            transpose: Value(copyOf?.transpose ?? 0),
            timeSignature: Value(copyOf?.timeSignature),
            style: Value(copyOf?.style),
            sequenceJson: Value(copyOf?.sequenceJson),
            sequenceBase: Value(copyOf?.sequenceBase),
            notes: Value(copyOf?.notes),
            scoreFileKey: Value(fileKey),
            joined: Value(joined),
            inSet: Value(inSet),
            capo: Value(capo ?? copyOf?.capo ?? 0),
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    return id;
  }

  /// An own version of [song] that is [steps] semitones above what is shown now
  /// ([from], or the song itself).
  Future<String> createVersionInKey(
    Song song, {
    SongVersion? from,
    required int steps,
    required String name,
    int? capo,
  }) =>
      _db.transaction(() async {
        final id = await createVersion(
            songId: song.id, name: name, copyOf: from, capo: capo);
        await moveVersion(song, id, steps);
        return id;
      });

  /// Moves a version of [song] by [steps] semitones. What it wrote down itself
  /// is moved, what it takes from the song only gets more steps.
  Future<void> moveVersion(Song song, String versionId, int steps) =>
      _db.transaction(() async {
        final v = await getVersion(versionId);
        if (v == null || steps == 0) return;
        var all = v.transpose + steps;
        while (all > maxVersionSteps) {
          all -= 12;
        }
        while (all < -maxVersionSteps) {
          all += 12;
        }
        final key = v.songKey?.trim() ?? '';
        final text = v.bodyChordPro;
        final newKey = key.isEmpty ? null : transposeKey(key, steps);
        await updateVersion(
          versionId,
          SongVersionsCompanion(
            transpose: Value(all),
            songKey: Value(newKey),
            bodyChordPro: text.trim().isEmpty
                ? const Value.absent()
                : Value(chordProSource(transposeText(
                    ChordProDocument.parse(text),
                    steps,
                    targetKey: newKey ??
                        ((song.songKey ?? '').isEmpty
                            ? null
                            : transposeKey(song.songKey!, all)),
                  ))),
          ),
        );
        if ((v.scoreDoc ?? '').isNotEmpty) {
          await saveVersionScore(versionId,
              transposeScore(decodeSongScore(v.scoreDoc!), steps));
        }
      });

  /// Applies a partial update to a version. Never touches the song.
  Future<void> updateVersion(String id, SongVersionsCompanion patch) async {
    await (_db.update(_db.songVersions)..where((t) => t.id.equals(id))).write(
      patch.copyWith(
        updatedAt: Value(DateTime.now()),
        dirty: const Value(true),
      ),
    );
  }

  /// Chooses what this device shows: a version, the original
  /// ([originalVersionId]) or, with null, what the group plays. Only the choice
  /// changes; song and versions stay as they are.
  Future<void> setActiveVersion(String songId, String? versionId) async {
    await (_db.update(_db.songs)..where((t) => t.id.equals(songId)))
        .write(SongsCompanion(activeVersionId: Value(versionId)));
  }

  Future<void> deleteVersion(String id) => updateVersion(
        id,
        const SongVersionsCompanion(
          deleted: Value(true),
          isDefault: Value(false),
        ),
      );

  /// Brings a deleted version back (undo).
  Future<void> restoreVersion(String id) =>
      updateVersion(id, const SongVersionsCompanion(deleted: Value(false)));

  /// Makes [versionId] the default of its group, or with null leaves the group
  /// [workspaceId] without one (it then plays the original).
  Future<void> setDefaultVersion({
    required String songId,
    required String workspaceId,
    required String? versionId,
  }) =>
      _db.transaction(() async {
        for (final v in await getVersions(songId)) {
          if (v.workspaceId != workspaceId) continue;
          final wanted = v.id == versionId;
          if (v.isDefault == wanted) continue;
          await updateVersion(
              v.id, SongVersionsCompanion(isDefault: Value(wanted)));
        }
      });

  // ---- The original score ----

  /// The song's score file as it was added: the newest `score` attachment.
  Future<SongAttachment?> originalScore(String songId) =>
      (_db.select(_db.songAttachments)
            ..where((t) =>
                t.songId.equals(songId) &
                t.kind.equals('score') &
                t.deleted.equals(false))
            ..orderBy([
              (t) => OrderingTerm(
                  expression: t.createdAt, mode: OrderingMode.desc),
              (t) => OrderingTerm(expression: t.id),
            ])
            ..limit(1))
          .getSingleOrNull();

  Future<Uint8List?> readFile(String key) => _files.read(key);

  /// Stores [bytes] as the score file of the song, unchanged. A former one is
  /// deleted: there is one original.
  Future<void> setOriginalScore(
    String songId,
    Uint8List bytes, {
    required String fileName,
  }) async {
    final song = await getSong(songId);
    final key =
        FileStore.newKey(song?.serverId ?? FileStore.localSpace, fileName);
    await _files.write(key, bytes);
    final before = await originalScore(songId);
    await addAttachment(
      songId: songId,
      kind: 'score',
      title: fileName,
      fileKey: key,
      sha256: sha256Hex(bytes),
      sizeBytes: bytes.length,
    );
    if (before != null) await deleteAttachment(before.id);
    if (song?.serverId != null) {
      // The notes shown were made from this file.
      await (_db.update(_db.songs)..where((t) => t.id.equals(songId)))
          .write(SongsCompanion(scoreSource: Value(sha256Hex(bytes))));
    }
  }

  // ---- Attachments ----

  /// For the pages, see [watchVersions].
  Stream<List<SongAttachment>> watchAttachments(String songId) =>
      _attachmentQuery(songId).watch().map(_attachments);

  /// The same, once.
  Future<List<SongAttachment>> attachmentsOf(String songId) async =>
      _attachments(await _attachmentQuery(songId).get());

  JoinedSelectStatement _attachmentQuery(String songId) =>
      _db.select(_db.songAttachments).join([
      leftOuterJoin(_db.songs, _db.songs.id.equalsExp(_db.songAttachments.songId),
          useColumns: false),
    ])
      ..addColumns([_db.songs.inLibrary])
      ..where(_db.songAttachments.songId.equals(songId) &
          _db.songAttachments.deleted.equals(false))
      ..orderBy([
        OrderingTerm(expression: _db.songAttachments.createdAt),
        // Several pictures come within the same second.
        OrderingTerm(expression: _db.songAttachments.rowId),
      ]);

  List<SongAttachment> _attachments(List<TypedResult> rows) => [
          for (final r in rows)
            r.read(_db.songs.inLibrary) ?? false
                ? r
                    .readTable(_db.songAttachments)
                    .copyWith(workspaceId: const Value(null))
                : r.readTable(_db.songAttachments),
        ];

  Future<void> addAttachment({
    required String songId,
    required String kind,
    String? title,
    String? fileKey,
    String? sha256,
    String? localPath,
    String? remoteUrl,
    String? voiceId,
    int? sizeBytes,
  }) async {
    final now = DateTime.now();
    final song = await getSong(songId);
    await _db.into(_db.songAttachments).insert(
          SongAttachmentsCompanion.insert(
            id: newId(),
            songId: songId,
            kind: kind,
            title: Value(title),
            serverId: Value(song?.serverId),
            fileKey: Value(fileKey),
            sha256: Value(sha256),
            localPath: Value(localPath),
            remoteUrl: Value(remoteUrl),
            voiceId: Value(voiceId),
            sizeBytes: Value(sizeBytes),
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
  }

  /// Stores [bytes] as a file of the song.
  Future<void> addFile(
    String songId, {
    required String kind,
    required String? title,
    required Uint8List? bytes,
    String? remoteUrl,
    String? voiceId,
  }) async {
    final song = await getSong(songId);
    String? key;
    if (bytes != null) {
      key = FileStore.newKey(
          song?.serverId ?? FileStore.localSpace, title ?? 'datei');
      await _files.write(key, bytes);
    }
    await addAttachment(
      songId: songId,
      kind: kind,
      title: title,
      fileKey: key,
      sha256: bytes == null ? null : sha256Hex(bytes),
      sizeBytes: bytes?.length,
      remoteUrl: remoteUrl,
      voiceId: voiceId,
    );
  }

  /// Puts a PDF with more pages in place of [old], whose pages it begins with:
  /// a file never changes on a server. The person's marks and how the pages
  /// are shown go along; [added] pages come behind.
  Future<void> replaceWithLonger(
      SongAttachment old, Uint8List pdf, int added, int before) async {
    final song = await getSong(old.songId);
    final key = FileStore.newKey(
        song?.serverId ?? FileStore.localSpace, old.title ?? 'datei.pdf');
    await _files.write(key, pdf);
    final id = newId();
    final now = DateTime.now();
    await _db.transaction(() async {
      await _db.into(_db.songAttachments).insert(
            SongAttachmentsCompanion.insert(
              id: id,
              songId: old.songId,
              kind: 'pdf',
              title: Value(old.title),
              serverId: Value(song?.serverId),
              fileKey: Value(key),
              sha256: Value(sha256Hex(pdf)),
              voiceId: Value(old.voiceId),
              sizeBytes: Value(pdf.length),
              // Stays in its place among the files.
              createdAt: Value(old.createdAt),
              updatedAt: Value(now),
              dirty: const Value(true),
            ),
          );
      final ink = await (_db.select(_db.inkLayers)
            ..where((t) => t.id.equals('pdf/${old.id}')))
          .getSingleOrNull();
      if (ink != null) {
        await _db.into(_db.inkLayers).insert(InkLayersCompanion.insert(
              id: 'pdf/$id',
              songId: ink.songId,
              strokesJson: ink.strokesJson,
              updatedAt: now,
              serverId: Value(ink.serverId),
              dirty: Value(ink.serverId != null),
            ));
      }
      final plan = await (_db.select(_db.pagePlans)
            ..where((t) => t.attachmentId.equals(old.id)))
          .getSingleOrNull();
      if (plan != null) {
        final look = PageLook.decode(plan.planJson);
        final order = look.order;
        await _db.into(_db.pagePlans).insert(PagePlansCompanion.insert(
              attachmentId: id,
              planJson: look
                  .copyWith(
                      order: () => order == null
                          ? null
                          : [
                              ...order,
                              for (var i = 1; i <= added; i++) before + i,
                            ])
                  .encode(),
              updatedAt: now,
            ));
      }
      await deleteAttachment(old.id);
    });
  }

  /// A song of its own from the pages [first] to [last] of [book], which are
  /// in [pdf]. The person's marks on them and the cut margins go along.
  Future<String> createFromBook(SongAttachment book, Uint8List pdf,
      {required String title, required int first, required int last}) async {
    final song = newId(), file = newId();
    final name = '${title.replaceAll(RegExp(r'[/\\:*?"<>|]'), ' ').trim()}.pdf';
    final key = FileStore.newKey(FileStore.localSpace, name);
    await _files.write(key, pdf);
    final now = DateTime.now();
    await _db.transaction(() async {
      await _db.into(_db.songs).insert(SongsCompanion.insert(
            id: song,
            title: title,
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ));
      await _db.into(_db.songAttachments).insert(
            SongAttachmentsCompanion.insert(
              id: file,
              songId: song,
              kind: 'pdf',
              title: Value(name),
              fileKey: Value(key),
              sha256: Value(sha256Hex(pdf)),
              sizeBytes: Value(pdf.length),
              createdAt: Value(now),
              updatedAt: Value(now),
              dirty: const Value(true),
            ),
          );
      final ink = await (_db.select(_db.inkLayers)
            ..where((t) => t.id.equals('pdf/${book.id}')))
          .getSingleOrNull();
      final strokes = [
        for (final s in InkStroke.decode(ink?.strokesJson ?? '[]'))
          if (s.anchor >= first && s.anchor <= last)
            InkStroke(
                anchor: s.anchor - first + 1, tool: s.tool, points: s.points),
      ];
      if (strokes.isNotEmpty) {
        await _db.into(_db.inkLayers).insert(InkLayersCompanion.insert(
              id: 'pdf/$file',
              songId: song,
              strokesJson: InkStroke.encode(strokes),
              updatedAt: now,
              dirty: const Value(true),
            ));
      }
      final plan = await (_db.select(_db.pagePlans)
            ..where((t) => t.attachmentId.equals(book.id)))
          .getSingleOrNull();
      final look = PageLook.decode(plan?.planJson);
      if (look.cuts) {
        await _db.into(_db.pagePlans).insert(PagePlansCompanion.insert(
              attachmentId: file,
              planJson:
                  look.copyWith(order: () => null, marks: const []).encode(),
              updatedAt: now,
            ));
      }
    });
    return song;
  }

  /// After notes came to a song of a server: says which file they were made
  /// from, or makes one when they were only written in the app.
  Future<void> keepOriginal(String songId, SongScore score) async {
    final file = await originalScore(songId);
    if (file?.sha256 == null) return keepScoreAsFile(songId, score);
    await (_db.update(_db.songs)..where((t) => t.id.equals(songId)))
        .write(SongsCompanion(scoreSource: Value(file!.sha256)));
  }

  /// Assigns an attachment to a choir voice (or clears it with null). A content
  /// edit, so it marks the row dirty for sync.
  Future<void> setAttachmentVoice(String id, String? voiceId) async {
    await (_db.update(_db.songAttachments)..where((t) => t.id.equals(id)))
        .write(SongAttachmentsCompanion(
      voiceId: Value(voiceId),
      updatedAt: Value(DateTime.now()),
      dirty: const Value(true),
    ));
  }

  Future<void> deleteAttachment(String id) async {
    await (_db.update(_db.songAttachments)..where((t) => t.id.equals(id)))
        .write(SongAttachmentsCompanion(
      deleted: const Value(true),
      updatedAt: Value(DateTime.now()),
      dirty: const Value(true),
    ));
  }

  /// Gives a recording or link of a group's song to [groupId]; it is sent with
  /// the next sync. Not possible for files that are too large: see
  /// [maxMediaBytes].
  Future<void> giveMedia(String id, String groupId) async {
    final a = await (_db.select(_db.songAttachments)
          ..where((t) => t.id.equals(id)))
        .getSingle();
    final song = await getSong(a.songId);
    if (song?.serverId == null || !const {'audio', 'link'}.contains(a.kind)) {
      return;
    }
    await (_db.update(_db.songAttachments)..where((t) => t.id.equals(id)))
        .write(SongAttachmentsCompanion(
      workspaceId: Value(groupId),
      serverId: Value(song!.serverId),
      remoteId: const Value(null),
      revision: const Value(notOnServer),
      syncError: const Value(null),
      updatedAt: Value(DateTime.now()),
      dirty: const Value(true),
    ));
  }

  /// Takes a recording or link from the group; the person keeps a copy.
  Future<void> takeMediaBack(String id) async {
    final a = await (_db.select(_db.songAttachments)
          ..where((t) => t.id.equals(id)))
        .getSingle();
    final bytes = a.fileKey == null ? null : await _files.read(a.fileKey!);
    await addFile(a.songId,
        kind: a.kind, title: a.title, bytes: bytes, remoteUrl: a.remoteUrl);
    await deleteAttachment(id);
  }

  /// Records (or clears) the downloaded copy of a linked attachment. With
  /// [fileKey] null it is gone; the URL is left intact so it can be downloaded
  /// again. Not a content edit, so it doesn't mark the row dirty.
  Future<void> setAttachmentCache(
    String id, {
    required String? fileKey,
    int? sizeBytes,
  }) async {
    await (_db.update(_db.songAttachments)..where((t) => t.id.equals(id)))
        .write(SongAttachmentsCompanion(
      fileKey: Value(fileKey),
      localPath: const Value(null),
      sizeBytes: Value(sizeBytes),
      updatedAt: Value(DateTime.now()),
    ));
  }

  /// All non-deleted attachments across [songIds] (for bundle offline prefetch).
  Future<List<SongAttachment>> attachmentsForSongs(List<String> songIds) {
    if (songIds.isEmpty) return Future.value(const []);
    return (_db.select(_db.songAttachments)
          ..where((t) => t.songId.isIn(songIds) & t.deleted.equals(false)))
        .get();
  }

  /// All attachments whose file is in [space] of the file store.
  Future<List<SongAttachment>> cachedAttachmentsIn(String space) {
    return (_db.select(_db.songAttachments)
          ..where((t) => t.fileKey.like('$space/%')))
        .get();
  }

  // ---- Voices (choir SATB+) ----

  Stream<List<SongVoice>> watchVoices(String songId) {
    return (_db.select(_db.songVoices)
          ..where((t) => t.songId.equals(songId) & t.deleted.equals(false))
          ..orderBy([
            (t) => OrderingTerm(expression: t.position),
            (t) => OrderingTerm(expression: t.name),
          ]))
        .watch();
  }

  Future<String> addVoice({
    required String songId,
    required String name,
    required int position,
    String? parentId,
  }) async {
    final id = newId();
    final now = DateTime.now();
    await _db.into(_db.songVoices).insert(
          SongVoicesCompanion.insert(
            id: id,
            songId: songId,
            name: name,
            parentId: Value(parentId),
            position: Value(position),
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    return id;
  }

  Future<void> renameVoice(String id, String name) async {
    await (_db.update(_db.songVoices)..where((t) => t.id.equals(id)))
        .write(SongVoicesCompanion(
      name: Value(name),
      updatedAt: Value(DateTime.now()),
      dirty: const Value(true),
    ));
  }

  /// Rewrites the [position] of each voice to match the order of [orderedIds].
  Future<void> setVoicePositions(List<String> orderedIds) async {
    await _db.transaction(() async {
      final now = DateTime.now();
      for (var i = 0; i < orderedIds.length; i++) {
        await (_db.update(_db.songVoices)
              ..where((t) => t.id.equals(orderedIds[i])))
            .write(SongVoicesCompanion(
          position: Value(i),
          updatedAt: Value(now),
          dirty: const Value(true),
        ));
      }
    });
  }

  /// Soft-deletes a voice — and, when it's a section, its divisi parts too — and
  /// un-assigns any attachments scoped to the removed voices (they fall back to
  /// "all voices") in one transaction.
  Future<void> deleteVoice(String id) async {
    await _db.transaction(() async {
      final now = DateTime.now();
      final parts = await (_db.select(_db.songVoices)
            ..where((t) => t.parentId.equals(id) & t.deleted.equals(false)))
          .get();
      final ids = [id, ...parts.map((p) => p.id)];
      await (_db.update(_db.songVoices)..where((t) => t.id.isIn(ids))).write(
        SongVoicesCompanion(
          deleted: const Value(true),
          updatedAt: Value(now),
          dirty: const Value(true),
        ),
      );
      await (_db.update(_db.songAttachments)..where((t) => t.voiceId.isIn(ids)))
          .write(SongAttachmentsCompanion(
        voiceId: const Value(null),
        updatedAt: Value(now),
        dirty: const Value(true),
      ));
    });
  }

  /// Makes a MusicXML file from notes that were only written in the app, so the
  /// song has one like imported songs do.
  Future<void> keepScoreAsFile(String songId, SongScore score) async {
    final song = await getSong(songId);
    await setOriginalScore(
      songId,
      Uint8List.fromList(utf8.encode(exportSongScoreToMusicXml(score))),
      fileName: '${fileStemFor(song?.title ?? '')}.musicxml',
    );
  }

  // ---- SongScore (§5A canonical model) ----

  /// Imports a parsed [score] as a new song: stores the canonical `scoreDoc`
  /// (+ parts mirror) *and* a derived ChordPro body so the existing UI renders it
  /// immediately. The file it came from ([original], called [fileName]) is kept
  /// unchanged as the song's score; `scoreDoc` is only derived from it.
  /// [fallbackTitle] (e.g. the file name) is used when the score carries no
  /// title. Returns the new song id.
  Future<String> importSongScore(
    SongScore score, {
    required String fallbackTitle,
    Uint8List? original,
    String? fileName,
  }) async {
    final title = (score.work.title?.trim().isNotEmpty ?? false)
        ? score.work.title!.trim()
        : fallbackTitle;
    final id = await createSong(
      title: title,
      artist: score.work.composer,
      bodyChordPro: songScoreToChordPro(score),
    );
    await updateSong(
      id,
      SongsCompanion(
        songKey: Value(keyOfScore(score)),
        bpm: Value(score.global.tempoMap.firstOrNull?.bpm.round()),
      ),
    );
    await saveSongScore(id, score);
    if (original != null) {
      await setOriginalScore(id, original, fileName: fileName ?? '$title.xml');
    }
    return id;
  }

  /// Decodes the stored `scoreDoc` for [songId], or null if the song is
  /// chord-only (no score) or unreadable.
  Future<SongScore?> loadSongScore(String songId) async {
    final song = await getSong(songId);
    final doc = song?.scoreDoc;
    if (doc == null || doc.isEmpty) return null;
    try {
      return decodeSongScore(doc);
    } catch (_) {
      return null;
    }
  }

  /// Persists [score] for [songId]: stores the serialized doc on the song and
  /// rebuilds the denormalized `song_parts` mirror, in one transaction. The
  /// parts mirror is fully replaced (it's derived, not user-authored).
  Future<void> saveSongScore(String songId, SongScore score) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      await (_db.update(_db.songs)..where((t) => t.id.equals(songId))).write(
        SongsCompanion(
          scoreDoc: Value(encodeSongScore(score)),
          scoreFormatVersion: const Value(songScoreFormatVersion),
          updatedAt: Value(now),
          dirty: const Value(true),
        ),
      );
      await (_db.delete(_db.songParts)..where((t) => t.songId.equals(songId)))
          .go();
      for (final r in songScoreToPartRows(songId, score)) {
        await _db.into(_db.songParts).insert(SongPartsCompanion.insert(
              // Part ids ("P1") repeat from song to song.
              id: '$songId/${r.id}',
              songId: r.songId,
              versionId: Value(r.versionId),
              parentId: Value(r.parentId),
              name: r.name,
              abbreviation: Value(r.abbreviation),
              kind: Value(r.kind),
              clef: Value(r.clef),
              transposeSemitones: Value(r.transposeSemitones),
              staffCount: Value(r.staffCount),
              tuning: Value(r.tuning),
              capo: Value(r.capo),
              midiProgram: Value(r.midiProgram),
              defaultVisible: Value(r.defaultVisible),
              color: Value(r.color),
              position: Value(r.position),
              createdAt: Value(now),
              updatedAt: Value(now),
              dirty: const Value(true),
            ));
      }
    });
  }

  /// Reads the notes from their file again when an earlier version of the app
  /// did, which did not know slurs, sections and repeats. The file is the
  /// original, so nothing of the person's can get lost; the song does not count
  /// as changed.
  Future<void> refreshScore(String songId) async {
    final song = await getSong(songId);
    final doc = song?.scoreDoc ?? '';
    if (doc.isEmpty) return;
    final model = RegExp(r'"modelVersion":\s*(\d+)').firstMatch(doc)?.group(1);
    if ((int.tryParse(model ?? '') ?? 1) >= songScoreModelVersion) return;
    final file = await originalScore(songId);
    final bytes = file?.fileKey == null ? null : await readFile(file!.fileKey!);
    final score = bytes == null
        ? null
        : parseMusicScoreFile(bytes, file!.title ?? 'noten.musicxml');
    if (score == null || score.parts.isEmpty) return;
    await (_db.update(_db.songs)..where((t) => t.id.equals(songId)))
        .write(SongsCompanion(scoreDoc: Value(encodeSongScore(score))));
  }

  /// Watches the denormalized part rows for [songId] (for list/toggle UI),
  /// ordered by position.
  Stream<List<SongPart>> watchSongParts(String songId) {
    return (_db.select(_db.songParts)
          ..where((t) => t.songId.equals(songId) & t.deleted.equals(false))
          ..orderBy([
            (t) => OrderingTerm(expression: t.position),
            (t) => OrderingTerm(expression: t.name),
          ]))
        .watch();
  }

  /// Stores [score] as the own notes of a version, with the MusicXML file that
  /// goes to the group. The song and its original stay untouched.
  Future<void> saveVersionScore(String versionId, SongScore score) async {
    final version = await getVersion(versionId);
    if (version == null) return;
    final key = FileStore.newKey(
        version.serverId ?? FileStore.localSpace, 'noten.musicxml');
    await _files.write(
      key,
      Uint8List.fromList(utf8.encode(exportSongScoreToMusicXml(score))),
    );
    await updateVersion(
      versionId,
      SongVersionsCompanion(
        scoreDoc: Value(encodeSongScore(score)),
        scoreFormatVersion: const Value(songScoreFormatVersion),
        scoreFileKey: Value(key),
        scoreFileRemoteId: const Value(null),
      ),
    );
    if (version.scoreFileKey case final old?) await _files.delete(old);
  }

  // ---- Comments ----

  Stream<List<SongComment>> watchComments(String songId) {
    return (_db.select(_db.songComments)
          ..where((t) => t.songId.equals(songId) & t.deleted.equals(false))
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .watch();
  }

  Future<void> addComment({
    required String songId,
    required String body,
    String? anchorSectionId,
    int? anchorLine,
  }) async {
    final now = DateTime.now();
    await _db.into(_db.songComments).insert(
          SongCommentsCompanion.insert(
            id: newId(),
            songId: songId,
            body: body,
            anchorSectionId: Value(anchorSectionId),
            anchorLine: Value(anchorLine),
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
  }

  Future<void> setCommentResolved(String id, bool value) async {
    await (_db.update(_db.songComments)..where((t) => t.id.equals(id)))
        .write(SongCommentsCompanion(
      resolved: Value(value),
      updatedAt: Value(DateTime.now()),
      dirty: const Value(true),
    ));
  }

  Future<void> deleteComment(String id) async {
    await (_db.update(_db.songComments)..where((t) => t.id.equals(id)))
        .write(SongCommentsCompanion(
      deleted: const Value(true),
      updatedAt: Value(DateTime.now()),
      dirty: const Value(true),
    ));
  }

  // ---- Tags ----

  Stream<List<Tag>> watchTags({String? workspaceId}) {
    final query = _db.select(_db.tags)..where((t) => t.deleted.equals(false));
    if (workspaceId != null) {
      query.where((t) => t.workspaceId.equals(workspaceId));
    }
    query.orderBy([(t) => OrderingTerm(expression: t.label)]);
    return query.watch();
  }

  Future<String> createTag(String label, {String? color, String? workspaceId}) async {
    final id = newId();
    final now = DateTime.now();
    await _db.into(_db.tags).insert(
          TagsCompanion.insert(
            id: id,
            label: label,
            color: Value(color),
            workspaceId: Value(workspaceId),
            createdAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
        );
    return id;
  }

  Future<void> deleteTag(String id) async {
    await _db.transaction(() async {
      await (_db.update(_db.tags)..where((t) => t.id.equals(id))).write(
        TagsCompanion(
          deleted: const Value(true),
          updatedAt: Value(DateTime.now()),
          dirty: const Value(true),
        ),
      );
      await (_db.delete(_db.songTags)..where((t) => t.tagId.equals(id))).go();
    });
  }

  /// Streams every song→tag link (non-deleted), for in-memory filtering.
  Stream<List<SongTag>> watchAllSongTags() {
    return (_db.select(_db.songTags)..where((t) => t.deleted.equals(false)))
        .watch();
  }

  /// Replaces the full set of tags assigned to [songId].
  Future<void> setSongTags(String songId, Set<String> tagIds) async {
    await _db.transaction(() async {
      await (_db.delete(_db.songTags)..where((t) => t.songId.equals(songId)))
          .go();
      final now = DateTime.now();
      for (final tagId in tagIds) {
        await _db.into(_db.songTags).insert(
              SongTagsCompanion.insert(
                id: newId(),
                songId: songId,
                tagId: tagId,
                createdAt: Value(now),
                updatedAt: Value(now),
                dirty: const Value(true),
              ),
            );
      }
    });
  }
}
