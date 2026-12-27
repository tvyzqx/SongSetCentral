import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/same_song.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';

void main() {
  test('the same song by title and artist', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final songs = SongRepository(db);
    Future<Song> song(String title, [String? artist]) async {
      final id = await songs.createSong(title: title);
      await (db.update(db.songs)..where((s) => s.id.equals(id)))
          .write(SongsCompanion(artist: Value(artist)));
      return (await songs.getSong(id))!;
    }

    final a = await song('Oh! Susanna', 'Stephen Foster');
    expect(sameSong(a, await song('  oh susanna ', 'stephen foster')), isTrue);
    expect(sameSong(a, await song('Oh Susanna')), isTrue);
    expect(sameSong(a, await song('Oh Susanna', 'Die Anderen')), isFalse);
    expect(sameSong(a, await song('Oh Susanne', 'Stephen Foster')), isFalse);
    expect(sameSong(await song('!'), await song('?')), isFalse);
    expect(sameSong(await song('Schön'), await song('Schon')), isFalse);
    expect(sameSong(await song('さくら'), await song('さくら')), isTrue);
  });
}
