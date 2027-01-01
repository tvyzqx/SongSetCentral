/// Routes a picked music file to the right `SongScore` importer (§5A): MusicXML
/// (`.musicxml`/`.xml`/`.mxl`), ABC (`.abc`) or Guitar Pro (`.gp`; legacy `.gp3/4/5`/`.gpx`
/// detected but not yet parsed). Pure so the dispatch is unit-testable;
/// `SongRepository.importSongScore` persists the result.
library;

import 'dart:typed_data';

import 'package:songsetcentral/core/music/abc_score.dart';
import 'package:songsetcentral/core/music/guitarpro.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/text_import.dart'
    show decodeSongText;

/// File extensions offered in the score-import picker.
const List<String> kScoreImportExtensions = [
  'musicxml', 'xml', 'mxl', // MusicXML
  'abc',
  'gp', 'gpx', 'gp5', 'gp4', 'gp3', // Guitar Pro
];

/// Parses [bytes] of a music file named [filename] into a [SongScore], or null
/// if no importer recognises it. Uses the extension as a hint, then falls back
/// to trying both importers (content sniffing).
SongScore? parseMusicScoreFile(Uint8List bytes, String filename) {
  final ext = _extension(filename);
  if (ext == 'abc') {
    final tunes = abcTunes(decodeSongText(bytes));
    return tunes.isEmpty ? null : readAbc(tunes.first)?.score;
  }
  if (_guitarProExts.contains(ext)) {
    return GuitarProImport.fromBytes(bytes) ?? MusicXmlScoreImport.fromBytes(bytes);
  }
  if (_musicXmlExts.contains(ext)) {
    return MusicXmlScoreImport.fromBytes(bytes) ?? GuitarProImport.fromBytes(bytes);
  }
  // Unknown extension: try Guitar Pro (a zip is cheap to reject) then MusicXML.
  return GuitarProImport.fromBytes(bytes) ?? MusicXmlScoreImport.fromBytes(bytes);
}

/// Whether [filename]'s extension is a Guitar Pro one the user might pick but we
/// can't yet parse (legacy binary / GP6 `.gpx`) — lets the UI show a precise
/// "deferred format" message instead of a generic failure.
bool isUnsupportedGuitarPro(Uint8List bytes, String filename) {
  final ext = _extension(filename);
  if (!_guitarProExts.contains(ext)) return false;
  final format = GuitarProImport.detectFormat(bytes);
  return format == GuitarProFormat.legacy || format == GuitarProFormat.gpx;
}

const _musicXmlExts = {'musicxml', 'xml', 'mxl'};
const _guitarProExts = {'gp', 'gpx', 'gp5', 'gp4', 'gp3'};

String _extension(String filename) {
  final dot = filename.lastIndexOf('.');
  if (dot < 0 || dot == filename.length - 1) return '';
  return filename.substring(dot + 1).toLowerCase();
}
