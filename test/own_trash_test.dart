// The trash of this device: what is in it, what comes back, and that deleting
// for good takes everything of a thing and nothing of anything else.
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/library_merge.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/trash/own_trash.dart';

void main() {
  late AppDatabase db;
  late MemoryFileStore files;
  late ProviderContainer c;
  late SongRepository songs;
  late SetlistRepository sets;
  late OwnTrash trash;

  Future<void> start([Map<String, Object> prefs = const {}]) async {
    SharedPreferences.setMockInitialValues(prefs);
    db = AppDatabase(NativeDatabase.memory());
    files = MemoryFileStore();
    c = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      fileStoreProvider.overrideWithValue(files),
      sharedPreferencesInstanceProvider
          .overrideWithValue(await SharedPreferences.getInstance()),
    ]);
    songs = c.read(songRepositoryProvider);
    sets = c.read(setlistRepositoryProvider);
    trash = c.read(ownTrashProvider);
  }

  tearDown(() async {
    c.dispose();
    await db.close();
  });

  Future<List<String>> names() async =>
      [for (final i in await trash.items()) '${i.kind.name}:${i.name}']..sort();
  Future<void> deletedOn(String song, DateTime at) =>
      (db.update(db.songs)..where((t) => t.id.equals(song)))
          .write(SongsCompanion(updatedAt: Value(at)));
  Future<String> addPdf(String song, String title) async {
    await songs.addFile(song,
        kind: 'pdf', title: title, bytes: Uint8List.fromList(title.codeUnits));
    return (await songs.attachmentsForSongs([song]))
        .firstWhere((a) => a.title == title)
        .id;
  }

  test('songs, sets and files; not what a server has', () async {
    await start();
    final a = await songs.createSong(title: 'A');
    final b = await songs.createSong(title: 'B');
    await addPdf(a, 'mit.pdf');
    final single = await addPdf(b, 'einzeln.pdf');
    final there = await songs.createSong(title: 'Dort');
    await songs.updateSong(there, const SongsCompanion(serverId: Value('z')));
    final set = await sets.createSetlist(name: 'Fest');
    await songs.deleteSong(a);
    await songs.deleteSong(there);
    await songs.deleteAttachment(single);
    await sets.deleteSetlist(set);
    // The file of A goes and comes with A.
    expect(await names(), ['file:einzeln.pdf', 'set:Fest', 'song:A']);
    for (final i in await trash.items()) {
      await trash.restore(i);
    }
    expect(await names(), isEmpty);
    expect((await songs.getSong(a))!.deleted, isFalse);
    expect((await songs.attachmentsForSongs([b])).single.title, 'einzeln.pdf');
  });

  test('a file that was only replaced was not deleted by anybody', () async {
    await start();
    final a = await songs.createSong(title: 'A');
    final first = await addPdf(a, 'x.pdf');
    await songs.deleteAttachment(first);
    await addPdf(a, 'x.pdf');
    expect(await names(), isEmpty);
  });

  test('a set comes back with its order and the versions of its entries',
      () async {
    await start();
    final a = await songs.createSong(title: 'A');
    final b = await songs.createSong(title: 'B');
    final set = await sets.createSetlist(name: 'Fest');
    for (final s in [a, b, a]) {
      await sets.addSong(set, s);
    }
    final before = await sets.items(set);
    final version = await sets.ownVersion(before.first.id);
    await sets.removeItem(before[1].id);
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    await sets.deleteSetlist(set);
    await trash.restore((await trash.items()).single);
    final after = await sets.items(set);
    // What was taken out before stays out.
    expect([for (final i in after) i.id], [before[0].id, before[2].id]);
    expect(after.first.versionId, version);
    expect((await songs.getVersion(version!))!.deleted, isFalse);
  });

  test('for good: all of a song and its files, nothing of another', () async {
    await start();
    final a = await songs.createSong(title: 'A');
    final b = await songs.createSong(title: 'B');
    await addPdf(a, 'a.pdf');
    await addPdf(b, 'b.pdf');
    await songs.createVersion(songId: a, name: 'V');
    await songs.createVersion(songId: b, name: 'W');
    final set = await sets.createSetlist(name: 'Fest');
    await sets.addSong(set, a);
    await sets.addSong(set, b);
    expect(files.files, hasLength(2));
    await songs.deleteSong(a);
    await trash.purge(await trash.items());
    expect(await songs.getSong(a), isNull);
    // The version of its own and that of the set.
    expect(
        {for (final v in await db.select(db.songVersions).get()) v.songId}, {b});
    expect([for (final i in await sets.items(set)) i.songId], [b]);
    expect(files.files, hasLength(1));
    expect((await songs.attachmentsForSongs([b])).single.title, 'b.pdf');
    expect(await names(), isEmpty);
  });

  test('a file that something else still uses stays', () async {
    await start();
    final a = await songs.createSong(title: 'A');
    final b = await songs.createSong(title: 'B');
    await addPdf(a, 'a.pdf');
    final key = files.files.keys.single;
    await songs.addAttachment(
        songId: b, kind: 'pdf', title: 'b.pdf', fileKey: key);
    await songs.deleteSong(a);
    await trash.purge(await trash.items());
    expect(files.files.keys, [key]);
  });

  test('a song that became one of the private library is not in the trash',
      () async {
    await start();
    final here = await songs.createSong(title: 'A');
    final there = await songs.createSong(title: 'A');
    await songs.updateSong(there,
        const SongsCompanion(serverId: Value('z'), inLibrary: Value(true)));
    await mergeIntoLibrary(db, songs,
        here: (await songs.getSong(here))!,
        there: (await songs.getSong(there))!,
        versionName: 'V');
    expect((await songs.getSong(here))!.deleted, isTrue);
    expect(await names(), isEmpty);
  });

  test('30 days, and those of before begin with the first look', () async {
    await start();
    final a = await songs.createSong(title: 'Lange weg');
    await songs.deleteSong(a);
    await deletedOn(a, DateTime.now().subtract(const Duration(days: 400)));
    final settings = c.read(trashSettingsProvider.notifier);
    expect(c.read(trashSettingsProvider), 30);
    expect(await settings.clean(), 0);
    expect(await names(), ['song:Lange weg']);
    final end = settings.endOf((await trash.items()).single)!;
    expect(end.difference(DateTime.now()).inHours, closeTo(30 * 24, 1));
  });

  test('what is over goes, the rest stays; never means never', () async {
    final now = DateTime.now();
    await start({
      'trash_since':
          now.subtract(const Duration(days: 100)).millisecondsSinceEpoch,
    });
    for (final (title, days) in [('alt', 31), ('neu', 29)]) {
      final id = await songs.createSong(title: title);
      await songs.deleteSong(id);
      await deletedOn(id, now.subtract(Duration(days: days)));
    }
    final settings = c.read(trashSettingsProvider.notifier);
    await settings.choose(0);
    expect(await settings.clean(), 0);
    await settings.choose(30);
    expect(await settings.clean(), 1);
    expect(await names(), ['song:neu']);
  });
}
