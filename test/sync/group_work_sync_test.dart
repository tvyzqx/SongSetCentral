// Board, recordings, marks for all, lineup, timetable and joined notes with a
// real server and simulated devices. With SSC_SERVER_DIR of an earlier server
// it shows that everything stays on the device there.
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/sync/sync_engine.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/events/data/events_repository.dart';
import 'package:songsetcentral/features/groups/data/board.dart';
import 'package:songsetcentral/features/groups/data/cast.dart';
import 'package:songsetcentral/features/rehearsals/data/rehearsal_repository.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/syllable_store.dart';

import '../support/abc.dart';
import '../support/hyphen.dart';
import '../support/merge_measure.dart';
import 'zentrale.dart';

bool get _hasGroupWork =>
    File('$serverDir/server/pb_migrations/1800600000_group_work.js')
        .existsSync();

final _mp3 = Uint8List.fromList([
  for (var i = 0; i < 40; i++) ...[0xff, 0xfb, 0x90, 0x64, ...List.filled(413, i)],
]);

void main() {
  if (skipReason case final reason?) {
    test('sync', () {}, skip: reason);
    return;
  }
  late Zentrale z;
  late Verein v;
  late Device bert;
  late String bertId, group, hisGroup;
  setUpAll(() async => z = await Zentrale.start());
  tearDownAll(() => z.stop());

  setUp(() async {
    v = await Verein.found(z);
    (bert, bertId) = await v.join('Bert', groups: [v.a]);
    await v.anna.sync(v.annaId);
    group = (await v.anna.group('A')).id;
    hisGroup = (await bert.group('A')).id;
  });

  Future<void> both() async {
    for (final r in [
      await v.anna.sync(v.annaId),
      await bert.sync(bertId),
      await v.anna.sync(v.annaId),
    ]) {
      expect(r.ok, isTrue, reason: '$r');
    }
  }

  Future<void> nothingWaits() async {
    expect(await pendingNames(v.anna.db, v.annaId), isEmpty);
    expect(await pendingNames(bert.db, bertId), isEmpty);
  }

  Future<List<SongAttachment>> media(Device d) async => [
        for (final a in await d.db.select(d.db.songAttachments).get())
          if (const {'audio', 'link'}.contains(a.kind)) a,
      ];

  Future<void> addAudio(Device d, String song, [String title = 'Probe.mp3']) =>
      d.songs.addFile(song, kind: 'audio', title: title, bytes: _mp3);

  if (!_hasGroupWork) {
    test('an earlier server: everything stays here and nothing is lost',
        () async {
      await BoardRepository(v.anna.db).write(group, title: 'Hallo');
      final event = await EventsRepository(v.anna.db).createEvent(
          title: 'Fest', startsAt: DateTime(2027, 5), workspaceId: group);
      await CastRepository(v.anna.db)
          .saveEvent(event, [CastEntry.of(name: 'Gast', part: 'Oboe')]);
      final song = await v.song('Lied');
      await addAudio(v.anna, song);
      await v.anna.songs.giveMedia((await media(v.anna)).single.id, group);
      for (var i = 0; i < 3; i++) {
        expect((await v.anna.sync(v.annaId)).ok, isTrue);
      }
      expect((await bert.sync(bertId)).ok, isTrue);
      final e = await v.anna.db.select(v.anna.db.events).getSingle();
      expect(CastEntry.decode(e.castJson).single.part, 'Oboe');
      expect((e.dirty, e.conflictJson), (false, null));
      expect((await media(v.anna)).single.fileKey, isNotNull);
      expect(await v.anna.db.select(v.anna.db.posts).get(), hasLength(1));
      expect((await v.anna.db.select(v.anna.db.servers).getSingle()).features, '');
      // Someone changes the date there: what only this device knows stays.
      final api = await v.anna.api(v.annaId);
      await api.update('events', e.remoteId!,
          {'title': 'Neu', 'revision': e.revision});
      await v.anna.sync(v.annaId);
      final after = await v.anna.db.select(v.anna.db.events).getSingle();
      expect(after.title, 'Neu');
      expect(CastEntry.decode(after.castJson).single.part, 'Oboe');
    });
    return;
  }

  group_('board', () {
    test('leaders write, everyone reads and says so', () async {
      final id = await BoardRepository(v.anna.db)
          .write(group, title: 'Probe fällt aus', body: 'Montag', pinned: true);
      await both();
      final his = (await BoardRepository(bert.db).watch(hisGroup).first).single;
      expect((his.post.title, his.post.body, his.post.pinned, his.read),
          ('Probe fällt aus', 'Montag', true, false));
      expect(his.author, startsWith('Anna'));
      await BoardRepository(bert.db).markRead(his.post);
      await BoardRepository(bert.db).markRead(his.post);
      await both();
      final hers = (await BoardRepository(v.anna.db).watch(group).first).single;
      expect(hers.readers.single, startsWith('Bert'));
      expect(hers.open, isEmpty);
      await nothingWaits();
      await BoardRepository(v.anna.db).delete(id);
      await both();
      expect(await BoardRepository(bert.db).watch(hisGroup).first, isEmpty);
      expect(await bert.db.select(bert.db.postReads).get(), isEmpty);
    });

    test('what a member writes past the app comes back as a message',
        () async {
      await BoardRepository(bert.db).write(hisGroup, title: 'Meins', body: 'x');
      await both();
      expect(await bert.notices(), ['postNotSent']);
      expect(await bert.db.select(bert.db.posts).get(), isEmpty);
      expect(await v.anna.db.select(v.anna.db.posts).get(), isEmpty);
    });
  });

  group_('recordings and links', () {
    late String song;
    setUp(() async => song = await v.song('Lied'));

    test('reach the group byte for byte, with progress', () async {
      await both();
      final his = (await bert.allSongs()).single;
      await addAudio(bert, his.id);
      await bert.songs.addAttachment(
          songId: his.id, kind: 'link', title: 'Video', remoteUrl: 'https://example.org/v');
      await both();
      expect(await media(v.anna), isEmpty, reason: 'not given yet');
      for (final a in await media(bert)) {
        await bert.songs.giveMedia(a.id, hisGroup);
      }
      final parts = <double?>[];
      await SyncEngine(bert.db, bert.files, await bert.api(bertId), bertId,
          onTransfer: (_, p) => parts.add(p)).run();
      expect(parts, contains(1.0));
      expect(parts.last, isNull);
      await both();
      final hers = await media(v.anna);
      final audio = hers.firstWhere((a) => a.kind == 'audio');
      expect(await v.anna.files.read(audio.fileKey!), _mp3);
      expect((audio.title, audio.workspaceId), ('Probe.mp3', group));
      expect(hers.firstWhere((a) => a.kind == 'link').remoteUrl,
          'https://example.org/v');
      await nothingWaits();
      // The leader removes it; Bert takes back what he gave.
      await v.anna.songs.deleteAttachment(audio.id);
      await both();
      expect((await media(bert)).single.kind, 'link');
      await bert.songs.takeMediaBack((await media(bert)).single.id);
      await both();
      expect(await media(v.anna), isEmpty);
      expect((await media(bert)).single.workspaceId, isNull);
    });

    test('older ones come with a song that is shared later', () async {
      final other = await v.song('Zweites', groups: ['B']);
      await addAudio(v.anna, other);
      final b = await v.anna.group('B');
      await v.anna.songs.giveMedia((await media(v.anna)).single.id, b.id);
      await v.anna.sync(v.annaId);
      await bert.sync(bertId);
      final (carla, carlaId) = await v.join('Carla', groups: [v.b]);
      expect(await media(carla), hasLength(1));
      expect(await media(bert), isEmpty);
      // Not shared with B any more: the recording goes with the song.
      await v.share(other, groups: ['A']);
      await carla.sync(carlaId);
      expect(await media(carla), isEmpty);
      await v.share(other, groups: ['A', 'B']);
      await carla.sync(carlaId);
      expect(await media(carla), hasLength(1));
      expect(await carla.files.read((await media(carla)).single.fileKey!), _mp3);
    });

    test('own recordings outlive a song that is withdrawn for a while',
        () async {
      await both();
      final his = (await bert.allSongs()).single;
      await addAudio(bert, his.id, 'nur meine.mp3');
      await both();
      await v.share(song, groups: ['B']);
      await bert.sync(bertId);
      expect(await bert.allSongs(), isEmpty);
      await v.share(song, groups: ['A']);
      await bert.sync(bertId);
      final again = (await bert.allSongs()).single;
      expect((await bert.songs.watchAttachments(again.id).first).single.title,
          'nur meine.mp3');
    });

    test('what the server refuses stays the person’s own, with the reason',
        () async {
      await both();
      final his = (await bert.allSongs()).single;
      await bert.songs.addFile(his.id,
          kind: 'audio', title: 'x.mp3', bytes: Uint8List.fromList('kein Ton'.codeUnits));
      final a = (await media(bert)).single;
      await bert.songs.giveMedia(a.id, hisGroup);
      await bert.sync(bertId);
      final after = (await media(bert)).single;
      expect((after.workspaceId, after.syncError),
          (null, 'validation_invalid_mime_type'));
      expect(await bert.files.read(after.fileKey!), isNotNull);
    });
  });

  test('marks of the leaders reach the group; own marks stay private',
      () async {
    final song = await v.song('Lied', groups: ['A']);
    await both();
    final his = (await bert.allSongs()).single;
    Future<void> draw(Device d, InkTarget t, double x) => d.db
        .into(d.db.inkLayers)
        .insertOnConflictUpdate(InkLayersCompanion.insert(
          id: t.id,
          songId: t.songId,
          workspaceId: Value(groupOfInk(t.id)),
          strokesJson: InkStroke.encode([
            InkStroke(anchor: 1, tool: InkTool.red, points: [x, 1]),
          ]),
          updatedAt: DateTime.now(),
          dirty: const Value(true),
        ));
    final hers = scoreInk(song, null, ['P1']);
    await draw(v.anna, groupInk(hers, group), 0.25);
    await draw(v.anna, hers, 0.5);
    await draw(bert, scoreInk(his.id, null, ['P1']), 0.75);
    expect(await inkWaiting(bert.db, his.serverId!), isTrue);
    await both();
    expect(await inkWaiting(bert.db, his.serverId!), isFalse);
    await both();
    Future<Map<String, double>> all(Device d) async => {
          for (final l in await d.db.select(d.db.inkLayers).get())
            (l.workspaceId == null ? 'own' : 'group'):
                InkStroke.decode(l.strokesJson).single.points.first,
        };
    expect(await all(v.anna), {'own': 0.5, 'group': 0.25});
    expect(await all(bert), {'own': 0.75, 'group': 0.25});
    expect(
        [for (final l in await bert.db.select(bert.db.inkLayers).get()) l.id],
        contains(groupInk(scoreInk(his.id, null, ['P1']), hisGroup).id));

    // Erased by the leader.
    await (v.anna.db.update(v.anna.db.inkLayers)
          ..where((t) => t.workspaceId.isNotNull()))
        .write(const InkLayersCompanion(
            strokesJson: Value('[]'), dirty: Value(true)));
    await both();
    expect(await all(bert), {'own': 0.75});

    // A member who draws there past the app gets the group's back.
    await draw(v.anna, groupInk(hers, group), 0.3);
    await both();
    await draw(bert, groupInk(scoreInk(his.id, null, ['P1']), hisGroup), 0.9);
    await both();
    expect(await all(bert), {'own': 0.75, 'group': 0.3});
    expect(await all(v.anna), {'own': 0.5, 'group': 0.3});
  });

  test('who plays what goes with date and set', () async {
    final me = v.anna.sessions.sessions[v.annaId]!.userId;
    final event = await EventsRepository(v.anna.db).createEvent(
        title: 'Fest', startsAt: DateTime(2027, 5), workspaceId: group);
    await CastRepository(v.anna.db).saveEvent(event, [
      CastEntry.of(user: me, part: 'Bass'),
      CastEntry.of(name: 'Gast', part: 'Oboe'),
    ]);
    final set = await SetlistRepository(v.anna.db)
        .createSetlist(name: 'Set', workspaceId: group);
    await CastRepository(v.anna.db)
        .saveSetlist(set, [CastEntry.of(user: me, part: 'Gesang')]);
    await both();
    final his = CastEntry.decode(
        (await bert.db.select(bert.db.events).getSingle()).castJson);
    expect([for (final c in his) (c.user, c.name, c.part)],
        [(me, '', 'Bass'), (null, 'Gast', 'Oboe')]);
    expect(
        CastEntry.decode((await bert.db.select(bert.db.setlists).getSingle())
                .castJson)
            .single
            .part,
        'Gesang');
    await nothingWaits();
    await CastRepository(v.anna.db).saveSetlist(set, const []);
    await both();
    expect((await bert.db.select(bert.db.setlists).getSingle()).castJson, isNull);
  });

  test('the timetable goes with the rehearsal', () async {
    final repo = RehearsalRepository(v.anna.db);
    final id = await repo.createRehearsal(title: 'Probe', workspaceId: group);
    final a = await repo.addTask(rehearsalId: id, title: 'Eins');
    final b = await repo.addTask(rehearsalId: id, title: 'Zwei');
    await repo.changePlan(
        id, (p) => p.copyWith(order: [b, a], minutes: {a: 10}, now: () => b));
    await both();
    final his = await bert.db.select(bert.db.rehearsals).getSingle();
    expect(his.planJson, contains('"now":"$b"'));
    expect([for (final t in await bert.db.select(bert.db.workspaceTasks).get()) t.id],
        containsAll([a, b]));
    await nothingWaits();
  });

  test('joined notes are given once and reach everyone', () async {
    final lied = loadSongs().firstWhere((s) => s.title == 'Oh! Susanna');
    final song = await v.song('Oh! Susanna');
    final joiner = SongJoiner(
        v.anna.db, v.anna.songs, () async => SyllableStore(hyphens, {}, (_) async {}));
    await v.anna.songs.saveSongScore(song, strip(lied.score, text: true));
    await v.anna.songs.keepOriginal(song, strip(lied.score, text: true));
    await v.anna.songs.updateSong(
        song, SongsCompanion(bodyChordPro: Value(writers.first.write(lied.score, 1))));
    await joiner.merge(song, versionName: 'Kombiniert');
    expect(await joiner.giveToGroup(song, group, versionName: 'Kombiniert'), isTrue);
    await both();
    final got = joinedForGroup(await bert.allVersions(), hisGroup)!;
    expect(got.isDefault, isFalse);
    expect(ScoreContentsOf(got.scoreDoc!), isTrue);
    // Given again after a correction: the same version, not a second one.
    expect(await joiner.giveToGroup(song, group, versionName: 'Kombiniert'), isTrue);
    await both();
    expect((await bert.allVersions()).where((x) => x.joined), hasLength(1));
    await nothingWaits();
  });
}

// ignore: non_constant_identifier_names
bool ScoreContentsOf(String doc) =>
    doc.contains('"harmonies"') && doc.contains('"lyrics"');

void group_(String name, void Function() body) => group(name, body);
