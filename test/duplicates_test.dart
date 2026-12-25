import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer c;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    c = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      fileStoreProvider.overrideWithValue(MemoryFileStore()),
    ]);
  });
  tearDown(() async {
    c.dispose();
    await db.close();
  });

  ChosenFile file(String name, String text) =>
      ChosenFile(name: name, read: () async => utf8.encode(text));
  ImportQueue queue() => c.read(importQueueProvider.notifier);
  List<ImportJob> jobs() => c.read(importQueueProvider);
  Future<List<Song>> songs() => c.read(songRepositoryProvider).watchSongs().first;

  /// Adds files and waits until only questions are left.
  Future<({Future<void> all})> add(List<ChosenFile> files) async {
    final all = queue().add(files);
    for (var i = 0; i < 200; i++) {
      if (jobs().every((j) => j.finished || j.state == ImportState.asking)) break;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    return (all: all);
  }

  const one = '{title: Lied}\n[C]Eins';
  const two = '{title: Lied}\n[G]Zwei';

  test('a song that is there is asked about; the others go on', () async {
    await queue().add([file('a.cho', one)]);
    queue().clear();
    final done = await add([file('b.cho', two), file('c.cho', '{title: X}\n[C]x')]);
    expect(jobs().map((j) => j.state), [ImportState.asking, ImportState.done]);
    expect(jobs().first.sameFile, isFalse);
    await queue().decide(0, DuplicateChoice.skip, before: 'v');
    await done.all;
    expect(await songs(), hasLength(2));
  });

  test('the very same file is recognized under another name', () async {
    await queue().add([file('a.cho', one)]);
    queue().clear();
    final done = await add([file('kopie.cho', one)]);
    expect(jobs().single.sameFile, isTrue);
    await queue().decide(null, DuplicateChoice.keepBoth, before: 'v');
    await done.all;
    expect(await songs(), hasLength(2));
  });

  test('replacing keeps what was there as a version', () async {
    await queue().add([file('a.cho', one)]);
    queue().clear();
    final done = await add([file('b.cho', two)]);
    await queue().decide(0, DuplicateChoice.replace, before: 'Vorher');
    await done.all;
    final song = (await songs()).single;
    expect(song.bodyChordPro, two);
    final v = await c.read(songRepositoryProvider).getVersions(song.id);
    expect((v.single.name, v.single.bodyChordPro), ('Vorher', one));
  });
}
