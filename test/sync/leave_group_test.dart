// Leaving a group with a real server: what stays as a copy, what goes.
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/leave_group.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';

import 'zentrale.dart';

void main() {
  if (skipReason case final reason?) {
    test('sync', () {}, skip: reason);
    return;
  }
  late Zentrale z;
  setUpAll(() async => z = await Zentrale.start());
  tearDownAll(() => z.stop());

  test('copies are complete, the rest goes, other groups are not touched',
      () async {
    final v = await Verein.found(z, kindB: 'band');
    final score = await File('test/data/choral.musicxml').readAsBytes();
    final ids = {
      for (final (title, groups) in [
        ('Behalten', ['A']),
        ('Gemerkt', ['A']),
        ('Weg', ['A']),
        ('Beide', ['A', 'B']),
      ])
        title: await v.song(title,
            groups: groups, score: title == 'Behalten' ? score : null),
    };
    final group = await v.anna.group('A');
    Future<void> version(String title, String name, int capo) async {
      final id = await v.anna.songs.createVersion(
          songId: ids[title]!,
          name: name,
          workspaceId: group.id,
          editPolicy: 'all',
          bodyChordPro: '[D]$name');
      await v.anna.songs
          .updateVersion(id, SongVersionsCompanion(capo: Value(capo)));
    }

    await version('Behalten', 'Tief', 2);
    await version('Gemerkt', 'Erste', 1);
    await version('Gemerkt', 'Zweite', 3);
    await version('Beide', 'Band', 4);
    expect((await v.anna.sync(v.annaId)).ok, isTrue);

    final (bert, id) = await v.join('Bert', groups: [v.a, v.b]);
    Future<Song> song(String title) async =>
        (await bert.allSongs()).singleWhere((s) => s.title == title);
    Future<List<SongVersion>> versions(String title) async =>
        bert.songs.getVersions((await song(title)).id);
    // His own things on a song of the group.
    final kept = await song('Behalten');
    final mine = await bert.songs
        .createVersion(songId: kept.id, name: 'Meins', bodyChordPro: '[E]Ich');
    final set = await bert.sets.createSetlist(name: 'Zuhause');
    await bert.sets.addSong(set, kept.id);

    final a = await bert.group('A');
    final leaver = GroupLeaver(bert.db, bert.files, bert.songs);
    final plan = await leaver.plan(a);
    expect([for (final s in plan.going) s.title],
        ['Behalten', 'Gemerkt', 'Weg']);
    expect([for (final s in plan.staying) s.title], ['Beide']);

    final second =
        (await versions('Gemerkt')).singleWhere((x) => x.name == 'Zweite');
    final band = (await versions('Beide')).single;
    await v.leave(bert, id, v.a);
    expect(await leaver.keep(kept, a), 0);
    await leaver.keep(await song('Gemerkt'), a, wanted: second.id);
    await leaver.keepVersion(await song('Beide'), a, wanted: band.id);
    expect((await bert.sync(id)).ok, isTrue);

    expect([for (final s in await bert.allSongs()) s.title]..sort(),
        ['Behalten', 'Beide', 'Gemerkt']);
    final now = await song('Behalten');
    expect((now.id, now.serverId, now.remoteId, now.scoreDoc),
        (kept.id, null, null, kept.scoreDoc));
    final shown = chooseVersion(now, await versions('Behalten'))!;
    expect((shown.name, shown.capo, shown.serverId, shown.workspaceId),
        ('Tief', 2, null, null));
    expect([for (final x in await versions('Behalten')) x.id], contains(mine));
    // The file is there, byte for byte, in the person's own space.
    final file = (await (bert.db.select(bert.db.songAttachments)
              ..where((t) => t.songId.equals(now.id)))
            .get())
        .single;
    expect((file.serverId, file.fileKey!.split('/').first), (null, 'local'));
    expect(await bert.files.read(file.fileKey!), score);
    // The own set still plays it.
    final item = (await bert.sets.items(set)).single;
    expect(item.songId, now.id);
    expect((await bert.songs.getVersion(item.versionId!))?.deleted, isFalse);

    final marked = await song('Gemerkt');
    expect(
        chooseVersion(marked, await versions('Gemerkt'))!.name, 'Zweite');
    final both = await versions('Beide');
    expect([for (final x in both) (x.name, x.serverId, x.capo)],
        [('Band', null, 4)]);
    expect((await song('Beide')).serverId, isNotNull);

    // Settled: nothing goes to the server, for the others all is as before.
    final again = await bert.sync(id);
    expect((again.sent, again.waiting, again.removed), (0, 0, 0));
    await v.anna.sync(v.annaId);
    expect((await v.anna.allSongs()).where((s) => !s.deleted).length, 4);

    // Back in the group: the group's song comes beside the copy.
    final api = await bert.api(id);
    await z.admin('POST', '/api/collections/memberships/records', {
      'user': api.session!.userId,
      'band': v.a,
      'role': 'member',
    }).catchError((Object _) async {
      final m = await api.list('memberships',
          filter: 'band = {:b}', params: {'b': v.a});
      return z.admin('PATCH',
          '/api/collections/memberships/records/${m.single['id']}',
          {'deleted': false});
    });
    await bert.sync(id);
    expect(
        (await bert.allSongs()).where((s) => s.title == 'Behalten').length, 2);
  });

  test('without a choice everything is as before: the songs go', () async {
    final v = await Verein.found(z);
    await v.song('Lied');
    final (bert, id) = await v.join('Bert', groups: [v.a]);
    expect(await bert.allSongs(), hasLength(1));
    await v.leave(bert, id, v.a);
    await bert.sync(id);
    expect(await bert.allSongs(), isEmpty);
  });
}
