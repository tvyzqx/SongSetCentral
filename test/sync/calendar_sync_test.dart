// Dates, rehearsals, polls and pen marks with a real server and simulated
// devices. Runs against a server without a calendar, too (SSC_SERVER_DIR).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_engine.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/events/data/events_repository.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/groups/trash_screen.dart';
import 'package:songsetcentral/features/polls/data/availability_poll.dart';
import 'package:songsetcentral/features/polls/data/poll_repository.dart';
import 'package:songsetcentral/features/rehearsals/data/rehearsal_repository.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';

import 'zentrale.dart';

bool get _hasCalendar => File(
        '$serverDir/server/pb_migrations/1800500000_group_calendar.js')
    .existsSync();

void main() {
  if (skipReason case final reason?) {
    test('sync', () {}, skip: reason);
    return;
  }
  late Zentrale z;
  setUpAll(() async => z = await Zentrale.start());
  tearDownAll(() => z.stop());

  Future<List<Event>> events(Device d) =>
      EventsRepository(d.db).watchEvents().first;

  group('dates', () {
    late Verein v;
    late Device bert;
    late String bertId;
    late String group;

    setUp(() async {
      v = await Verein.found(z);
      await v.anna.sync(v.annaId);
      (bert, bertId) = await v.join('Bert', groups: [v.a]);
      await v.anna.sync(v.annaId);
      group = (await v.anna.group('A')).id;
    });

    Future<String> make() => EventsRepository(v.anna.db).createEvent(
        title: 'Sommerfest',
        startsAt: DateTime(2027, 6, 5, 18),
        workspaceId: group);

    Future<void> both() async {
      for (final r in [
        await v.anna.sync(v.annaId),
        await bert.sync(bertId),
        await v.anna.sync(v.annaId),
      ]) {
        expect(r.ok, isTrue, reason: '$r');
      }
    }

    test('a date reaches the group, replies come back with names', () async {
      final id = await make();
      await both();
      final his = (await events(bert)).single;
      expect((his.title, his.startsAt), ('Sommerfest', DateTime(2027, 6, 5, 18)));
      await ReplyRepository(bert.db)
          .reply(his.id, his.workspaceId, 'maybe', note: 'komme später');
      await ReplyRepository(v.anna.db).reply(id, group, 'yes');
      await both();
      await both();
      final all = await ReplyRepository(v.anna.db).watch(id, group).first;
      expect(all.mine!.status, 'yes');
      expect([for (final r in all.all) (r.name.split(' ').first, r.status, r.note)],
          containsAll([('Bert', 'maybe', 'komme später')]));
      await ReplyRepository(bert.db).reply(his.id, his.workspaceId, 'no');
      await both();
      expect((await ReplyRepository(v.anna.db).watch(id, group).first).count('no'), 1);
      expect(await pendingChanges(v.anna.db, v.annaId), 0);
      expect(await pendingChanges(bert.db, bertId), 0);
    });

    test('both change it: different fields join, the same one asks', () async {
      final (carla, carlaId) = await v.join('Carla', groups: [v.a], role: 'planner');
      final id = await make();
      await v.anna.sync(v.annaId);
      await carla.sync(carlaId);
      final hers = (await events(carla)).single;
      Future<void> set(Device d, String id, EventsCompanion c) =>
          (d.db.update(d.db.events)..where((t) => t.id.equals(id)))
              .write(c.copyWith(dirty: const Value(true)));
      await set(v.anna, id, const EventsCompanion(location: Value('Halle')));
      await set(carla, hers.id, const EventsCompanion(notes: Value('Kabel')));
      await v.anna.sync(v.annaId);
      await carla.sync(carlaId);
      await v.anna.sync(v.annaId);
      final joined = (await events(v.anna)).single;
      expect((joined.location, joined.notes), ('Halle', 'Kabel'));

      await set(v.anna, id, const EventsCompanion(title: Value('Eins')));
      await set(carla, hers.id, const EventsCompanion(title: Value('Zwei')));
      await v.anna.sync(v.annaId);
      expect((await carla.sync(carlaId)).conflicts, greaterThan(0));
      final open = (await events(carla)).single;
      expect((open.title, open.conflictJson), ('Zwei', '{"title":"Eins"}'));
      await carla.repo.resolveDate(PlainTable.events, hers.id, {'title'});
      await carla.sync(carlaId);
      expect((await events(carla)).single.title, 'Eins');
      expect(await pendingChanges(carla.db, carlaId), 0);
    });

    test('a member cannot change it; what they wrote stays theirs', () async {
      await make();
      await both();
      final his = (await events(bert)).single;
      await (bert.db.update(bert.db.events)..where((t) => t.id.equals(his.id)))
          .write(const EventsCompanion(
              title: Value('Meins'), dirty: Value(true)));
      await bert.sync(bertId);
      final after = await events(bert);
      expect({for (final e in after) (e.title, e.workspaceId == 'local')},
          {('Sommerfest', false), ('Meins', true)});
      expect(await bert.notices(), contains('dateKeptAsCopy'));
    });

    test('deleted for all, and back from the trash', () async {
      final id = await make();
      await ReplyRepository(v.anna.db).reply(id, group, 'yes');
      await both();
      await EventsRepository(v.anna.db).deleteEvent(id);
      await both();
      expect(await events(bert), isEmpty);
      expect(await events(v.anna), isEmpty);
      final api = await v.anna.api(v.annaId);
      final trash =
          await readTrash(api, await v.anna.group('A'), v.orgId);
      final entry = trash.firstWhere((e) => e.collection == 'events');
      expect(entry.name, 'Sommerfest');
      await api.update('events', entry.id,
          {'deleted': false, 'revision': entry.record['revision']});
      await both();
      expect((await events(bert)).single.title, 'Sommerfest');
      expect((await events(v.anna)).single.title, 'Sommerfest');
    });

    test('leaving the group takes the dates away', () async {
      await make();
      await both();
      await v.leave(bert, bertId, v.a);
      await bert.sync(bertId);
      expect(await events(bert), isEmpty);
    });

    test('a date of one device goes to the group once', () async {
      final repo = EventsRepository(v.anna.db);
      final id = await repo.createEvent(
          title: 'Privat', startsAt: DateTime(2027, 1, 1));
      await v.anna.sync(v.annaId);
      await bert.sync(bertId);
      expect(await events(bert), isEmpty);
      await repo.giveTo(id, group);
      await both();
      expect((await events(bert)).single.title, 'Privat');
    });

    test('rehearsals bring their songs and tasks', () async {
      final song = await v.song('Lied');
      await both();
      final repo = RehearsalRepository(v.anna.db);
      final id = await repo.createRehearsal(
          title: 'Probe', startsAt: DateTime(2027, 5, 1, 19), workspaceId: group);
      await repo.addSong(rehearsalId: id, songId: song, title: 'Lied');
      final task = await repo.addTask(rehearsalId: id, title: 'Stühle');
      await both();
      final other = RehearsalRepository(bert.db);
      final his = (await other.watchRehearsals().first).single;
      final tasks = await other.watchTasks(his.id).first;
      expect([for (final t in tasks) t.title], ['Lied', 'Stühle']);
      expect(tasks.first.songId, (await bert.allSongs()).single.id);
      await repo.setTaskStatus(task, 'done');
      await both();
      expect((await other.watchTasks(his.id).first).last.status, 'done');
      expect(await pendingChanges(v.anna.db, v.annaId), 0);
    });

    test('polls: everyone answers, closed ones stay as they are', () async {
      final repo = PollRepository(v.anna.db), other = PollRepository(bert.db);
      final at = DateTime(2027, 4, 1, 19);
      final id = await repo.createPoll(
          title: 'Wann?', options: [PollOption(id: 'a', at: at)], workspaceId: group);
      await both();
      final his = (await other.watchPolls().first).single;
      expect(decodePollOptions(his.optionsJson).single.at, at);
      await other.setMyVote(pollId: his.id, optionId: 'a', vote: pollYes);
      await repo.setMyVote(pollId: id, optionId: 'a', vote: pollNo);
      await both();
      await both();
      expect(await repo.watchResponses(id).first, hasLength(2));
      await repo.setClosed(id, true);
      await both();
      expect((await other.watchPolls().first).single.closed, isTrue);
      // An answer that comes too late does not wait forever.
      await other.setMyVote(pollId: his.id, optionId: 'a', vote: pollMaybe);
      await both();
      expect(await pendingChanges(bert.db, bertId), 0);
      final mine = (await other.watchResponses(his.id).first)
          .map((r) => decodeAnswers(r.answersJson)['a']);
      expect(mine.toSet(), {pollYes, pollNo});
    });

    test('a set knows its date and that it is a template', () async {
      final id = await make();
      final sets = SetlistRepository(v.anna.db);
      final set = await sets.createSetlist(
          name: 'Programm', workspaceId: group, eventId: id);
      await sets.setTemplate(set, true);
      await both();
      final his = (await SetlistRepository(bert.db).watchSetlists().first).single;
      expect(his.template, isTrue);
      expect(his.eventId, (await events(bert)).single.id);
      expect(await pendingChanges(v.anna.db, v.annaId), 0);
    });
  }, skip: _hasCalendar ? null : 'this server has no calendar');

  test('without a calendar on the server a date waits and nothing breaks',
      () async {
    final v = await Verein.found(z);
    await v.anna.sync(v.annaId);
    final group = (await v.anna.group('A')).id;
    await EventsRepository(v.anna.db).createEvent(
        title: 'Fest', startsAt: DateTime(2027), workspaceId: group);
    final set = await SetlistRepository(v.anna.db)
        .createSetlist(name: 'Set', workspaceId: group);
    await SetlistRepository(v.anna.db).setTemplate(set, true);
    final r = await v.anna.sync(v.annaId);
    expect(r.ok, isTrue, reason: '$r');
    expect(await events(v.anna), hasLength(1));
    expect(
        (await SetlistRepository(v.anna.db).watchSetlists().first)
            .single
            .template,
        isTrue);
  }, skip: _hasCalendar ? 'this server has a calendar' : null);

  group('pen marks', () {
    String stroke(int bar) => jsonEncode([
          {'a': bar, 'x': 0.5, 't': 'red', 'p': [0.0, 1.0, 2.0, 3.0]},
        ]);
    Future<void> draw(Device d, String song, String json, [String parts = 'P1']) =>
        d.db.into(d.db.inkLayers).insertOnConflictUpdate(InkLayersCompanion.insert(
              id: 'score/$song//$parts',
              songId: song,
              strokesJson: json,
              updatedAt: DateTime.now(),
              dirty: const Value(true),
            ));
    Future<List<int>> bars(Device d) async => [
          for (final l in await d.db.select(d.db.inkLayers).get())
            for (final s in InkStroke.decode(l.strokesJson)) s.anchor,
        ]..sort();

    test('come to the own devices and to nobody else', () async {
      final v = await Verein.found(z);
      final song = await v.song('Lied');
      await v.anna.sync(v.annaId);
      final (bert, bertId) = await v.join('Bert', groups: [v.a]);
      final email = (await v.anna.repo.server(v.annaId))!.userEmail!;
      final tablet = Device();
      final tabletId = await tablet.signIn(z, email);
      await tablet.sync(tabletId);
      final there = (await tablet.allSongs()).single.id;

      await draw(v.anna, song, stroke(1));
      await v.anna.sync(v.annaId);
      await tablet.sync(tabletId);
      await bert.sync(bertId);
      expect(await bars(tablet), [1]);
      expect(await bars(bert), isEmpty);

      // Both draw offline: both strokes stay.
      await draw(v.anna, song,
          jsonEncode([...jsonDecode(stroke(1)) as List, ...jsonDecode(stroke(2)) as List]));
      await draw(tablet, there,
          jsonEncode([...jsonDecode(stroke(1)) as List, ...jsonDecode(stroke(3)) as List]));
      for (var i = 0; i < 2; i++) {
        await v.anna.sync(v.annaId);
        await tablet.sync(tabletId);
      }
      expect(await bars(v.anna), [1, 2, 3]);
      expect(await bars(tablet), [1, 2, 3]);

      // Erased here, gone there.
      await draw(tablet, there, stroke(3));
      await tablet.sync(tabletId);
      await v.anna.sync(v.annaId);
      expect(await bars(v.anna), [3]);
      await draw(v.anna, song, '[]');
      await v.anna.sync(v.annaId);
      await tablet.sync(tabletId);
      expect(await bars(tablet), isEmpty);
      final api = await bert.api(bertId);
      expect(await api.list('annotations'), isEmpty);
    });

    test('stamps on a page come along, under a name old apps leave alone',
        () async {
      final v = await Verein.found(z);
      final song = await v.song('Lied');
      await v.anna.songs.addFile(song,
          kind: 'pdf',
          title: 'Lied.pdf',
          bytes: Uint8List.fromList(utf8.encode('%PDF-1.4 Lied')));
      final file = (await v.anna.songs.attachmentsOf(song)).single.id;
      await v.anna.sync(v.annaId);
      const line = InkStroke(anchor: 1, tool: InkTool.red, points: [0, 0, 1, 1]);
      final coda =
          InkStroke.at(0.5, 0.25, anchor: 1, tool: InkTool.blue, stamp: 'coda');
      await v.anna.db.into(v.anna.db.inkLayers).insert(InkLayersCompanion.insert(
            id: 'pdf/$file',
            songId: song,
            strokesJson: InkStroke.encode([line, coda]),
            updatedAt: DateTime.now(),
          ));
      await v.anna.sync(v.annaId);
      await v.anna.sync(v.annaId);
      expect(await pendingChanges(v.anna.db, v.annaId), 0);
      final tablet = Device();
      final id = await tablet.signIn(
          z, (await v.anna.repo.server(v.annaId))!.userEmail!);
      await tablet.sync(id);
      final layer = await tablet.db.select(tablet.db.inkLayers).getSingle();
      final there = InkStroke.decode(layer.strokesJson);
      expect(there.map((s) => s.stamp), unorderedEquals([null, 'coda']));

      final api = await v.anna.api(v.annaId);
      Future<List<String>> layers() async => [
            for (final s in ((await api.list('annotations')).single['data']
                    as Map)
                .values)
              if ((s as Map)['deleted'] != true) s['l'] as String,
          ];
      expect(await layers(), unorderedEquals(['pdf', 'pdf+']));

      // Taken away there, gone here.
      await (tablet.db.update(tablet.db.inkLayers)).write(InkLayersCompanion(
          strokesJson: Value(InkStroke.encode([line])),
          dirty: const Value(true)));
      await tablet.sync(id);
      await v.anna.sync(v.annaId);
      final mine = await v.anna.db.select(v.anna.db.inkLayers).getSingle();
      expect(InkStroke.decode(mine.strokesJson).single.stamp, isNull);
      expect(await layers(), ['pdf']);
    });

    test('how the pages of a file are shown: the later one counts', () async {
      final v = await Verein.found(z);
      final song = await v.song('Lied');
      await v.anna.songs.addFile(song,
          kind: 'pdf',
          title: 'Lied.pdf',
          bytes: Uint8List.fromList(utf8.encode('%PDF-1.4 Lied')));
      final file = (await v.anna.songs.attachmentsOf(song)).single.id;
      // From a version that kept it on the device.
      await v.anna.db.into(v.anna.db.pagePlans).insert(
          PagePlansCompanion.insert(
              attachmentId: file,
              planJson: const PageLook(left: 0.1).encode(),
              updatedAt: DateTime(2026)));
      await v.anna.sync(v.annaId);
      await v.anna.sync(v.annaId);
      final (bert, bertId) = await v.join('Bert', groups: [v.a]);
      final tablet = Device();
      final id = await tablet.signIn(
          z, (await v.anna.repo.server(v.annaId))!.userEmail!);
      await tablet.sync(id);
      final there = (await tablet.songs
              .attachmentsOf((await tablet.allSongs()).single.id))
          .single
          .id;
      final here = SongExtras(v.anna.db), away = SongExtras(tablet.db);
      expect((await away.plan(there)).left, 0.1);
      expect(await bert.db.select(bert.db.pagePlans).get(), isEmpty);

      // Both without a connection: the later one, on both.
      await here.savePlan(file, const PageLook(left: 0.2));
      await Future<void>.delayed(const Duration(milliseconds: 5));
      const last = PageLook(
        order: [2, 1],
        marks: [(page: 2, title: 'Coda', last: null)],
        own: {1: (left: 0, top: 0.1, right: 0, bottom: 0)},
        jumps: [(from: (page: 1, x: 0.5, y: 0.5), to: (page: 2, x: 0, y: 1))],
      );
      await away.savePlan(there, last);
      for (var i = 0; i < 2; i++) {
        await tablet.sync(id);
        await v.anna.sync(v.annaId);
      }
      expect((await here.plan(file)).encode(), last.encode());
      expect((await away.plan(there)).encode(), last.encode());
      expect(await inkWaiting(v.anna.db, v.annaId), isFalse);
      expect(await inkWaiting(tablet.db, id), isFalse);

      // Back to the file as it is, everywhere.
      await here.savePlan(file, const PageLook());
      await v.anna.sync(v.annaId);
      await tablet.sync(id);
      expect((await away.plan(there)).isEmpty, isTrue);
      await bert.sync(bertId);
      expect(await bert.db.select(bert.db.inkLayers).get(), isEmpty);
    });

    test('joining marks: what one side erased is gone, new ones stay', () {
      final merged = mergeInk(
        local: {'a': 1, 'neu': 2, 'dort-weg': 3},
        base: {'a', 'dort-weg', 'hier-weg'},
        remote: {'a': 1, 'hier-weg': 4, 'dort-neu': 5},
      );
      expect(merged, {'a': 1, 'neu': 2, 'dort-neu': 5});
    });
  });

  test('SyncProblem.notFound is what a missing collection answers', () async {
    final v = await Verein.found(z);
    final api = await v.anna.api(v.annaId);
    expect(
        () => api.list('gibt_es_nicht'),
        throwsA(isA<ServerException>()
            .having((e) => e.problem, 'problem', SyncProblem.notFound)));
  });
}
