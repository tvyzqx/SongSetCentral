import 'package:songsetcentral/core/files/share_file.dart';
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
  await shareText(
    xml,
    name: '${fileStemFor(title)}.musicxml',
    mimeType: mimeTypeOf('x.musicxml'),
    subject: title,
  );
}
