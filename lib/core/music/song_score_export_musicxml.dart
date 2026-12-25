/// `SongScore` → **MusicXML file** for other programs (MuseScore, Finale,
/// Sibelius, Dorico) and for the group. Everything the model holds is written,
/// so a file that comes back is the same score; what the import kept as MusicXML
/// is written again as it was.
///
/// Guitar Pro export was dropped (legal); this is the only score exporter.
library;

import 'musicxml_writer.dart';
import 'song_score.dart';

/// Serializes [score] to an interchange `score-partwise` MusicXML string.
/// [visibleParts] (ids) optionally restricts which parts are emitted; null = all.
String exportSongScoreToMusicXml(SongScore score, {Set<String>? visibleParts}) =>
    MusicXmlWriter(score, const MusicXmlOptions.file()).write([
      for (final (i, p) in score.parts.indexed)
        if (visibleParts == null || visibleParts.contains(p.id)) i,
    ]);
