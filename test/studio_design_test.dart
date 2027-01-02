import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:songsetcentral/core/audio/audio_engine.dart';
import 'package:songsetcentral/core/audio/metronome_engine.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/notation/verovio_view_io.dart';
import 'package:songsetcentral/core/music/chord_patterns.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/song_merge.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/routing/app_router.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/events/data/events_repository.dart';
import 'package:songsetcentral/features/groups/data/board.dart';
import 'package:songsetcentral/features/groups/data/cast.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/polls/data/availability_poll.dart';
import 'package:songsetcentral/features/polls/data/poll_repository.dart';
import 'package:songsetcentral/features/practice/data/practice_list.dart';
import 'package:songsetcentral/features/practice/data/practice_repository.dart';
import 'package:songsetcentral/features/rehearsals/data/rehearsal_repository.dart';
import 'package:songsetcentral/features/setlists/data/current_setlist.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/song_detail_screen.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';
import 'package:songsetcentral/features/workspaces/workspaces_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

import 'support/abc.dart';
import 'support/merge_measure.dart';

/// No timers and no network.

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

const _body = '{title: T}\n{start_of_verse}\n[Am7]Hello [D/F#]world\n'
    '{end_of_verse}\n';

/// Every page of the app.
List<String> _pages({
  required String song,
  required String version,
  required String joined,
  required String set,
  required String event,
  required String rehearsal,
  required String poll,
  required String group,
  required String shared,
}) =>
    [
      '/collaborate/group/$group',
      '/collaborate/local/local',
      '/collaborate/group/$group?tab=board',
      '/collaborate/group/$group/post',
      '/songs/$shared?tab=files',
      '/songs/$shared?tab=combined',
      '/home',
      '/home/settings',
      '/home/settings/appearance',
      '/home/settings/music',
      '/home/settings/stage',
      '/home/settings/ai',
      '/home/settings/ai-songs',
      '/home/settings/trash',
      '/home/settings/backup',
      '/songs',
      '/home/help',
      '/home/keys',
      '/home/shortcuts',
      '/home/settings/reminders',
      '/collaborate/calendar',
      '/collaborate/group/$group/follow',
      '/songs/$song/pages/x',
      '/songs/$shared/stage',
      '/collaborate/events/$event',
      '/collaborate/rehearsals/$rehearsal',
      '/collaborate/polls/$poll',
      '/collaborate/group/$group/trash',
      '/songs/import',
      '/songs/photos',
      '/songs/book?set=$set',
      '/songs/book?songs=$joined,$song',
      '/songs/$song/chords',
      '/songs/join',
      '/songs/review',
      '/songs/$joined?tab=combined',
      '/songs/$joined?tab=score',
      '/songs/$joined/score-text',
      '/songs/$joined?tab=voices',
      '/songs/$song?tab=voices',
      '/home/settings/music',
      '/songs/$song',
      '/songs/$song/details',
      '/songs/$song/edit',
      '/songs/$song/version/$version',
      '/songs/$song/stage',
      '/setlists',
      '/setlists/$set',
      '/setlists/$set/guests',
      '/practice',
      '/practice/session',
      '/practice/session?songId=$song',
      '/practice/chords',
      '/practice/chords?from=grip',
      '/practice/metronome',
      '/practice/progress',
      '/practice/range',
      '/practice/intonation',
      '/practice/vocal',
      '/practice/tuner',
      '/practice/learn',
      '/practice/learn/area/voice',
      '/practice/learn/problem/p_clash',
      '/practice/learn/card/voice_health',
      '/practice/learn/card/theory_beat',
      '/practice/learn/card/theory_scale',
      '/practice/vocal/voice/five_note',
      '/practice/vocal/guitar/scale_5',
      '/practice/vocal/voice/octave_scale/start',
      '/songs/$joined/sing',
      '/practice/achievements',
      '/home/settings/security',
      '/collaborate',
      '/collaborate/account/z',
      '/collaborate/events',
      '/collaborate/connect',
      '/collaborate/polls',
      '/collaborate/polls/new',
      '/collaborate/rehearsals',
    ];

/// A date, a rehearsal and a poll of a group, with replies.
Future<({String event, String rehearsal, String poll, String group})>
    groupDates(AppDatabase db) async {
  await db.into(db.localGroups).insert(LocalGroupsCompanion.insert(
      id: 'local', name: 'Tanzkapelle mit einem sehr langen Namen',
      createdAt: DateTime(2027)));
  for (final s in await db.select(db.songs).get()) {
    await LocalGroupRepository(db).add('local', LocalKind.song, [s.id]);
  }
  // Something for the trash, and patterns above a song.
  final repository = SongRepository(db);
  for (final title in ['Weg', 'Ein Lied mit einem wirklich sehr langen Titel']) {
    await repository
        .deleteSong(await repository.createSong(title: title));
  }
  final sets = SetlistRepository(db);
  await sets.deleteSetlist(await sets.createSetlist(name: 'Altes Konzert'));
  for (final s in await db.select(db.songs).get()) {
    if (s.deleted || s.bodyChordPro.isEmpty) continue;
    await repository.updateSong(
        s.id,
        SongsCompanion(
            bodyChordPro: Value(withPatterns(s.bodyChordPro, const [
          ChordPattern('Strophe und Zwischenspiel', ['G', 'D', 'Em', 'C']),
          ChordPattern('Refrain', ['C', 'Dsus4', 'D7', 'G']),
        ]))));
  }
  await db.into(db.organizations).insert(OrganizationsCompanion.insert(
      id: 'o', name: 'Kammerchor', serverId: const Value('z'),
      remoteId: const Value('o'), myRole: const Value('admin')));
  await db.into(db.workspaces).insert(WorkspacesCompanion.insert(
      id: 'g', name: 'Kammerchor Beispielstadt', serverId: const Value('z'),
      remoteId: const Value('g'), organizationId: const Value('o'),
      myRole: const Value('admin')));
  for (final (id, name) in [('u1', 'Anna Mustermann'), ('u2', 'Bert Beispiel')]) {
    await db.into(db.workspaceMembers).insert(WorkspaceMembersCompanion.insert(
        id: id, workspaceId: 'g', userId: id, displayName: Value(name)));
  }
  final event = await EventsRepository(db).createEvent(
      title: 'Sommerkonzert im Stadtpark', startsAt: DateTime(2027, 6, 5, 18),
      workspaceId: 'g');
  await ReplyRepository(db).reply(event, 'g', 'yes', note: 'komme etwas später');
  final rehearsal = await RehearsalRepository(db).createRehearsal(
      title: 'Generalprobe', startsAt: DateTime(2027, 6, 4, 19), workspaceId: 'g');
  await RehearsalRepository(db).addTask(rehearsalId: rehearsal, title: 'Stühle stellen');
  final poll = await PollRepository(db).createPoll(
      title: 'Wann proben wir?',
      options: [PollOption(id: 'a', at: DateTime(2027, 5, 1, 19))],
      workspaceId: 'g');
  await PollRepository(db).setMyVote(pollId: poll, optionId: 'a', vote: pollYes);
  final repo = RehearsalRepository(db);
  final a = await repo.addSong(
      rehearsalId: rehearsal, songId: 'x', title: 'Die Himmel rühmen des Ewigen Ehre');
  final b = await repo.addSong(rehearsalId: rehearsal, songId: 'y', title: 'Abendlied');
  await repo.changePlan(rehearsal,
      (p) => p.copyWith(minutes: {a: 20, b: 15}, now: () => b, since: () => DateTime.now()));
  await CastRepository(db).saveEvent(event, [
    CastEntry.of(user: 'u1', part: 'Sopran und Blockflöte'),
    CastEntry.of(user: 'u2', part: 'Bass').copyWith(away: true),
    CastEntry.of(name: 'Gastmusikerin Clara', part: 'Orgel'),
  ]);
  final board = BoardRepository(db);
  await board.write('g',
      title: 'Generalprobe schon um 18 Uhr',
      body: 'Bitte pünktlich. Der Hausmeister schließt um 21 Uhr ab.',
      pinned: true);
  // Someone else's, not read yet.
  await board.change(await board.write('g', title: 'Neue Noten'),
      const PostsCompanion(createdBy: Value('u2')));
  return (event: event, rehearsal: rehearsal, poll: poll, group: 'g');
}

/// A song of the group with joined notes, a shared recording, one that is not,
/// and marks of the leaders.
Future<String> sharedSong(AppDatabase db) async {
  final id = await joinedSong(db);
  await (db.update(db.songMerges)..where((t) => t.songId.equals(id))).write(
      const SongMergesCompanion(state: Value('ready'), marksJson: Value('[]')));
  await (db.update(db.songs)..where((t) => t.id.equals(id))).write(
      const SongsCompanion(
          serverId: Value('z'), remoteId: Value('s'), organizationId: Value('o')));
  await db.into(db.songShares).insert(SongSharesCompanion.insert(
      id: 'sh', organizationId: 'o', songRemoteId: 's',
      workspaceId: const Value('g'), serverId: const Value('z')));
  Future<void> file(String fid, String kind, String title, String? group) =>
      db.into(db.songAttachments).insert(SongAttachmentsCompanion.insert(
          id: fid, songId: id, kind: kind, title: Value(title),
          serverId: const Value('z'), workspaceId: Value(group),
          userId: Value(group == null ? null : 'u2'), revision: const Value(3),
          sizeBytes: const Value(3400000), remoteUrl: Value(kind == 'link' ? 'https://example.org' : null)));
  await file('f1', 'audio', 'Mitschnitt der Probe vom Dienstag.m4a', 'g');
  await file('f2', 'link', 'Aufführung im Internet', null);
  final parts = (await SongRepository(db).loadSongScore(id))!.parts;
  await db.into(db.inkLayers).insert(InkLayersCompanion.insert(
      id: groupInk(scoreInk(id, null, ['anders', for (final p in parts) p.id]), 'g').id,
      songId: id, workspaceId: const Value('g'), updatedAt: DateTime(2026),
      strokesJson: InkStroke.encode(
          [const InkStroke(anchor: 0, tool: InkTool.red, points: [1, 1])])));
  return id;
}

/// A song whose text and notes were joined, with places to look at.
Future<String> joinedSong(AppDatabase db) async {
  final repo = SongRepository(db);
  final song = loadSongs().firstWhere((s) => s.title == 'Oh! Susanna');
  final id = await repo.importSongScore(strip(song.score, text: true),
      fallbackTitle: 'Oh! Susanna');
  await repo.updateSong(id,
      SongsCompanion(bodyChordPro: Value(writers.first.write(song.score, 1))));
  final result = mergeSong(strip(song.score, text: true),
      ChordProDocument.parse(writers.first.write(song.score, 1)),
      syllabifier: splitter);
  final version = await repo.createVersion(songId: id, name: 'Kombiniert');
  await repo.saveVersionScore(version, result.score);
  await db.into(db.songMerges).insert(SongMergesCompanion.insert(
        songId: id,
        state: 'review',
        versionId: Value(version),
        marksJson: Value(jsonEncode([for (final m in result.marks) m.toJson()])),
        updatedAt: DateTime(2026),
      ));
  return id;
}

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;
  late GoRouter router;
  late List<String> songs;
  late String setId;

  setUp(() async {
    VerovioView.stub = (_) => const SizedBox.expand();
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({'song_rights_read': 1});
    prefs = await SharedPreferences.getInstance();
    final repo = SongRepository(db);
    songs = [
      for (final title in ['Northern Lights', 'City Vibes', 'Open Skies'])
        await repo.createSong(
            title: title, artist: 'Rivermere', bodyChordPro: _body),
    ];
    await repo.updateSong(songs.first,
        const SongsCompanion(songKey: Value('G'), bpm: Value(92)));
    final sets = SetlistRepository(db);
    setId = await sets.createSetlist(name: 'Sommerkonzert');
    await sets.addSong(setId, songs[0]);
    await sets.addSong(setId, songs[1]);
    await sets.addBreak(setId,
        kind: talkKind,
        label: 'Begrüßung durch die Vorsitzende',
        note: 'Guten Abend',
        seconds: 90);
    await sets.addSong(setId, songs[0]); // the same song twice
    await db.into(db.servers).insert(ServersCompanion.insert(
          id: 'z',
          url: 'https://chor.example.org',
          name: 'Kammerchor Beispielstadt',
          userEmail: const Value('anna.mustermann@example.org'),
          addedAt: DateTime(2026),
        ));
  });
  tearDown(() => db.close());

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

  Future<void> tapNav(WidgetTester tester, String label) async {
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text(label)));
    await settle(tester);
  }

  String title(WidgetTester tester) =>
      ((tester.widget<AppBar>(find.byType(AppBar).last).title)! as Text).data!;

  group('navigation', () {
    testWidgets(
        'without a server there are only groups on this device, without people',
        (tester) async {
      await db.delete(db.servers).go();
      await start(tester);
      await tapNav(tester, 'Groups');
      expect(find.widgetWithText(AppBar, 'Groups'), findsOneWidget);
      expect(tester.widget<NavigationBar>(find.byType(NavigationBar))
          .selectedIndex, 4);
      // One's own dates are here, and nothing of a server but the way to one.
      for (final text in ['On this device', 'Planning', 'Events']) {
        expect(find.text(text), findsOneWidget);
      }
      final list = find
          .descendant(
              of: find.byType(WorkspacesScreen),
              matching: find.byType(Scrollable))
          .first;
      for (final text in ['Availability polls', 'Connect a server']) {
        await tester.scrollUntilVisible(find.text(text), 100,
            scrollable: list);
      }
      expect(find.text('Join'), findsNothing);
      await tester.drag(list, const Offset(0, 2000));
      await settle(tester);
      await tester.tap(find.text('Create a group'));
      await settle(tester);
      await tester.enterText(find.byType(TextField).last, 'Band');
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.widgetWithText(AppBar, 'Band'), findsOneWidget);
      expect(find.text('Members'), findsNothing);
      expect(find.byTooltip('Invite'), findsNothing);
      await tester.ensureVisible(find.text('Manage'));
      await tester.tap(find.text('Manage'));
      await settle(tester);
      expect(find.text('Invite'), findsNothing);
      expect(await db.select(db.workspaces).get(), isEmpty);
      // It leaves the device only over a server, which there is not.
      await tester.tap(find.text('Transfer to a server'));
      await settle(tester);
      await tester.tap(find.text('Connect a server'));
      await settle(tester);
      expect(find.widgetWithText(AppBar, 'Add server'), findsOneWidget);
      router.go('/home/settings');
      await settle(tester);
      expect(find.text('Accounts and servers'), findsNothing);
      expect(find.text('Connect a server'), findsOneWidget);
      await close(tester);
    });

    testWidgets('five areas; the name of the app only on Home',
        (tester) async {
      await start(tester);
      expect(find.text('Songvelope'), findsOneWidget);
      for (final (label, heading) in [
        ('Songs', 'Library'),
        ('Sets', 'Setlists'),
        ('Practice', 'Practice'),
        ('Groups', 'Groups'),
      ]) {
        await tapNav(tester, label);
        expect(find.widgetWithText(AppBar, heading), findsOneWidget);
        expect(find.text('Songvelope'), findsNothing);
        await tester.tap(find.byTooltip('Back to Home'));
        await settle(tester);
        expect(find.text('Songvelope'), findsOneWidget);
      }
      await close(tester);
    });

    testWidgets("the system's back leads to Home before it leaves the app",
        (tester) async {
      await start(tester);
      await tapNav(tester, 'Sets');
      expect(await tester.binding.handlePopRoute(), isTrue);
      await settle(tester);
      expect(find.text('Songvelope'), findsOneWidget);
      await close(tester);
    });

    testWidgets('an area keeps its search while another one is open',
        (tester) async {
      await start(tester);
      await tapNav(tester, 'Songs');
      await tester.enterText(find.byType(TextField), 'city');
      await settle(tester);
      await tapNav(tester, 'Sets');
      await tapNav(tester, 'Songs');
      expect(find.text('City Vibes'), findsOneWidget);
      expect(find.text('Open Skies'), findsNothing);
      await close(tester);
    });

    testWidgets('no area navigation above a song, and back again',
        (tester) async {
      await start(tester);
      await tapNav(tester, 'Songs');
      await tester.tap(find.text('Northern Lights'));
      await settle(tester);
      expect(find.byType(NavigationBar), findsNothing);
      expect(title(tester), 'Northern Lights');
      await tester.tap(find.byType(BackButton));
      await settle(tester);
      expect(find.widgetWithText(AppBar, 'Library'), findsOneWidget);
      await close(tester);
    });

    testWidgets('the rail replaces the bar on wide screens', (tester) async {
      await start(tester, size: const Size(1024, 768));
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      await close(tester);
    });

    testWidgets('addresses of earlier versions still work', (tester) async {
      await start(tester);
      for (final (old, now) in [
        ('/profile', '/home/settings'),
        ('/collaborate/setlists', '/setlists'),
        ('/collaborate/setlists/$setId', '/setlists/$setId'),
        ('/join/abc', '/collaborate/connect?link=abc'),
      ]) {
        final target = await router.routeInformationParser
            .parseRouteInformationWithDependencies(
          RouteInformation(uri: Uri.parse(old)),
          tester.element(find.byType(Scaffold).first),
        );
        expect('${target.uri}', now);
      }
      await close(tester);
    });
  });

  group('home', () {
    testWidgets('shows the current set and starts it', (tester) async {
      await start(tester);
      expect(find.text('Sommerkonzert'), findsOneWidget);
      expect(find.text('3 songs'), findsOneWidget);
      await close(tester);
    });

    testWidgets('lists the songs opened last, the latest first',
        (tester) async {
      await start(tester);
      expect(find.text('Songs you open will be listed here.'), findsOneWidget);
      for (final id in [songs[0], songs[2]]) {
        router.go('/songs/$id');
        await settle(tester);
      }
      router.go('/home');
      await settle(tester);
      expect(prefs.getStringList('recent_songs'), [songs[2], songs[0]]);
      expect(
        tester.getTopLeft(find.text('Open Skies')).dy,
        lessThan(tester.getTopLeft(find.text('Northern Lights')).dy),
      );
      await close(tester);
    });

    test('the current set is the next dated one, else the last changed', () {
      Setlist set(String id,
              {DateTime? gig, int changed = 0, bool pinned = false}) =>
          Setlist(
            template: false,
            id: id,
            archived: false,
            pinned: pinned,
            inLibrary: false,
            workspaceId: 'local',
            name: id,
            gigDate: gig,
            updatedAt: DateTime(2026, 1, 1 + changed),
            deleted: false,
            dirty: false,
            revision: 0,
          );
      final now = DateTime(2026, 6, 10, 23);
      final past = set('past', gig: DateTime(2026, 6, 9), changed: 9);
      final today = set('today', gig: DateTime(2026, 6, 10, 19));
      final later = set('later', gig: DateTime(2026, 7));
      final none = set('none', changed: 5);
      expect(currentSetlist([later, past, today, none], now)?.id, 'today');
      expect(currentSetlist([past, none], now)?.id, 'past');
      final pinned = set('pinned', pinned: true);
      expect(currentSetlist([past, none, pinned], now)?.id, 'pinned');
      expect(currentSetlist([later, pinned], now)?.id, 'later');
      expect(currentSetlist(const [], now), isNull);
    });
  });

  testWidgets('the library shows only the formats that are there',
      (tester) async {
    await SongRepository(db)
        .addAttachment(songId: songs[1], kind: 'pdf', title: 'x.pdf');
    await start(tester);
    await tapNav(tester, 'Songs');
    expect(find.byType(FormatChip), findsNWidgets(4));
    expect(find.text('CP'), findsNWidgets(3));
    expect(find.text('PDF'), findsOneWidget);
    expect(find.text('XML'), findsNothing);
    await close(tester);
  });

  test('only directives are no text', () {
    expect(hasChordProText('{title: A}\n\n# note\n{key: G}'), isFalse);
    expect(hasChordProText('{title: A}\n[G]Hello'), isTrue);
  });

  testWidgets('a song with notes only opens with the notes', (tester) async {
    final id = await SongRepository(db).importSongScore(
      const SongScore(parts: []),
      fallbackTitle: 'Notes',
    );
    await SongRepository(db).updateSong(
        id, const SongsCompanion(bodyChordPro: Value('{title: Notes}')));
    await start(tester);
    router.go('/songs/$id');
    await settle(tester);
    expect(
      DefaultTabController.of(tester.element(find.byType(TabBarView))).index,
      SongTab.score.index,
    );
    await close(tester);
  });

  testWidgets("a song's menu puts it on the practice list", (tester) async {
    await start(tester);
    await tapNav(tester, 'Songs');
    await tester.longPress(find.text('City Vibes'));
    await settle(tester);
    await tester.tap(find.text('Add to practice list'));
    await settle(tester);
    await tapNav(tester, 'Practice');
    expect(find.text('City Vibes'), findsWidgets);
    expect(find.text('New'), findsOneWidget);
    await close(tester);
  });

  group('practice list', () {
    test('keeps the order, takes a song once, forgets removed ones', () async {
      final repo = PracticeListRepository(db);
      await repo.add([songs[1], songs[0]]);
      await repo.add([songs[0], songs[2]]);
      expect(await repo.watchSongIds().first, [songs[1], songs[0], songs[2]]);
      await repo.remove(songs[1]);
      await repo.add([songs[1]]);
      expect(await repo.watchSongIds().first, [songs[0], songs[2], songs[1]]);
    });

    testWidgets('a session with a song shows its music and its tempo',
        (tester) async {
      await start(tester);
      router.go('/practice/session?songId=${songs[0]}');
      await settle(tester);
      expect(title(tester), 'Northern Lights');
      expect(find.text('Am7'), findsOneWidget);
      expect(find.text('92 BPM'), findsOneWidget);
      await close(tester);
    });

    test('an own target tempo, else the one of the song', () async {
      final repo = PracticeListRepository(db);
      await repo.add([songs[0], songs[1]]);
      expect(await repo.tempoOf(songs[0]), isNull);
      await repo.setTempo(songs[0], 80);
      expect(await repo.watchTempos().first, {songs[0]: 80});
      // The song itself keeps its tempo.
      expect((await SongRepository(db).getSong(songs[0]))!.bpm, 92);
      await repo.setTempo(songs[0], null);
      expect(await repo.tempoOf(songs[0]), isNull);
      // Taken off the list, the wish is gone too.
      await repo.setTempo(songs[1], 70);
      await repo.remove(songs[1]);
      await repo.add([songs[1]]);
      expect(await repo.tempoOf(songs[1]), isNull);
    });

    testWidgets('the target tempo is chosen in the menu and used',
        (tester) async {
      await PracticeListRepository(db).add([songs[0]]);
      await start(tester);
      await tapNav(tester, 'Practice');
      expect(find.text('♩ = 92'), findsOneWidget);
      Future<void> enter(String text) async {
        await tester.tap(find.byTooltip('More actions'));
        await settle(tester);
        await tester.tap(find.text('Target tempo'));
        await settle(tester);
        await tester.enterText(
            find.descendant(
                of: find.byType(AlertDialog), matching: find.byType(TextField)),
            text);
        await tester.tap(find.text('Save'));
        await settle(tester);
      }

      await enter('900');
      expect(find.text('Please 20 to 300 BPM'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      await enter('76');
      expect(find.text('♩ = 76'), findsOneWidget);
      router.go('/practice/session?songId=${songs[0]}');
      await settle(tester);
      expect(find.text('76 BPM'), findsOneWidget);
      router.go('/practice');
      await settle(tester);
      await enter('');
      expect(find.text('♩ = 92'), findsOneWidget);
      await close(tester);
    });

    testWidgets('continues where one stopped last', (tester) async {
      await PracticeListRepository(db).add([songs[0], songs[1]]);
      await PracticeRepository(db).logSession(
        startedAt: DateTime.now(),
        durationSeconds: 120,
        songId: songs[1],
      );
      await start(tester);
      await tapNav(tester, 'Practice');
      await tester.tap(find.text('Continue'));
      await settle(tester);
      expect(title(tester), 'City Vibes');
      await close(tester);
    });
  });

  // Every page of the design on a narrow phone, with doubled text, dark, and
  // on wide screens: an overflow or an exception fails the test.
  for (final (name, size, text, mode, lang) in [
    for (final (name, size, text, mode) in [
      ('phone', const Size(375, 760), 1.0, ThemeMode.light),
      ('small phone', const Size(320, 568), 1.0, ThemeMode.dark),
      ('large text', const Size(375, 760), 2.0, ThemeMode.light),
      ('phone, landscape', const Size(760, 375), 1.0, ThemeMode.light),
      ('tablet', const Size(1180, 820), 1.0, ThemeMode.light),
      ('tablet, large text', const Size(820, 1180), 2.0, ThemeMode.dark),
    ]) (name, size, text, mode, null),
    // Longer words than in English. Both at once is the worst case.
    for (final lang in ['de', 'es', 'fr', 'it']) ...[
      ('small phone, $lang', const Size(320, 568), 1.0, ThemeMode.dark, lang),
      ('small phone, large text, $lang', const Size(320, 568), 2.0,
          ThemeMode.light, lang),
      ('tablet, $lang', const Size(1180, 820), 1.0, ThemeMode.light, lang),
    ],
  ]) {
    testWidgets('all pages fit: $name', (tester) async {
      await PracticeListRepository(db).add(songs);
      await PracticeRepository(db).logSession(
          startedAt: DateTime.now(), durationSeconds: 3700, songId: songs[0]);
      final version = await SongRepository(db)
          .createVersion(songId: songs[0], name: 'Gottesdienst');
      final joined = await joinedSong(db);
      final (:event, :rehearsal, :poll, :group) = await groupDates(db);
      await start(tester, size: size, text: text, mode: mode, lang: lang);
      final l10n = lookupAppLocalizations(Locale(lang ?? 'en'));
      final problems = <String>[];
      final before = FlutterError.onError;
      var page = '';
      FlutterError.onError = (d) => problems.add('$page: ${d.exception} '
          '${RegExp(r'lib/\S+').firstMatch('$d')?.group(0)}');
      for (final path in _pages(
          song: songs[0], version: version, joined: joined, set: setId,
          event: event, rehearsal: rehearsal, poll: poll, group: group,
          shared: await sharedSong(db))) {
        page = path
            .replaceAll(songs[0], 'x')
            .replaceAll(setId, 'x')
            .replaceAll(version, 'v');
        router.go(path);
        await settle(tester);
        if (path == '/practice') {
          await tester.tap(find.text(l10n.historyTitle));
          await settle(tester);
          if (lang == null) expect(find.text('1h 01m'), findsWidgets);
        }
      }
      FlutterError.onError = before;
      await close(tester);
      expect(problems.toSet(), isEmpty);
    });
  }

  // Screen readers, fingers and the keyboard: on every page every button has a
  // name, is big enough, and can be reached with the Tab key.
  testWidgets('every page can be used without seeing or touching',
      (tester) async {
    final semantics = tester.ensureSemantics();
    final version = await SongRepository(db)
        .createVersion(songId: songs[0], name: 'Gottesdienst');
    final joined = await joinedSong(db);
    final (:event, :rehearsal, :poll, :group) = await groupDates(db);
    await start(tester);
    final problems = <String>[];
    for (final path in _pages(
        song: songs[0], version: version, joined: joined, set: setId,
        event: event, rehearsal: rehearsal, poll: poll, group: group,
          shared: await sharedSong(db))) {
      router.go(path);
      await settle(tester);
      for (final (name, guide) in <(String, AccessibilityGuideline)>[
        ('Namen', labeledTapTargetGuideline),
        // Seven days side by side are narrower than 48 on a phone.
        if (path != '/collaborate/events')
          ('Größe', androidTapTargetGuideline),
      ]) {
        final r = await guide.evaluate(tester);
        if (!r.passed) {
          problems.add('$path $name: '
              '${r.reason?.split('\n').take(2).join(' ')}');
        }
      }
      // The Tab key goes from one thing to the next.
      final seen = <FocusNode>{};
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        if (FocusManager.instance.primaryFocus case final f?) seen.add(f);
      }
      if (seen.isEmpty) problems.add('$path: Tab');
      tester.takeException();
    }
    semantics.dispose();
    await close(tester);
    printOnFailure(problems.join('\n'));
    expect(problems, isEmpty);
  });

  testWidgets('the stage fills the screen with a short song', (tester) async {
    await start(tester, size: const Size(1180, 800));
    router.go('/setlists/$setId/run');
    await settle(tester);
    expect(tester.getRect(find.byType(StageScreen)),
        const Rect.fromLTRB(264, 0, 1180, 800));
    // Everything is in sight: nothing to scroll, but a size to choose.
    expect(find.byType(Slider), findsNothing);
    expect(
        tester.getBottomRight(find.byIcon(LucideIcons.plus).last).dy,
        greaterThan(700));
    // Another song from the running order at the side.
    await tester.tap(find.text('City Vibes'));
    await settle(tester);
    expect(find.text('2 / 3'), findsOneWidget);
    await close(tester);
  });

  test('texts have enough contrast in both themes', () {
    double ratio(Color a, Color b) {
      final x = a.computeLuminance() + 0.05;
      final y = b.computeLuminance() + 0.05;
      return x > y ? x / y : y / x;
    }

    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final s = theme.colorScheme;
      final p = theme.extension<AppPalette>()!;
      final pages = [theme.scaffoldBackgroundColor, s.surface];
      for (final page in pages) {
        for (final c in [
          s.onSurface, s.primary, s.tertiary, s.error, p.muted, p.success, //
          p.warning,
        ]) {
          expect(ratio(c, page), greaterThanOrEqualTo(4.5),
              reason: '$c on $page');
        }
      }
      for (final (c, on) in [
        (s.onPrimary, s.primary),
        (s.onSecondary, s.secondary),
        (s.onSecondaryContainer, s.secondaryContainer),
        (p.muted, p.surfaceAlt),
        (Colors.white, AppColors.primary),
        (Colors.white, AppColors.primaryDark),
        (AppColors.ink, AppColors.gold),
      ]) {
        expect(ratio(c, on), greaterThanOrEqualTo(4.5), reason: '$c on $on');
      }
    }
  });
}
