// What the group work needs on one device: timetable, lineup, reminders, and
// which marks are shown.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/notifications/reminder_scheduler.dart';
import 'package:songsetcentral/core/notifications/reminders.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/events/data/events_repository.dart';
import 'package:songsetcentral/features/groups/data/cast.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/rehearsals/data/rehearsal_repository.dart';
import 'package:songsetcentral/features/rehearsals/data/timetable.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/ink_layers.dart';

void main() {
  group('timetable', () {
    test('order: what is new comes last, what is gone is left out', () {
      const plan = RehearsalPlan(order: ['c', 'x', 'a']);
      expect(plan.arrange(['a', 'b', 'c']), ['c', 'a', 'b']);
    });

    test('times until the first song without one', () {
      const plan = RehearsalPlan(minutes: {'a': 10, 'c': 5});
      final at = DateTime(2027, 1, 1, 19);
      expect(plan.starts(['a', 'b', 'c'], at),
          {'a': at, 'b': DateTime(2027, 1, 1, 19, 10)});
      expect(plan.starts(['a'], null), isEmpty);
      expect(plan.total(['a', 'b', 'c']), 15);
    });

    test('is stored and read, and nonsense does no harm', () {
      final plan = RehearsalPlan(
          order: const ['a'], minutes: const {'a': 3}, now: 'a',
          since: DateTime(2027, 1, 1, 19));
      final back = RehearsalPlan.decode(plan.encode());
      expect(back.order, ['a']);
      expect(back.minutes, {'a': 3});
      expect((back.now, back.since), ('a', DateTime(2027, 1, 1, 19)));
      for (final s in [null, '', 'x', '[1]', '{"order":[1],"minutes":[2]}']) {
        expect(RehearsalPlan.decode(s).order, isEmpty);
      }
      expect(const RehearsalPlan().encode(), isNull);
    });
  });

  test('a lineup keeps what a later version wrote', () {
    const json = '[{"id":"1","user":"u","part":"Alt","seat":3},"x",{"name":"Gast"}]';
    final cast = CastEntry.decode(json);
    expect(cast, hasLength(2));
    expect(CastEntry.encode([cast.first.copyWith(away: true)]),
        '[{"seat":3,"id":"1","user":"u","part":"Alt","away":true}]');
    expect(CastEntry.decode('nonsense'), isEmpty);
    expect(CastEntry.encode(const []), isNull);
  });

  group('reminders', () {
    late AppDatabase db;
    late String event;
    final now = DateTime(2027, 5, 1, 12);
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await db.into(db.servers).insert(ServersCompanion.insert(
          id: 'z', url: 'https://x', name: 'x', addedAt: now,
          userId: const Value('me')));
      for (final (id, role) in [('g', 'member'), ('other', null)]) {
        await db.into(db.workspaces).insert(WorkspacesCompanion.insert(
            id: id, name: id, serverId: const Value('z'), myRole: Value(role)));
      }
      event = await EventsRepository(db).createEvent(
          title: 'Fest', startsAt: DateTime(2027, 5, 10, 20), workspaceId: 'g');
    });
    tearDown(() => db.close());

    Future<List<(ReminderKind, DateTime)>> read(ReminderSettings s) async => [
          for (final r in await readReminders(db, s, now)) (r.kind, r.at),
        ];

    test('off until switched on', () async {
      expect(const ReminderSettings().on, isFalse);
      expect(await read(const ReminderSettings()), isEmpty);
    });

    test('before dates and rehearsals, and while the reply is missing',
        () async {
      await RehearsalRepository(db).createRehearsal(
          title: 'Probe', startsAt: DateTime(2027, 5, 3, 19), workspaceId: 'g');
      const s = ReminderSettings(on: true);
      expect(await read(s), [
        (ReminderKind.rehearsal, DateTime(2027, 5, 3, 16)),
        (ReminderKind.reply, DateTime(2027, 5, 7, 18)),
        (ReminderKind.event, DateTime(2027, 5, 9, 20)),
      ]);
      await ReplyRepository(db).reply(event, 'g', 'yes');
      expect(await read(s.copyWith(rehearsalHours: () => null)),
          [(ReminderKind.event, DateTime(2027, 5, 9, 20))]);
      await ReplyRepository(db).reply(event, 'g', 'no');
      expect(await read(s.copyWith(rehearsalHours: () => null)), isEmpty);
    });

    test('not for groups the person only administers, nor for the past',
        () async {
      await EventsRepository(db).createEvent(
          title: 'Fremd', startsAt: DateTime(2027, 5, 5), workspaceId: 'other');
      await EventsRepository(db).createEvent(
          title: 'Vorbei', startsAt: DateTime(2027, 4, 5), workspaceId: 'g');
      await EventsRepository(db).deleteEvent(event);
      expect(await read(const ReminderSettings(on: true)), isEmpty);
    });

    test('never more than a phone keeps', () async {
      for (var i = 0; i < 80; i++) {
        await EventsRepository(db).createEvent(
            title: 'T$i', startsAt: DateTime(2027, 6, 1 + i));
      }
      expect(await read(const ReminderSettings(on: true)), hasLength(maxReminders));
    });
  });

  test('own marks and those of the leaders are shown or not, each by itself',
      () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.into(db.organizations).insert(OrganizationsCompanion.insert(
        id: 'o', name: 'o', serverId: const Value('z')));
    await db.into(db.workspaces).insert(WorkspacesCompanion.insert(
        id: 'g', name: 'g', serverId: const Value('z'), remoteId: const Value('g'),
        organizationId: const Value('o'), myRole: const Value('member')));
    await db.into(db.songs).insert(SongsCompanion.insert(
        id: 's', title: 's', serverId: const Value('z'), remoteId: const Value('s'),
        organizationId: const Value('o')));
    await db.into(db.songShares).insert(SongSharesCompanion.insert(
        id: 'x', organizationId: 'o', songRemoteId: 's',
        workspaceId: const Value('g'), serverId: const Value('z')));
    final own = scoreInk('s', null, ['P1']);
    for (final (t, x, g) in [(own, 1.0, null), (groupInk(own, 'g'), 2.0, 'g')]) {
      await db.into(db.inkLayers).insert(InkLayersCompanion.insert(
          id: t.id, songId: 's', workspaceId: Value(g), updatedAt: DateTime(2026),
          strokesJson: InkStroke.encode(
              [InkStroke(anchor: 0, tool: InkTool.red, points: [x, x])])));
    }
    final c = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)]);
    addTearDown(c.dispose);
    final sub = c.listen(inkLookProvider(own), (_, _) {});
    Future<(List<double>, List<double>)> look() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      List<double> xs(List<InkStroke> s) => [for (final i in s) i.points.first];
      final l = sub.read();
      return (xs(l.state.strokes), xs(l.under));
    }

    Future<void> expectLook(List<double> mine, List<double> theirs) async {
      final wanted = (mine, theirs).toString();
      for (var i = 0; i < 60; i++) {
        final (a, b) = await look();
        if ((a, b).toString() == wanted) return;
      }
      final (a, b) = await look();
      expect((a, b).toString(), wanted);
    }

    await expectLook([1], [2]);
    final shown = c.read(inkShownProvider.notifier);
    await shown.show(group: false);
    await expectLook([1], []);
    await shown.show(own: false, group: true);
    await expectLook([], [2]);
    // Notes with other parts: the hint says which ones.
    expect(
        c.read(groupInksProvider(scoreInk('s', null, ['P1', 'P2']))).single.otherParts,
        ['P1']);
    expect(c.read(groupInksProvider(own)).single.leads, isFalse);
  });
}
