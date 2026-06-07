import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:songsetcentral/core/music/midi_export.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_io.dart';

/// Renders the song's chords to a chord-block Standard MIDI File and opens the
/// system share sheet. Returns false (sharing nothing) when the song has no
/// recognisable chords, so the caller can surface a hint.
Future<bool> shareSongMidi(Song song) async {
  final bytes = songChordProToMidi(
    song.bodyChordPro,
    bpm: song.bpm ?? 100,
    title: song.title,
  );
  if (bytes == null) return false;

  final dir = await getTemporaryDirectory();
  final file = File(p.join(dir.path, '${fileStemFor(song.title)}.mid'));
  await file.writeAsBytes(bytes);
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path)], subject: song.title),
  );
  return true;
}
