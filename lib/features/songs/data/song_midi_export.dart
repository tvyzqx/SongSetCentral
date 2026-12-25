import 'package:songsetcentral/core/files/share_file.dart';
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

  await shareBytes(
    bytes,
    name: '${fileStemFor(song.title)}.mid',
    mimeType: 'audio/midi',
    subject: song.title,
  );
  return true;
}
