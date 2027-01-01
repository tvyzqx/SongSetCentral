import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/sync/private_library.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/music/tab_sheet.dart' show canTab;
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/harmony_text.dart';
import 'package:songsetcentral/core/music/song_merge.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/syllable_store.dart';
import 'package:songsetcentral/features/songs/data/title_key.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/data/version_rights.dart';

export 'package:songsetcentral/features/songs/data/title_key.dart';

/// Which songs belong together: a text with chords and notes of one piece.
class SongPair {
  const SongPair(this.text, this.notes, {this.sure = true});

  /// The song with text and chords, and the one with notes; the same when one
  /// song has both and they were not joined yet.
  final Song text;
  final Song notes;

  /// Same title and nothing else that would fit. Others are only offered.
  final bool sure;

  bool get same => text.id == notes.id;
}

/// A song as [findPairs] looks at it: without its long texts.
typedef PairSong = ({Song song, bool text, bool notes, List<String> names});

/// Finds texts and notes that belong together. Same title: sure, when there is
/// exactly one of each. Similar titles, or several with the same one, are for
/// the person to decide.
List<SongPair> findPairs(List<PairSong> songs) {
  final texts = [for (final s in songs) if (s.text && !s.notes) s];
  final notes = [for (final s in songs) if (s.notes && !s.text) s];
  final out = <SongPair>[
    for (final s in songs)
      if (s.text && s.notes) SongPair(s.song, s.song),
  ];
  Set<String> keys(PairSong s) => {
        for (final n in [s.song.title, ...s.names])
          if (titleKey(n) case final k when k.isNotEmpty) k,
      };
  final textKeys = {for (final t in texts) t.song.id: keys(t)};
  final notesBy = <String, List<PairSong>>{};
  for (final n in notes) {
    for (final k in keys(n)) {
      notesBy.putIfAbsent(k, () => []).add(n);
    }
  }
  final found = <String, Set<PairSong>>{
    for (final t in texts)
      t.song.id: {for (final k in textKeys[t.song.id]!) ...?notesBy[k]},
  };
  final wanted = <String, int>{};
  for (final set in found.values) {
    for (final n in set) {
      wanted[n.song.id] = (wanted[n.song.id] ?? 0) + 1;
    }
  }
  final taken = <String>{};
  for (final t in texts) {
    final set = found[t.song.id]!;
    for (final n in set) {
      out.add(SongPair(t.song, n.song,
          sure: set.length == 1 && wanted[n.song.id] == 1));
      taken
        ..add(t.song.id)
        ..add(n.song.id);
    }
  }
  // Nearly the same title: "Amazing Grace" and "Amazing Grace My Chains".
  final rest = {
    for (final n in notes)
      if (!taken.contains(n.song.id)) n: keys(n),
  };
  for (final t in texts) {
    if (taken.contains(t.song.id)) continue;
    for (final e in rest.entries) {
      if (textKeys[t.song.id]!.any((a) => e.value.any((b) => _similar(a, b)))) {
        out.add(SongPair(t.song, e.key.song, sure: false));
      }
    }
  }
  return out;
}

bool _similar(String a, String b) {
  if (a.length < 5 || b.length < 5) return false;
  final short = a.length < b.length ? a : b, long = a.length < b.length ? b : a;
  if (long.startsWith('$short ') && short.contains(' ')) return true;
  if (long.length - short.length > 2) return false;
  // At most two letters differ.
  var row = [for (var j = 0; j <= b.length; j++) j];
  for (var i = 1; i <= a.length; i++) {
    final next = [i];
    for (var j = 1; j <= b.length; j++) {
      final same = a[i - 1] == b[j - 1] ? 0 : 1;
      next.add([row[j] + 1, next[j - 1] + 1, row[j - 1] + same]
          .reduce((x, y) => x < y ? x : y));
    }
    row = next;
  }
  return row.last <= (short.length >= 10 ? 2 : 1);
}

enum JoinState { ready, review, failed }

/// Joins and takes apart. The originals are never changed: the joined notes
/// are a version of their own.
class SongJoiner {
  SongJoiner(this._db, this._songs, this._syllables);

  final AppDatabase _db;
  final SongRepository _songs;
  final Future<SyllableStore> Function() _syllables;

  /// Tables whose rows belong to a song and move with it.
  static const _children = [
    'song_attachments', 'song_versions', 'song_comments', 'song_voices',
    'setlist_items', 'practice_sessions', 'practice_plan_items',
    'loop_markers', 'workspace_tasks', //
  ];

  /// What can be joined in the library: pairs, and songs that have both.
  Future<List<SongPair>> pairs({Set<String>? among}) async {
    final songs = await (_db.select(_db.songs)
          ..where((t) => t.deleted.equals(false)))
        .get();
    final merged = {
      for (final m in await _db.select(_db.songMerges).get()) m.songId: m,
    };
    final files = await (_db.select(_db.songAttachments)
          ..where((t) =>
              t.deleted.equals(false) &
              t.kind.isIn(const ['score', 'chordpro'])))
        .get();
    final names = <String, List<String>>{};
    for (final f in files) {
      if (f.title case final t?) names.putIfAbsent(f.songId, () => []).add(t);
    }
    final list = <PairSong>[];
    for (final s in songs) {
      if (merged[s.id] case final m? when m.source == _source(s)) continue;
      final notes = (s.scoreDoc ?? '').isNotEmpty;
      list.add((
        song: s,
        text: hasChordProText(s.bodyChordPro) &&
            (!notes || _ownText(s) && !_complete(s.scoreDoc!)),
        notes: notes,
        names: names[s.id] ?? const [],
      ));
    }
    return [
      for (final p in findPairs(list))
        if ((among == null ||
                among.contains(p.text.id) ||
                among.contains(p.notes.id)) &&
            canJoin(p.text, p.notes))
          p,
    ];
  }

  /// Two songs of a server would have to be deleted for the whole group; only
  /// a personal one can go into another.
  static bool canJoin(Song a, Song b) =>
      a.id == b.id || a.isPersonal || b.isPersonal;

  /// Whether the text was written by someone, not made from the notes when
  /// they were imported.
  bool _ownText(Song s) => s.bodyChordPro.contains('[') ||
      !s.bodyChordPro.trimLeft().startsWith('{title:');

  static bool _complete(String scoreDoc) =>
      scoreDoc.contains('"harmonies"') && scoreDoc.contains('"lyrics"');

  static String _source(Song s) =>
      sha1.convert(utf8.encode(
          // Notes of a server are made anew from their file now and then.
          '${s.bodyChordPro}\n${s.scoreSource ?? s.scoreDoc}')).toString();

  /// Makes one song of a pair and joins text and notes. The song that stays is
  /// the one of the server, else the text. Null = they are two songs after all;
  /// nothing was changed.
  Future<String?> join(SongPair pair, {required String versionName}) async {
    if (pair.same) {
      await merge(pair.text.id, versionName: versionName);
      return pair.text.id;
    }
    if (!canJoin(pair.text, pair.notes)) return null;
    await _songs.refreshScore(pair.notes.id);
    final score = _decode((await _songs.getSong(pair.notes.id))?.scoreDoc);
    if (score == null) return null;
    // Try before touching anything.
    final result = await _run(score, pair.text.bodyChordPro);
    if (!result.fits) return null;

    final keep = pair.notes.serverId != null ? pair.notes : pair.text;
    final other = identical(keep, pair.notes) ? pair.text : pair.notes;
    await _db.transaction(() async {
      final moved = <String, List<String>>{};
      for (final table in _children) {
        final rows = await _db.customSelect(
          'SELECT id FROM $table WHERE song_id = ? AND deleted = 0',
          variables: [Variable(other.id)],
        ).get();
        var ids = [for (final r in rows) r.read<String>('id')];
        if (table == 'practice_plan_items' && ids.isNotEmpty) {
          final there = await _db.customSelect(
            'SELECT id FROM practice_plan_items WHERE song_id = ? AND deleted = 0',
            variables: [Variable(keep.id)],
          ).get();
          if (there.isNotEmpty) ids = const [];
        }
        if (ids.isEmpty) continue;
        moved[table] = ids;
        await _point(table, ids, keep);
      }
      final was = {
        'title': keep.title,
        'songKey': keep.songKey,
        'bpm': keep.bpm,
        'composer': keep.composer,
        'artist': keep.artist,
        'body': keep.bodyChordPro == pair.text.bodyChordPro
            ? null
            : keep.bodyChordPro,
      };
      await _songs.updateSong(
        keep.id,
        SongsCompanion(
          bodyChordPro: Value(pair.text.bodyChordPro),
          songKey: Value(keep.songKey ?? other.songKey),
          bpm: Value(keep.bpm ?? other.bpm),
          composer: Value(keep.composer ?? other.composer),
          artist: Value(keep.artist ?? other.artist),
        ),
      );
      if (keep.id != pair.notes.id) {
        await _songs.saveSongScore(keep.id, score);
        if (keep.serverId != null) await _songs.keepOriginal(keep.id, score);
      }
      // The other one keeps its groups for the day it is taken apart.
      await copyLocalGroups(_db, from: other.id, to: keep.id);
      await _songs.updateSong(
          other.id, const SongsCompanion(deleted: Value(true)));
      await _db.into(_db.songMerges).insertOnConflictUpdate(
            SongMergesCompanion.insert(
              songId: keep.id,
              state: JoinState.review.name,
              undoJson: Value(jsonEncode({
                'other': other.id,
                'moved': moved,
                'was': was,
                'hadScore': keep.id == pair.notes.id,
              })),
              updatedAt: DateTime.now(),
            ),
          );
      await _store(keep.id, result, versionName);
    });
    return keep.id;
  }

  /// Joins text and notes of one song, again when one of them changed.
  Future<JoinState> merge(
    String songId, {
    required String versionName,
    SungPart? part,
  }) async {
    await _songs.refreshScore(songId);
    final song = await _songs.getSong(songId);
    final score = _decode(song?.scoreDoc);
    if (song == null || score == null) return JoinState.failed;
    final result = await _run(score, song.bodyChordPro, part: part?.index);
    return _db.transaction(() => _store(songId, result, versionName));
  }

  Future<MergeResult> _run(SongScore score, String text, {int? part}) async {
    final syllables = await _syllables();
    // Let the page show how far it is.
    await Future<void>.delayed(Duration.zero);
    return mergeSong(score, ChordProDocument.parse(text),
        syllabifier: syllables.of, part: part);
  }

  Future<JoinState> _store(
      String songId, MergeResult result, String versionName) async {
    final song = (await _songs.getSong(songId))!;
    final old = await mergeOf(songId);
    var version = old?.versionId;
    if (result.fits) {
      final there = version == null ? null : await _songs.getVersion(version);
      if (there == null || there.deleted) {
        version = await _songs.createVersion(songId: songId, name: versionName);
      }
      await _songs.saveVersionScore(version!, result.score);
    }
    final state = !result.fits
        ? JoinState.failed
        : result.sure
            ? JoinState.ready
            : JoinState.review;
    await _db.into(_db.songMerges).insertOnConflictUpdate(
          SongMergesCompanion(
            songId: Value(songId),
            versionId: Value(version),
            state: Value(state.name),
            marksJson:
                Value(jsonEncode([for (final m in result.marks) m.toJson()])),
            shift: Value(result.shift),
            source: Value(_source(song)),
            undoJson: Value(old?.undoJson),
            updatedAt: Value(DateTime.now()),
          ),
        );
    return state;
  }

  /// Gives the joined notes to [groupId], again when they were given before:
  /// then its version gets the present state. The original and the person's
  /// own joined notes stay as they are. Returns whether there was something to
  /// give.
  Future<bool> giveToGroup(String songId, String groupId,
      {required String versionName}) async {
    final own = (await mergeOf(songId))?.versionId;
    final mine = own == null ? null : await _songs.getVersion(own);
    final score = _decode(mine?.scoreDoc);
    if (mine == null || score == null) return false;
    final there = [
      for (final v in await _songs.getVersions(songId))
        if (v.workspaceId == groupId && v.joined) v,
    ];
    if (there.isEmpty) {
      await _songs.createVersion(
        songId: songId,
        name: versionName,
        workspaceId: groupId,
        copyOf: mine,
        joined: true,
      );
    } else {
      await _songs.saveVersionScore(there.first.id, score);
    }
    return true;
  }

  Future<SongMerge?> mergeOf(String songId) => (_db.select(_db.songMerges)
        ..where((t) => t.songId.equals(songId)))
      .getSingleOrNull();

  Stream<List<SongMerge>> watchAll() => _db.select(_db.songMerges).watch();

  /// Stores the joined notes after someone looked at them. No [marks] left
  /// means the song is done.
  Future<void> correct(
      String songId, SongScore score, List<MergeMark> marks) async {
    final merge = await mergeOf(songId);
    final version = merge?.versionId;
    if (version == null) return;
    await _songs.saveVersionScore(version, score);
    await (_db.update(_db.songMerges)..where((t) => t.songId.equals(songId)))
        .write(SongMergesCompanion(
      state: Value(marks.isEmpty ? JoinState.ready.name : JoinState.review.name),
      marksJson: Value(jsonEncode([for (final m in marks) m.toJson()])),
      updatedAt: Value(DateTime.now()),
    ));
  }

  /// Whether text or notes were changed since they were joined.
  static bool outdated(SongMerge merge, Song song) =>
      merge.source != null && merge.source != _source(song);

  /// Takes a joined song apart: two songs as before, with everything that
  /// belonged to each. What was joined goes away as a version (it can be
  /// brought back from the versions' undo). Songs that always were one only
  /// lose the joined view.
  Future<void> takeApart(String songId) async {
    final merge = await mergeOf(songId);
    if (merge == null) return;
    await _db.transaction(() async {
      if (merge.versionId case final v?) await _songs.deleteVersion(v);
      if (merge.undoJson case final json?) {
        final undo = jsonDecode(json) as Map<String, dynamic>;
        final other = undo['other'] as String;
        final was = undo['was'] as Map<String, dynamic>;
        await _songs.updateSong(
            other, const SongsCompanion(deleted: Value(false)));
        final back = await _songs.getSong(other);
        if (back != null) {
          for (final e in (undo['moved'] as Map<String, dynamic>).entries) {
            if (!_children.contains(e.key)) continue;
            final ids = [for (final id in e.value as List) '$id'];
            final uploaded = e.key == 'song_attachments' &&
                (await _songs.getSong(songId))?.serverId != null;
            if (uploaded) {
              await _copyFilesBack(ids, back.id);
            } else {
              await _point(e.key, ids, back, from: songId);
            }
          }
        }
        final now = (await _songs.getSong(songId))!;
        await _songs.updateSong(
          songId,
          SongsCompanion(
            songKey: Value(was['songKey'] as String?),
            bpm: Value(was['bpm'] as int?),
            composer: Value(was['composer'] as String?),
            artist: Value(was['artist'] as String?),
            bodyChordPro: undo['hadScore'] == true
                ? Value(was['body'] as String? ?? now.bodyChordPro)
                : const Value.absent(),
            scoreDoc: undo['hadScore'] == true
                ? const Value.absent()
                : const Value(null),
            activeVersionId: const Value(null),
          ),
        );
        if (undo['hadScore'] != true) {
          await (_db.delete(_db.songParts)
                ..where((t) => t.songId.equals(songId)))
              .go();
        }
      }
      await (_db.delete(_db.songMerges)..where((t) => t.songId.equals(songId)))
          .go();
    });
  }

  /// Files that went to the server stay there until the song there lets go of
  /// them; the personal song gets copies.
  Future<void> _copyFilesBack(List<String> ids, String songId) async {
    final rows = await (_db.select(_db.songAttachments)
          ..where((t) => t.id.isIn(ids) & t.deleted.equals(false)))
        .get();
    for (final a in rows) {
      final bytes =
          a.fileKey == null ? null : await _songs.readFile(a.fileKey!);
      await _songs.addFile(songId,
          kind: a.kind,
          title: a.title,
          bytes: bytes,
          remoteUrl: a.remoteUrl);
      await _songs.deleteAttachment(a.id);
    }
  }

  /// Lets rows of [table] point to [song]. A set of a group then counts as
  /// changed.
  Future<void> _point(String table, List<String> ids, Song song,
      {String? from}) async {
    for (final id in ids) {
      final server = table == 'setlist_items' ? ', song_remote_id = ?' : '';
      await _db.customUpdate(
        'UPDATE $table SET song_id = ?, dirty = 1$server WHERE id = ?'
        '${from == null ? '' : ' AND song_id = ?'}',
        variables: [
          Variable(song.id),
          if (server.isNotEmpty) Variable(song.remoteId),
          Variable(id),
          if (from != null) Variable(from),
        ],
        updates: {_db.allTables.firstWhere((t) => t.actualTableName == table)},
      );
    }
    if (table == 'song_attachments') {
      // The files of a personal song go up with the song of the group.
      await (_db.update(_db.songAttachments)..where((t) => t.id.isIn(ids)))
          .write(SongAttachmentsCompanion(serverId: Value(song.serverId)));
    }
    if (table == 'setlist_items') {
      final sets = await (_db.selectOnly(_db.setlistItems, distinct: true)
            ..addColumns([_db.setlistItems.setlistId])
            ..where(_db.setlistItems.id.isIn(ids)))
          .map((r) => r.read(_db.setlistItems.setlistId)!)
          .get();
      await (_db.update(_db.setlists)..where((t) => t.id.isIn(sets))).write(
          SetlistsCompanion(
              dirty: const Value(true), updatedAt: Value(DateTime.now())));
    }
  }

  SongScore? _decode(String? doc) {
    if (doc == null || doc.isEmpty) return null;
    try {
      return decodeSongScore(doc);
    } catch (_) {
      return null;
    }
  }
}

/// The part that sings, when the person says so.
typedef SungPart = ({int index});

final songJoinerProvider = Provider<SongJoiner>((ref) => SongJoiner(
      ref.watch(appDatabaseProvider),
      ref.watch(songRepositoryProvider),
      () => ref.read(syllableStoreProvider.future),
    ));

final songMergesProvider = StreamProvider<Map<String, SongMerge>>((ref) => ref
    .watch(songJoinerProvider)
    .watchAll()
    .map((all) => {for (final m in all) m.songId: m}));

final songMergeProvider = Provider.family<SongMerge?, String>(
    (ref, id) => ref.watch(songMergesProvider.select((m) => m.value?[id])));

List<MergeMark> marksOf(SongMerge merge) {
  try {
    return [
      for (final m in jsonDecode(merge.marksJson) as List)
        ?MergeMark.fromJson(m),
    ];
  } catch (_) {
    return const [];
  }
}

/// Songs with places to look at, by title.
final songsToReviewProvider = Provider<List<(Song, SongMerge)>>((ref) {
  final merges = ref.watch(songMergesProvider).value ?? const {};
  final songs = ref.watch(songsStreamProvider).value ?? const [];
  return [
    for (final s in songs)
      if (merges[s.id] case final m? when m.state == JoinState.review.name)
        (s, m),
  ]..sort((a, b) =>
      a.$1.title.toLowerCase().compareTo(b.$1.title.toLowerCase()));
});

/// The notes with everything that is known: joined with the text where that
/// was done, moved into the key that is played. Null = the song has no notes.
final combinedScoreProvider =
    Provider.family<AsyncValue<SongScore?>, SongRequest>((ref, r) {
  final view = ref.watch(songVersionViewProvider(r)).value;
  final merge = ref.watch(songMergeProvider(r.songId));
  final own = (view?.version?.scoreDoc ?? '').isNotEmpty;
  if (view == null || own) return ref.watch(songRequestScoreProvider(r));
  final versions = ref.watch(songVersionsProvider(r.songId)).value;
  final doc = (versions?.where((v) => v.id == merge?.versionId).firstOrNull ??
          joinedForGroup(versions ?? const [], ref.watch(currentGroupProvider)))
      ?.scoreDoc;
  if (doc == null || doc.isEmpty) return ref.watch(songRequestScoreProvider(r));
  try {
    return AsyncData(transposeScore(decodeSongScore(doc), view.scoreTranspose));
  } catch (e, st) {
    talker.handle(e, st, 'Joined notes unreadable');
    return ref.watch(songRequestScoreProvider(r));
  }
});

/// The joined notes a group got from its leaders: of [group] if it has some,
/// else of any group of the person. Used when they did not join it themselves.
SongVersion? joinedForGroup(List<SongVersion> versions, String? group) {
  final all = [
    for (final v in versions)
      if (v.joined && v.workspaceId != null && (v.scoreDoc ?? '').isNotEmpty) v,
  ];
  return all.where((v) => v.workspaceId == group).firstOrNull ??
      all.firstOrNull;
}

/// The groups the person may give joined notes of a song to: those that see it,
/// where they may make versions and change the one that is there.
final joinedTargetsProvider = Provider.family<List<Workspace>, String>((ref, id) {
  final song = ref.watch(originalSongProvider(id)).value;
  if (song == null || song.serverId == null) return const [];
  final versions = ref.watch(songVersionsProvider(id)).value ?? const [];
  return [
    for (final g in ref.watch(songGroupsProvider(song)).value ?? const [])
      if (mayCreateVersion(
              g, ref.watch(organizationProvider(g.organizationId))) &&
          versions.where((v) => v.workspaceId == g.id && v.joined).every(
              (v) => ref.watch(versionRightsProvider(v)).edit))
        g,
  ];
});

/// Whether the song has joined notes, own ones or those of a group.
final songJoinedProvider = Provider.family<bool, String>((ref, id) =>
    ref.watch(songMergeProvider(id))?.versionId != null ||
    joinedForGroup(ref.watch(songVersionsProvider(id)).value ?? const [], null) !=
        null);

/// What a score has to show.
@immutable
class ScoreContents {
  ScoreContents(SongScore score)
      : chords = hasHarmonies(score),
        tab = canTab(score),
        sung = {
          for (final p in score.parts)
            if (p.measures.any((m) =>
                m.voices.any((v) => v.events.any((e) => e.lyrics.isNotEmpty))))
              p.id,
        };

  final bool chords;

  /// Frets of its own, or notes to find them for.
  final bool tab;

  /// The parts that have text.
  final Set<String> sung;
}
