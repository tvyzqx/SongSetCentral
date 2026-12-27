// The private library between two devices of one person, with a real server.
// Above all: nothing gets lost on a device, whatever happens to the server.
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/sync/private_library.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/editions.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';

import 'zentrale.dart';

final _mp3 = Uint8List.fromList([
  for (var i = 0; i < 40; i++) ...[0xff, 0xfb, 0x90, 0x64, ...List.filled(413, i)],
]);

void main() {
  test('the list of editions of two devices', () {
    Map<String, Object?> e(String song, {bool apart = false}) =>
        Edition(server: 's', song: song, together: !apart).toJson();
    expect(joinEditions([e('a')], [e('b')], null), [e('b'), e('a')]);
    expect(joinEditions([e('a')], [e('a'), e('b')], [e('a'), e('b')]), [e('a')]);
    expect(joinEditions([e('a'), e('b')], [], [e('a')]), [e('b')]);
    expect(joinEditions([e('a', apart: true)], [e('a')], [e('a')]),
        [e('a', apart: true)]);
    expect(joinEditions([e('a')], [e('a', apart: true)], [e('a')]),
        [e('a', apart: true)]);
  });

  if (skipReason case final reason?) {
    test('sync', () {}, skip: reason);
    return;
  }
  late Zentrale z;
  var n = 0;
  setUp(() async {
    z = await Zentrale.start();
    await z.admin('POST', '/api/ssc/operator/private-libraries', {'mode': 'on'});
  });
  tearDown(() => z.stop());

  /// A person with [count] devices signed in.
  Future<List<(Device, String)>> person(int count) async {
    final email = 'ich${++n}@example.test';
    final first = Device();
    final all = [(first, await first.signUp(z, 'Ich', email: email))];
    for (var i = 1; i < count; i++) {
      final d = Device();
      all.add((d, await d.signIn(z, email)));
    }
    return all;
  }

  Future<void> start(Device d, String id) async {
    await (await d.api(id)).startPrivateLibrary();
    await d.repo.useLibrary(id, on: true);
    final r = await d.sync(id);
    expect((r.ok, r.waiting, r.conflicts), (true, 0, 0), reason: '$r');
  }

  Future<Song> song(Device d, String title) async => (await d.allSongs())
      .singleWhere((s) => s.title == title && !s.deleted);

  /// Everything a library can hold. Returns the bytes of the recording.
  Future<(Uint8List, Uint8List)> fill(Device d) async {
    final score = await File('test/data/choral.musicxml').readAsBytes();
    final audio = _mp3;
    final a = await d.songs.createSong(title: 'Lied', bodyChordPro: '[C]Hallo');
    await d.songs.setOriginalScore(a, score, fileName: 'lied.musicxml');
    await d.songs.saveSongScore(a, MusicXmlScoreImport.fromBytes(score)!);
    final v = await d.songs.createVersion(
        songId: a, name: 'Tief', bodyChordPro: '[A]Hallo');
    await d.songs.updateVersion(v, const SongVersionsCompanion(capo: Value(2)));
    await d.songs.addFile(a, kind: 'audio', title: 'probe.mp3', bytes: audio);
    await d.songs.addFile(a, kind: 'link', title: 'Video', bytes: null, remoteUrl: 'https://example.org/v');
    await d.songs.createSong(title: 'Zweites');
    final set = await d.sets.createSetlist(name: 'Abend');
    await d.sets.addSong(set, a);
    return (score, audio);
  }

  /// That [d] has all of it.
  Future<void> complete(Device d, (Uint8List, Uint8List) files,
      {String text = '[C]Hallo'}) async {
    final s = await song(d, 'Lied');
    expect(s.bodyChordPro, text);
    expect(s.isPersonal, isTrue);
    expect(s.scoreDoc, isNotNull);
    await song(d, 'Zweites');
    final versions = await d.songs.getVersions(s.id);
    final own = versions.singleWhere((v) => !v.inSet);
    expect((own.name, own.capo, own.isDefault), ('Tief', 2, false));
    // An own version is there to choose, it does not replace the song.
    expect(chooseVersion(s, versions), isNull);
    final rows = await (d.db.select(d.db.songAttachments)
          ..where((t) => t.songId.equals(s.id)))
        .get();
    expect([for (final a in rows) (a.kind, a.syncError)]..sort((a, b) => a.$1.compareTo(b.$1)),
        [('audio', null), ('link', null), ('score', null)]);
    Future<Uint8List?> bytes(String kind) async => d.files
        .read(rows.singleWhere((a) => a.kind == kind).fileKey!);
    expect(await bytes('score'), files.$1);
    expect(await bytes('audio'), files.$2);
    expect(rows.singleWhere((a) => a.kind == 'link').remoteUrl,
        'https://example.org/v');
    final set = (await d.db.select(d.db.setlists).get()).single;
    expect((set.name, set.isPersonal), ('Abend', true));
    final item = (await d.sets.items(set.id)).single;
    expect(item.songId, s.id);
    expect((await d.songs.getVersion(item.versionId!))?.inSet, isTrue);
  }

  /// Nothing refers to the server any more, and its files may go.
  Future<void> local(Device d, String id, (Uint8List, Uint8List) files,
      {String text = '[C]Hallo'}) async {
    await d.files.deleteSpace(id);
    await complete(d, files, text: text);
    for (final s in await d.allSongs()) {
      expect((s.serverId, s.inLibrary), (null, false));
    }
    for (final v in await d.allVersions()) {
      expect((v.serverId, v.workspaceId), (null, null));
    }
    expect((await d.db.select(d.db.setlists).get()).single.workspaceId, 'local');
  }

  test('nothing leaves the device before the person says so', () async {
    final [(d, id), (e, other)] = await person(2);
    await fill(d);
    await d.sync(id);
    await (await d.api(id)).startPrivateLibrary();
    await d.sync(id);
    expect((await song(d, 'Lied')).serverId, isNull);
    await e.sync(other);
    expect(await e.allSongs(), isEmpty);
  });

  test('all of it on the other device, changes both ways, deleting', () async {
    final [(d, id), (e, other)] = await person(2);
    final files = await fill(d);
    await start(d, id);
    await complete(d, files);
    expect((await e.sync(other)).ok, isTrue);
    await complete(e, files);
    // Quiet afterwards.
    final again = await d.sync(id);
    expect((again.sent, again.waiting), (0, 0));

    await e.songs.updateSong(
        (await song(e, 'Lied')).id, textPatch('[C]Hallo zusammen'));
    await e.songs.createSong(title: 'Vom Tablet');
    await e.repo.useLibrary(other, on: true);
    await e.sync(other);
    await d.sync(id);
    await complete(d, files, text: '[C]Hallo zusammen');
    await song(d, 'Vom Tablet');

    await d.songs.deleteSong((await song(d, 'Zweites')).id);
    await d.sync(id);
    await e.sync(other);
    expect([for (final s in await e.allSongs()) s.title], isNot(contains('Zweites')));
  });

  test('both changed the same text offline: a conflict, nothing silent',
      () async {
    final [(d, id), (e, other)] = await person(2);
    await fill(d);
    await start(d, id);
    await e.sync(other);
    await d.songs.updateSong((await song(d, 'Lied')).id, textPatch('[C]Eins'));
    await e.songs.updateSong((await song(e, 'Lied')).id, textPatch('[C]Zwei'));
    await d.sync(id);
    expect((await e.sync(other)).conflicts, greaterThan(0));
    final s = await song(e, 'Lied');
    expect(s.bodyChordPro, '[C]Zwei');
    expect(s.conflictJson, contains('Eins'));
  });

  test('30 days: received still, not sent; then all stays on both', () async {
    final [(d, id), (e, other)] = await person(2);
    final files = await fill(d);
    await start(d, id);
    await z.admin('POST', '/api/ssc/operator/private-libraries', {'mode': 'off'});
    // A device that comes late still gets everything.
    expect((await e.sync(other)).ok, isTrue);
    await complete(e, files);
    await d.songs.updateSong((await song(d, 'Lied')).id, textPatch('[C]Neu'));
    await d.songs.createSong(title: 'Danach');
    final r = await d.sync(id);
    expect((r.ok, r.sent), (true, 0));
    expect(await d.notices(), isEmpty);
    expect((await song(d, 'Lied')).bodyChordPro, '[C]Neu');
    expect((await song(d, 'Danach')).serverId, isNull);
    // Allowed again: it goes on as if nothing had been.
    await z.admin('POST', '/api/ssc/operator/private-libraries', {'mode': 'on'});
    await d.sync(id);
    await e.sync(other);
    expect((await song(e, 'Lied')).bodyChordPro, '[C]Neu');
    await song(e, 'Danach');

    await z.admin('POST', '/api/ssc/operator/private-libraries',
        {'mode': 'off', 'delete_now': true, 'confirm': 'delete'});
    for (final (device, server) in [(d, id), (e, other)]) {
      final r = await device.sync(server);
      expect((r.ok, r.waiting), (true, 0));
      expect(await device.notices(), isEmpty);
      await local(device, server, files, text: '[C]Neu');
      expect((await device.repo.server(server))!.libraryHere, isFalse);
    }
  });

  test('turning it off, removing the server, deleting the account', () async {
    for (final how in ['off', 'remove', 'account']) {
      final [(d, id), (e, other)] = await person(2);
      final files = await fill(d);
      await start(d, id);
      await e.sync(other);
      switch (how) {
        case 'off':
          await (await d.api(id)).deletePrivateLibrary();
        case 'remove':
          await e.repo.remove(other);
        case _:
          await (await e.api(other)).deleteAccount('passwort-123');
          await e.repo.accountDeleted(other);
      }
      if (how == 'off') await e.sync(other);
      await local(e, other, files);
    }
  });

  test('a set with a song of a group keeps how it is played here', () async {
    final v = await Verein.found(z);
    await v.song('Vom Chor', text: '[C]La');
    final email = 'bert${++n}@example.test';
    final bert = Device();
    final id = await bert.signUp(z, 'Bert', email: email);
    final user = bert.sessions.sessions[id]!.userId;
    await z.admin('POST', '/api/collections/org_memberships/records',
        {'user': user, 'organization': v.orgId, 'role': 'member'});
    await z.admin('POST', '/api/collections/memberships/records',
        {'user': user, 'band': v.a, 'role': 'member'});
    await bert.sync(id);
    final chor = await song(bert, 'Vom Chor');
    final mine = await bert.songs.createSong(title: 'Meins');
    final set = await bert.sets.createSetlist(name: 'Gemischt');
    await bert.sets.addSong(set, chor.id);
    await bert.sets.addSong(set, mine);
    final version = (await bert.sets.items(set)).first.versionId!;
    await bert.songs.updateVersion(
        version, const SongVersionsCompanion(bodyChordPro: Value('[D]La la')));
    await start(bert, id);
    final phone = Device();
    final other = await phone.signIn(z, email);
    await phone.sync(other);
    final there = (await phone.db.select(phone.db.setlists).get()).single;
    expect([for (final i in await phone.sets.items(there.id)) i.songId != null],
        [true, true]);
    await phone.sets.renameSetlist(there.id, 'Anders');
    await phone.sets.addBreak(there.id, kind: 'pause', label: 'Pause');
    await phone.sync(other);
    await bert.sync(id);
    final items = await bert.sets.items(set);
    expect(items, hasLength(3));
    expect(items.first.versionId, version);
    expect((await bert.songs.getVersion(version))!.bodyChordPro, '[D]La la');
    // The group's song was never touched.
    await v.anna.sync(v.annaId);
    expect(await v.anna.songs.getVersions((await v.anna.allSongs()).single.id),
        isEmpty);
  });
}
