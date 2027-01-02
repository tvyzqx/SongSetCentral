import 'package:drift/drift.dart';

import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/sync/editions_sync.dart';
import 'package:songsetcentral/core/sync/merge.dart';
import 'package:songsetcentral/core/sync/record_mapping.dart' show notOnServer;
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/songs/data/same_song.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/trash/own_trash.dart' show joinedAway;

/// Songs only this device has that are in the private library on [serverId]
/// already, each with the one there.
Future<List<(Song, Song)>> songsInBoth(AppDatabase db, String serverId) async {
  final songs = await (db.select(db.songs)
        ..where((t) => t.deleted.equals(false))
        ..orderBy([(t) => OrderingTerm(expression: t.title)]))
      .get();
  final there = [
    for (final s in songs)
      if (s.inLibrary && s.serverId == serverId) s,
  ];
  final taken = <String>{};
  return [
    for (final s in songs)
      if (s.serverId == null)
        if (there.where((t) => !taken.contains(t.id) && sameSong(s, t)).firstOrNull
            case final t?)
          if (taken.add(t.id)) (s, t),
  ];
}

/// Makes one song of the two. The one of the library stays as it is; what was
/// different [here] stays as the version [versionName], and everything that
/// hangs on it moves along: versions, sets, files, practice.
Future<void> mergeIntoLibrary(
  AppDatabase db,
  SongRepository songs, {
  required Song here,
  required Song there,
  required String versionName,
}) =>
    db.transaction(() async {
      final files = await songs.attachmentsForSongs([here.id]);
      final known = {
        for (final a in await songs.attachmentsForSongs([there.id]))
          (a.kind, a.sha256 ?? a.remoteUrl),
      };
      bool isThere(SongAttachment a) => known.contains((a.kind, a.sha256 ?? a.remoteUrl));
      final otherNotes = (here.scoreDoc ?? '').isNotEmpty &&
          here.scoreDoc != there.scoreDoc &&
          !files.any((a) => a.kind == 'score' && isThere(a));
      final other = changedFields(editionFields(here), editionFields(there));
      if (otherNotes ||
          other.keys.any(const {'chordpro', 'meta.key', 'meta.bpm'}.contains)) {
        final id = await songs.createVersion(
          songId: there.id,
          name: versionName,
          bodyChordPro: here.bodyChordPro,
          songKey: here.songKey,
          bpm: here.bpm,
        );
        final score = otherNotes ? decodeSongScore(here.scoreDoc!) : null;
        if (score != null) await songs.saveVersionScore(id, score);
      }
      for (final a in files) {
        // Other notes are in the version; a second original would replace the
        // one of the library.
        if (a.kind == 'score' || isThere(a)) continue;
        await (db.update(db.songAttachments)..where((t) => t.id.equals(a.id)))
            .write(SongAttachmentsCompanion(
          songId: Value(there.id),
          serverId: Value(there.serverId),
          remoteId: const Value(null),
          revision: const Value(notOnServer),
          dirty: const Value(true),
        ));
        await (db.update(db.inkLayers)
              ..where((t) => t.id.like('%pdf/${a.id}') | t.id.equals('page/${a.id}')))
            .write(InkLayersCompanion(songId: Value(there.id)));
      }
      if (!otherNotes) {
        // The same notes: what was drawn on them belongs on those there.
        await db.customUpdate(
          'UPDATE OR IGNORE ink_layers SET id = replace(id, ?, ?), song_id = ? '
          "WHERE song_id = ? AND id LIKE '%score/%'",
          variables: [
            for (final id in [here.id, there.id, there.id, here.id]) Variable(id),
          ],
          updates: {db.inkLayers},
          updateKind: UpdateKind.update,
        );
      }
      for (final (TableInfo table, String more) in [
        (db.songVersions, ''),
        (db.setlistItems, ', song_remote_id = NULL'),
        (db.songComments, ''),
        (db.practiceSessions, ''),
        (db.practicePlanItems, ''),
        (db.loopMarkers, ''),
        (db.workspaceTasks, ''),
        (db.songTags, ''),
        (db.songNotes, ''),
      ]) {
        // What the other one has already (a tag, a note) stays with the first.
        await db.customUpdate(
          'UPDATE OR IGNORE ${table.actualTableName} SET song_id = ?$more '
          'WHERE song_id = ?',
          variables: [Variable(there.id), Variable(here.id)],
          updates: {table},
          updateKind: UpdateKind.update,
        );
      }
      await copyLocalGroups(db, from: here.id, to: there.id);
      if (here.isFavorite && !there.isFavorite) {
        await songs.setFavorite(there.id, true);
      }
      await songs.deleteSong(here.id);
      // Nobody threw it away: it is not for the trash.
      await songs.updateSong(
          here.id, const SongsCompanion(syncError: Value(joinedAway)));
    });
