import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_export_musicxml.dart';
import 'package:songsetcentral/features/songs/data/song_io.dart';

/// Exports a [SongScore] to an interchange `.musicxml` file (openable in
/// MuseScore / Finale / Sibelius / Dorico) and opens the system share sheet.
/// [visibleParts] honours the current part selection ("export just my part").
Future<void> shareSongScoreMusicXml(
  SongScore score, {
  required String title,
  Set<String>? visibleParts,
}) async {
  final xml = exportSongScoreToMusicXml(score, visibleParts: visibleParts);
  final dir = await getTemporaryDirectory();
  final file = File(p.join(dir.path, '${fileStemFor(title)}.musicxml'));
  await file.writeAsString(xml);
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path)], subject: title),
  );
}
