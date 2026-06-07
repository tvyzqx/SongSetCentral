import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/features/songs/data/library_backup.dart';

void main() {
  group('round-trip', () {
    test('encode then decode preserves song fields', () {
      const song = SongBackup(
        title: 'Wonderwall',
        artist: 'Oasis',
        composer: 'Noel Gallagher',
        songKey: 'F#m',
        bpm: 87,
        genre: 'Rock',
        difficulty: 3,
        durationSeconds: 258,
        bodyChordPro: '{title: Wonderwall}\n[Em7]Today is [G]gonna be',
        masteryLevel: 'learning',
        isFavorite: true,
      );
      final decoded = decodeLibraryBackup(encodeLibraryBackup([song]));

      expect(decoded.version, libraryBackupVersion);
      expect(decoded.songs, hasLength(1));
      final r = decoded.songs.single;
      expect(r.title, 'Wonderwall');
      expect(r.artist, 'Oasis');
      expect(r.composer, 'Noel Gallagher');
      expect(r.songKey, 'F#m');
      expect(r.bpm, 87);
      expect(r.genre, 'Rock');
      expect(r.difficulty, 3);
      expect(r.durationSeconds, 258);
      expect(r.bodyChordPro, contains('Today is'));
      expect(r.masteryLevel, 'learning');
      expect(r.isFavorite, isTrue);
    });

    test('optional fields stay null and defaults apply', () {
      const song = SongBackup(title: 'Untitled idea');
      final r = decodeLibraryBackup(encodeLibraryBackup([song])).songs.single;
      expect(r.artist, isNull);
      expect(r.bpm, isNull);
      expect(r.masteryLevel, 'new');
      expect(r.isFavorite, isFalse);
      expect(r.bodyChordPro, '');
    });
  });

  group('decode tolerance', () {
    test('rejects a file that is not a library backup', () {
      expect(() => decodeLibraryBackup('{"type":"something-else"}'),
          throwsFormatException);
      expect(() => decodeLibraryBackup('not json at all'),
          throwsFormatException);
    });

    test('skips untitled / non-map song entries but keeps valid ones', () {
      const src = '''
{"type":"library-backup","version":1,"songs":[
  {"title":"Keep me"},
  {"title":""},
  {"artist":"no title"},
  "garbage"
]}''';
      final decoded = decodeLibraryBackup(src);
      expect(decoded.songs.map((s) => s.title), ['Keep me']);
    });

    test('coerces numeric fields written as strings', () {
      const src =
          '{"type":"library-backup","version":1,"songs":[{"title":"x","bpm":"120","difficulty":4}]}';
      final r = decodeLibraryBackup(src).songs.single;
      expect(r.bpm, 120);
      expect(r.difficulty, 4);
    });
  });
}
