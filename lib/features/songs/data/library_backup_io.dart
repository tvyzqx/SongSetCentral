import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/library_backup.dart';

/// Maps a drift [Song] row to its portable [SongBackup].
SongBackup songToBackup(Song s) => SongBackup(
      title: s.title,
      artist: s.artist,
      composer: s.composer,
      lyricist: s.lyricist,
      copyright: s.copyright,
      language: s.language,
      songKey: s.songKey,
      bpm: s.bpm,
      genre: s.genre,
      difficulty: s.difficulty,
      durationSeconds: s.durationSeconds,
      bodyChordPro: s.bodyChordPro,
      masteryLevel: s.masteryLevel,
      isFavorite: s.isFavorite,
    );

/// Writes the whole library to a temp JSON file and opens the share sheet.
Future<void> shareLibraryBackup(List<Song> songs) async {
  final text = encodeLibraryBackup([for (final s in songs) songToBackup(s)]);
  final dir = await getTemporaryDirectory();
  final file = File(p.join(dir.path, 'songsetcentral-backup.json'));
  await file.writeAsString(text);
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path)], subject: 'SongSetCentral backup'),
  );
}
