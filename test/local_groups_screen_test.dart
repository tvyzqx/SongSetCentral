// Groups on this device in the pages: the same headings in every choice, what
// goes into a group and how it gets to a group of a server.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/audio/audio_engine.dart';
import 'package:songsetcentral/core/audio/metronome_engine.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/routing/app_router.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/events/data/events_repository.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/editions.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/features/groups/data/new_song_group.dart';

class _NoSync extends SyncController {
  @override
  Map<String, SyncState> build() => const {};
}

/// The audio library is not there in tests.
class _Silent extends Fake implements AudioEngine {}

class _NoPlayer extends Fake implements SongPlayer {
  @override
  final status = ValueNotifier(PlaybackStatus.idle);

  @override
  Future<void> dispose() async {}
}


void main() {
  late AppDatabase db;
  late SharedPreferences prefs;
  late GoRouter router;
  late SongRepository songs;
  late SetlistRepository sets;
  late LocalGroupRepository groups;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({'song_rights_read': 1});
    prefs = await SharedPreferences.getInstance();
    songs = SongRepository(db);
    sets = SetlistRepository(db);
    groups = LocalGroupRepository(db);
  });
  // After a failed test the pages still listen; do not wait for them.
  tearDown(() => db.close().timeout(const Duration(seconds: 3), onTimeout: () {}));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(375, 760),
    double text = 1,
    ThemeMode mode = ThemeMode.light,
    String? lang,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
        syncControllerProvider.overrideWith(_NoSync.new),
        songPlayerProvider.overrideWithValue(_NoPlayer()),
        metronomeEngineProvider
            .overrideWithValue(MetronomeEngine(_Silent())),
      ],
      child: Consumer(builder: (context, ref, _) {
        router = ref.watch(appRouterProvider);
        return MaterialApp.router(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          locale: lang == null ? null : Locale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: TextScaler.linear(text),
            ),
            child: child!,
          ),
        );
      }),
    ));
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  /// A server with one organization and one group the person leads.
  Future<void> server(String id, String name, String group,
      {String role = 'admin'}) async {
    await db.into(db.servers).insert(ServersCompanion.insert(
        id: id, url: 'https://$id.example.org', name: name,
        addedAt: DateTime(2026)));
    await db.into(db.organizations).insert(OrganizationsCompanion.insert(
        id: 'o$id', name: name, serverId: Value(id), remoteId: Value('o$id'),
        myRole: Value(role == 'admin' ? 'admin' : null)));
    await db.into(db.workspaces).insert(WorkspacesCompanion.insert(
        id: 'g$id', name: group, serverId: Value(id), remoteId: Value('g$id'),
        organizationId: Value('o$id'), myRole: Value(role)));
  }

  Future<Set<(String, String)>> items() async => {
        for (final i in await groups.items()) (i.groupId, i.itemId),
      };

  ProviderContainer read(WidgetTester t) =>
      ProviderScope.containerOf(t.element(find.byType(Navigator).first));

  double top(WidgetTester t, String text) =>
      t.getTopLeft(find.text(text).last).dy;

  testWidgets('a new setlist asks by place, and the list says where it is',
      (t) async {
    final band = await groups.create('Band');
    await server('n', 'Nord', 'Chor');
    await server('s', 'Süd', 'Chor');
    await start(t);
    router.go('/setlists');
    await settle(t);
    await t.tap(find.byTooltip('New setlist'));
    await settle(t);
    // This device first, then each server with its group.
    expect(find.text('Chor'), findsNWidgets(2));
    expect(top(t, 'On this device'), lessThan(top(t, 'Band')));
    expect(top(t, 'Band'), lessThan(top(t, 'Nord')));
    expect(top(t, 'Nord'), lessThan(top(t, 'Süd')));
    expect(top(t, 'Süd'), lessThan(top(t, 'Only for me')));
    await t.tap(find.text('Band'));
    await settle(t);
    await t.enterText(find.byType(TextField).last, 'Sommer');
    await t.tap(find.text('Save'));
    await settle(t);
    final set = (await db.select(db.setlists).get()).single;
    expect((set.serverId, set.workspaceId), (null, 'local'));
    expect(await items(), {(band, set.id)});
    await sets.createSetlist(name: 'Advent', workspaceId: 'gs');
    router.go('/setlists');
    await settle(t);
    expect(find.text('Band · On this device'), findsOneWidget);
    expect(find.text('Chor · Süd'), findsOneWidget);
    await close(t);
  });

  for (final (width, text) in [(375.0, 1.0), (320.0, 2.0)]) {
    testWidgets('the library by place, $width dp, type $text', (t) async {
      final band = await groups.create(
          'Tanzkapelle der Freiwilligen Feuerwehr Bad Oldesloe');
      await server('n', 'Musikverein Nordstormarn und Umgebung', 'Chor');
      final a = await songs.createSong(title: 'Eins');
      await songs.createSong(title: 'Zwei');
      await groups.add(band, LocalKind.song, [a]);
      await start(t, size: Size(width, 760), text: text);
      router.go('/songs');
      await settle(t);
      await t.tap(find.text('Library'));
      await settle(t);
      expect(find.text('On this device'), findsOneWidget);
      expect(find.text('Musikverein Nordstormarn und Umgebung'), findsOneWidget);
      await t.tap(find.textContaining('Tanzkapelle'));
      await settle(t);
      expect(find.text('Eins'), findsOneWidget);
      expect(find.text('Zwei'), findsNothing);
      // The header says which, and where.
      expect(
          find.descendant(
              of: find.byType(AppBar), matching: find.text('On this device')),
          findsOneWidget);
      expect(t.takeException(), isNull);
      // A deleted group leaves the whole library.
      router.go('/collaborate/local/$band');
      await settle(t);
      await t.ensureVisible(find.text('Manage'));
      await t.tap(find.text('Manage'));
      await settle(t);
      expect(t.takeException(), isNull);
      await t.scrollUntilVisible(find.text('Delete the group'), 80,
          scrollable: find.byType(Scrollable).last);
      await t.ensureVisible(find.text('Delete the group'));
      await settle(t);
      await t.tap(find.text('Delete the group'));
      await settle(t);
      await t.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.byType(FilledButton)));
      await settle(t);
      expect(await db.select(db.localGroups).get(), isEmpty);
      expect(read(t).read(currentGroupProvider), isNull);
      router.go('/songs');
      await settle(t);
      expect(find.text('Zwei'), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t);
    });
  }

  /// A second organization on server [id] with a group.
  Future<void> second(String id, String name, String group) async {
    await db.into(db.organizations).insert(OrganizationsCompanion.insert(
        id: 'o2$id', name: name, serverId: Value(id), remoteId: Value('o2$id'),
        myRole: const Value('admin')));
    await db.into(db.workspaces).insert(WorkspacesCompanion.insert(
        id: 'g2$id', name: group, serverId: Value(id), remoteId: Value('g2$id'),
        organizationId: Value('o2$id'), myRole: const Value('admin')));
  }

  for (final (width, text) in [(375.0, 1.0), (320.0, 2.0)]) {
    testWidgets('two organizations on a server, $width dp, type $text',
        (t) async {
      await server('n', 'Nord', 'Alt');
      await second('n', 'Blasorchester', 'Alt');
      await start(t, size: Size(width, 760), text: text);
      router.go('/songs');
      await settle(t);
      await t.tap(find.text('Library'));
      await settle(t);
      // Each has its own heading, and its group stands below it.
      expect(find.text('Nord'), findsNWidgets(1));
      final other = find.text('Blasorchester · Nord');
      expect(other, findsOneWidget);
      final groups = find.text('Alt');
      expect(groups, findsNWidgets(2));
      final first = t.getTopLeft(groups.first).dy;
      final last = t.getTopLeft(groups.last).dy;
      final heads = [
        t.getTopLeft(find.text('Nord')).dy,
        t.getTopLeft(other).dy,
      ]..sort();
      expect(heads[0], lessThan(first));
      expect(first, lessThan(heads[1]));
      expect(heads[1], lessThan(last));
      await t.tap(groups.first);
      await settle(t);
      expect(
          find.descendant(
              of: find.byType(AppBar),
              matching: find.text('Blasorchester · Nord')),
          findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t);
    });
  }

  testWidgets('from the song into a set: those of all its editions', (t) async {
    await server('n', 'Nord', 'Chor');
    await server('s', 'Süd', 'Band');
    await server('w', 'West', 'Fremd');
    final own = await songs.createSong(title: 'Lied', bodyChordPro: '[C]a');
    final ids = <String, String>{};
    for (final at in ['n', 's']) {
      final id = ids[at] =
          await songs.createSong(title: 'Lied', bodyChordPro: '[C]a');
      await (db.update(db.songs)..where((x) => x.id.equals(id))).write(
          SongsCompanion(
              serverId: Value(at),
              remoteId: Value('r$at'),
              organizationId: Value('o$at')));
      await db.into(db.songShares).insert(SongSharesCompanion.insert(
          id: 'share$at', songRemoteId: 'r$at', organizationId: 'o$at',
          serverId: Value(at), remoteId: Value('share$at'),
          workspaceId: Value('g$at')));
    }
    final servers = await db.select(db.servers).get();
    await (db.update(db.songs)..where((x) => x.id.equals(own))).write(
        SongsCompanion(
            editionsJson: Value(Edition.write([
      for (final x in servers)
        if (ids.containsKey(x.id)) Edition(server: x.url, song: 'r${x.id}'),
    ]))));
    await sets.createSetlist(name: 'Meine');
    for (final (name, at) in [
      ('Advent', 'n'), ('Sommer', 's'), ('Nichts', 'w'), //
    ]) {
      await sets.createSetlist(name: name, workspaceId: 'g$at');
    }
    await start(t);

    Future<List<String?>> added() async => [
          for (final i in await db.select(db.setlistItems).get()) i.songId,
        ];
    Future<void> open(String id) async {
      router.go('/songs/$id');
      await settle(t);
      await t.tap(find.byIcon(LucideIcons.moreVertical).last);
      await settle(t);
      await t.tap(find.text('Add to a setlist'));
      await settle(t);
    }

    await open(own);
    expect(find.text('Meine'), findsOneWidget);
    expect(find.text('Only for me'), findsOneWidget);
    expect(find.text('Chor · Nord'), findsOneWidget);
    expect(find.text('Band · Süd'), findsOneWidget);
    expect(find.text('Nichts'), findsNothing, reason: 'it has no edition');
    // The group gets its own edition.
    await t.tap(find.text('Advent'));
    await settle(t);
    expect(await added(), [ids['n']]);
    // Also from the edition of another group.
    await open(ids['n']!);
    await t.tap(find.text('Sommer'));
    await settle(t);
    expect((await added()).toSet(), {ids['n'], ids['s']});
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('several songs at once: a dash for some, those of a server out',
      (t) async {
    final a = await songs.createSong(title: 'Eins');
    final b = await songs.createSong(title: 'Zwei');
    final c = await songs.createSong(title: 'Drei');
    await songs.updateSong(c, const SongsCompanion(
        serverId: Value('n'), remoteId: Value('r'), organizationId: Value('on')));
    await server('n', 'Nord', 'Chor');
    final band = await groups.create('Band');
    final duo = await groups.create('Duo');
    await groups.add(band, LocalKind.song, [a]);
    await groups.add(duo, LocalKind.song, [a]);
    await start(t);
    router.go('/songs');
    await settle(t);
    read(t).read(songSelectionProvider.notifier).state = {a, b, c};
    await settle(t);
    await t.tap(find.text('Groups on this device'));
    await settle(t);
    bool? ticked(String name) => t
        .widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, name))
        .value;
    expect((ticked('Band'), ticked('Duo')), (null, null));
    await t.tap(find.text('Band'));
    await settle(t);
    expect((ticked('Band'), ticked('Duo')), (true, null));
    await t.tap(find.text('Save'));
    await settle(t);
    // What was not touched stays as it was.
    expect(await items(), {(band, a), (band, b), (duo, a)});
    expect(read(t).read(songSelectionProvider), isNull);
    await t.pump(const Duration(seconds: 5));
    await settle(t);
    expect(find.textContaining('1 song belongs to a group on a server'),
        findsOneWidget);
    await close(t);
  });

  testWidgets('a new song goes into the open group, and it can be left out',
      (t) async {
    final band = await groups.create('Band');
    await start(t);
    read(t).read(currentGroupProvider.notifier).state = band;
    router.go('/songs/import');
    await settle(t);
    final row = find.text('New songs go into the group “Band”');
    expect(row, findsOneWidget);
    final take = read(t).read(takeNewSongsProvider);
    await take(['x']);
    expect(await items(), {(band, 'x')});
    await t.tap(row);
    await settle(t);
    await take(['y']);
    expect(await items(), {(band, 'x')});
    // Nothing of it with the whole library.
    read(t).read(currentGroupProvider.notifier).state = null;
    await settle(t);
    expect(row, findsNothing);
    await take(['z']);
    expect(await items(), {(band, 'x')});
    await close(t);
  });

  testWidgets('a set goes into the group and offers its songs', (t) async {
    final band = await groups.create('Band');
    final a = await songs.createSong(title: 'Eins');
    final b = await songs.createSong(title: 'Zwei');
    final set = await sets.createSetlist(name: 'Sommer');
    for (final s in [a, b, a]) {
      await sets.addSong(set, s);
    }
    await groups.add(band, LocalKind.song, [a]);
    await start(t);
    router.go('/collaborate/local/$band');
    await settle(t);
    await t.tap(find.text('Setlists'));
    await settle(t);
    await t.tap(find.text('Add setlists'));
    await settle(t);
    await t.tap(find.text('Sommer'));
    await settle(t);
    await t.tap(find.text('Add 1'));
    await settle(t);
    expect(await items(), {(band, a), (band, set)});
    await t.tap(find.text('Add them too'));
    await settle(t);
    expect(await items(), {(band, a), (band, b), (band, set)});
    // Out again, and back.
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.byTooltip('Take out of the group'));
    await settle(t);
    expect(await items(), {(band, a), (band, b)});
    await t.tap(find.text('Undo'));
    await settle(t);
    expect(await items(), {(band, a), (band, b), (band, set)});
    await close(t);
  });

  testWidgets('a poll is not for a group on this device, an event is',
      (t) async {
    final band = await groups.create('Band');
    final event = await EventsRepository(db)
        .createEvent(title: 'Auftritt', startsAt: DateTime(2027, 6, 5, 18));
    await start(t);
    router.go('/collaborate/events/$event');
    await settle(t);
    await t.tap(find.text('Groups on this device'));
    await settle(t);
    await t.tap(find.text('Band'));
    await t.tap(find.text('Save'));
    await settle(t);
    expect(await items(), {(band, event)});
    expect(find.text('Band · On this device'), findsOneWidget);
    // Without a server nobody is asked, so neither is the group.
    router.go('/collaborate/polls');
    await settle(t);
    await close(t);
  });

  testWidgets('to a server: copies, a second time nothing twice', (t) async {
    final band = await groups.create('Band');
    final a = await songs.createSong(title: 'Eins');
    final b = await songs.createSong(title: 'Zwei');
    final set = await sets.createSetlist(name: 'Sommer');
    await sets.addSong(set, b);
    final event = await EventsRepository(db)
        .createEvent(title: 'Auftritt', startsAt: DateTime(2027, 6, 5, 18));
    await groups.add(band, LocalKind.song, [a]);
    await groups.add(band, LocalKind.set, [set]);
    await groups.add(band, LocalKind.event, [event]);
    final before = await items();
    await server('n', 'Nord', 'Chor');
    await server('s', 'Süd', 'Chor');
    await start(t);

    Future<void> open() async {
      router.go('/collaborate/local/$band');
      await settle(t);
      await t.ensureVisible(find.text('Manage'));
      await t.tap(find.text('Manage'));
      await settle(t);
      await t.tap(find.text('Transfer to a server'));
      await settle(t);
    }

    Future<List<Song>> edition(String server) async => [
          for (final s in await db.select(db.songs).get())
            if (s.serverId == server && !s.deleted) s,
        ];

    await open();
    expect(find.text('Chor · Nord'), findsOneWidget);
    expect(find.textContaining('May you share'), findsOneWidget);
    expect(find.text('Events and rehearsals are not transferred.'),
        findsOneWidget);
    // To the other server.
    await t.tap(find.text('Chor · Nord'));
    await settle(t);
    await t.tap(find.text('Chor').last);
    await settle(t);
    expect(find.text('Chor · Süd'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Transfer'));
    await settle(t);
    await settle(t);
    expect({for (final s in await edition('s')) s.title}, {'Eins', 'Zwei'});
    expect(await edition('n'), isEmpty);
    final given = (await db.select(db.setlists).get())
        .where((s) => s.workspaceId == 'gs')
        .single;
    expect((given.name, given.serverId), ('Sommer', 's'));
    // The set there plays the song of the group, the one here one's own.
    final there = (await sets.items(given.id)).single.songId;
    expect((await songs.getSong(there!))!.serverId, 's');
    expect((await sets.items(set)).single.songId, b);
    // Here everything is as it was.
    expect(await items(), before);
    for (final id in [a, b]) {
      expect((await songs.getSong(id))!.serverId, isNull);
    }
    expect((await db.select(db.events).get()).single.serverId, isNull);

    // Once more: the set is known there, the songs do not come twice.
    await open();
    await t.tap(find.text('Chor · Nord'));
    await settle(t);
    await t.tap(find.text('Chor').last);
    await settle(t);
    expect(find.text('Is there already'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Transfer'));
    await settle(t);
    await settle(t);
    expect(await edition('s'), hasLength(2));
    expect((await db.select(db.setlists).get()), hasLength(2));

    // Two groups are called the same: the library says which one has it.
    router.go('/songs');
    await settle(t);
    expect(find.text('Chor · Süd'), findsNWidgets(2));
    await close(t);
  });

  testWidgets('a planner gives sets, a member nothing', (t) async {
    final band = await groups.create('Band');
    final a = await songs.createSong(title: 'Eins');
    await groups.add(band, LocalKind.song, [a]);
    await server('n', 'Nord', 'Chor', role: 'member');
    await start(t);
    Future<void> open() async {
      router.go('/collaborate/local/$band');
      await settle(t);
      await t.ensureVisible(find.text('Manage'));
      await t.tap(find.text('Manage'));
      await settle(t);
      await t.tap(find.text('Transfer to a server'));
      await settle(t);
    }

    await open();
    expect(find.textContaining('Ask its leaders'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await settle(t);
    await (db.update(db.workspaces)..where((w) => w.id.equals('gn')))
        .write(const WorkspacesCompanion(myRole: Value('planner')));
    await settle(t);
    await open();
    expect(find.text('You may not share songs in this group.'), findsOneWidget);
    expect(
        t
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Transfer'))
            .onPressed,
        isNull);
    await close(t);
  });
}
