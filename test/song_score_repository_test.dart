import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';

SongScore _score() => const SongScore(
      work: Work(title: 'Stored'),
      parts: [
        Part(
          id: 'g',
          name: 'Guitar',
          fretted: FrettedInfo(tuning: [64, 59, 55, 50, 45, 40], stringCount: 6),
          measures: [
            Measure(index: 0, voices: [
              Voice(events: [
                MusicEvent(
                  duration: NoteDuration(base: 'quarter'),
                  pitches: [Pitch(step: 'C', octave: 4)],
                  fretting: [FretPosition(string: 5, fret: 3)],
                ),
              ]),
            ]),
          ],
        ),
        Part(id: 'v', name: 'Voice', kind: PartKind.voice),
      ],
    );

void main() {
  late AppDatabase db;
  late SongRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SongRepository(db);
  });

  tearDown(() => db.close());

  test('saveSongScore persists the doc and round-trips on load', () async {
    final id = await repo.createSong(title: 'Stored');
    await repo.saveSongScore(id, _score());

    final loaded = await repo.loadSongScore(id);
    expect(loaded, isNotNull);
    expect(loaded!.toJson(), _score().toJson());

    final song = await repo.getSong(id);
    expect(song!.scoreFormatVersion, songScoreFormatVersion);
  });

  test('loadSongScore is null for a chord-only song', () async {
    final id = await repo.createSong(title: 'Chord only');
    expect(await repo.loadSongScore(id), isNull);
  });

  test('saveSongScore rebuilds the song_parts mirror', () async {
    final id = await repo.createSong(title: 'Stored');
    await repo.saveSongScore(id, _score());

    final parts = await repo.watchSongParts(id).first;
    expect(parts.map((p) => p.name), ['Guitar', 'Voice']);
    final guitar = parts.firstWhere((p) => p.name == 'Guitar');
    expect(guitar.kind, 'instrument');
    expect(guitar.tuning, '64,59,55,50,45,40');
    final voice = parts.firstWhere((p) => p.name == 'Voice');
    expect(voice.kind, 'voice');
  });

  test('re-saving replaces the mirror instead of duplicating', () async {
    final id = await repo.createSong(title: 'Stored');
    await repo.saveSongScore(id, _score());
    // Save a smaller score: only one part.
    await repo.saveSongScore(
        id, const SongScore(parts: [Part(id: 'g', name: 'Guitar')]));

    final parts = await repo.watchSongParts(id).first;
    expect(parts.map((p) => p.name), ['Guitar']);
  });
}
