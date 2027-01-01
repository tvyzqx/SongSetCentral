// Groups on this device: what is in them, what they show, and what happens to
// both when something is deleted, joined or goes into the private library.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/songs/data/library_merge.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer c;
  late LocalGroupRepository groups;
  late SongRepository songs;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    c = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      fileStoreProvider.overrideWithValue(MemoryFileStore()),
    ]);
    c.listen(filteredSongsProvider, (_, _) {});
    groups = c.read(localGroupRepositoryProvider);
    songs = c.read(songRepositoryProvider);
  });
  tearDown(() async {
    c.dispose();
    await db.close();
  });

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 60));

  Future<List<String>> shown(String? group) async {
    c.read(currentGroupProvider.notifier).state = group;
    await settle();
    return [
      for (final s in c.read(filteredSongsProvider).value ?? const <Song>[])
        s.title,
    ];
  }

  Future<Set<String>> groupsOf(String song) async => {
        for (final i in await db.select(db.localGroupItems).get())
          if (i.itemId == song) i.groupId,
      };

  test('one song in several groups, there only once', () async {
    final a = await songs.createSong(title: 'A');
    final b = await songs.createSong(title: 'B');
    final band = await groups.create('  Band ');
    final duo = await groups.create('Duo');
    await groups.add(band, LocalKind.song, [a, b]);
    await groups.add(duo, LocalKind.song, [a]);
    await groups.add(duo, LocalKind.song, [a]); // twice is once
    expect(await shown(null), ['A', 'B']);
    expect(await shown(band), ['A', 'B']);
    expect(await shown(duo), ['A']);
    c.listen(localGroupsOfProvider((LocalKind.song, a)), (_, _) {});
    await settle();
    expect([
      for (final g in c.read(localGroupsOfProvider((LocalKind.song, a)))) g.name,
    ], ['Band', 'Duo']);
    await groups.remove(duo, LocalKind.song, [a]);
    expect(await shown(duo), isEmpty);
    expect(await shown(band), ['A', 'B']);
  });

  test('the kinds do not get mixed up', () async {
    final band = await groups.create('Band');
    final a = await songs.createSong(title: 'A');
    await groups.add(band, LocalKind.set, [a]);
    expect(await shown(band), isEmpty);
    await groups.add(band, LocalKind.song, [a]);
    await groups.remove(band, LocalKind.set, [a]);
    expect(await shown(band), ['A']);
  });

  test('deleting a group leaves the songs; a deleted group takes nothing',
      () async {
    final a = await songs.createSong(title: 'A');
    final band = await groups.create('Band');
    await groups.add(band, LocalKind.song, [a]);
    await groups.delete(band);
    await groups.add(band, LocalKind.song, [a]);
    expect(await db.select(db.localGroupItems).get(), isEmpty);
    expect(await shown(null), ['A']);
  });

  test('a deleted song is gone from the group and back with it', () async {
    final a = await songs.createSong(title: 'A');
    final band = await groups.create('Band');
    await groups.add(band, LocalKind.song, [a]);
    await songs.deleteSong(a);
    expect(await shown(band), isEmpty);
    await songs.updateSong(a, const SongsCompanion(deleted: Value(false)));
    expect(await shown(band), ['A']);
  });

  test('the private library on and off changes nothing, a song of a server '
      'is not in it', () async {
    final a = await songs.createSong(title: 'A');
    final band = await groups.create('Band');
    await groups.add(band, LocalKind.song, [a]);
    await songs.updateSong(
        a,
        const SongsCompanion(
            serverId: Value('s'),
            remoteId: Value('r'),
            organizationId: Value('mine'),
            inLibrary: Value(true)));
    expect(await shown(band), ['A']);
    await songs.updateSong(a, const SongsCompanion(inLibrary: Value(false)));
    expect(await shown(band), isEmpty);
    await songs.updateSong(
        a,
        const SongsCompanion(
            serverId: Value(null),
            remoteId: Value(null),
            organizationId: Value(null)));
    expect(await shown(band), ['A']);
  });

  test('two songs become one: it is in the groups of both', () async {
    final here = await songs.createSong(title: 'A', bodyChordPro: '[C]hier');
    final there = await songs.createSong(title: 'A', bodyChordPro: '[C]dort');
    final band = await groups.create('Band');
    final duo = await groups.create('Duo');
    final both = await groups.create('Beide');
    await groups.add(band, LocalKind.song, [here]);
    await groups.add(duo, LocalKind.song, [there]);
    await groups.add(both, LocalKind.song, [here, there]);
    await mergeIntoLibrary(db, songs,
        here: (await songs.getSong(here))!,
        there: (await songs.getSong(there))!,
        versionName: 'Von hier');
    expect(await groupsOf(there), {band, duo, both});
    for (final g in [band, duo, both]) {
      expect(await shown(g), ['A']);
    }
  });

  test('a copy of a set is where the set is', () async {
    final band = await groups.create('Band');
    await groups.add(band, LocalKind.set, ['a']);
    await groups.addLike(LocalKind.set, from: 'a', to: 'b');
    expect(await groupsOf('b'), {band});
    expect(await groupsOf('a'), {band});
  });
}
