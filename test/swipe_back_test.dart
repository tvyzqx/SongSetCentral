// Going back by swiping from the edge on the iPhone, and not losing input.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/routing/app_router.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/rehearsals/data/rehearsal_repository.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/song_editor_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

class _NoSync extends SyncController {
  @override
  Map<String, SyncState> build() => const {};
}

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;
  late GoRouter router;
  late String song;
  late String set;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({'song_rights_read': 1});
    prefs = await SharedPreferences.getInstance();
    song = await SongRepository(db)
        .createSong(title: 'Lied', bodyChordPro: '[G]Hallo');
    await SongRepository(db)
        .updateSong(song, const SongsCompanion(songKey: Value('G')));
    set = await SetlistRepository(db).createSetlist(name: 'Konzert');
    await SetlistRepository(db).addSong(set, song);
    await RehearsalRepository(db).createRehearsal(title: 'Probe');
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> start(WidgetTester tester, {bool reduceMotion = false}) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
        syncControllerProvider.overrideWith(_NoSync.new),
      ],
      child: Consumer(builder: (context, ref, _) {
        router = ref.watch(appRouterProvider);
        return MaterialApp.router(
          theme: AppTheme.light(),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: reduceMotion),
            child: child!,
          ),
        );
      }),
    ));
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  String place() => router.routerDelegate.currentConfiguration.uri.path;

  Future<void> swipe(WidgetTester tester, {double by = 300}) async {
    final finger = await tester.startGesture(const Offset(4, 400));
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(Offset(by / 10, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await settle(tester);
  }

  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

  for (final still in [false, true]) {
    testWidgets('every page above the areas goes back${still ? ', without motion' : ''}',
        variant: ios, (tester) async {
      await start(tester, reduceMotion: still);
      final version = await SongRepository(db)
          .createVersion(songId: song, name: 'Gottesdienst');
      for (final (from, page) in [
        ('/home', '/home/settings'),
        ('/home/settings', '/home/settings/appearance'),
        ('/songs', '/songs/import'),
        ('/songs', '/songs/$song'),
        ('/songs/$song', '/songs/$song/details'),
        ('/songs/$song', '/songs/$song/edit'),
        ('/songs/$song', '/songs/$song/version/$version'),
        ('/songs/$song', '/songs/$song/stage'),
        ('/setlists', '/setlists/$set'),
        ('/setlists/$set', '/setlists/$set/run'),
        ('/practice', '/practice/session'),
        ('/practice', '/practice/progress'),
        ('/practice', '/practice/achievements'),
        ('/collaborate', '/collaborate/connect'),
        ('/collaborate', '/collaborate/events'),
        ('/collaborate', '/collaborate/rehearsals'),
        ('/collaborate/polls', '/collaborate/polls/new'),
      ]) {
        router.go(page);
        await settle(tester);
        expect(place(), page);
        await swipe(tester);
        expect(place(), from, reason: page);
      }
      await close(tester);
    });
  }

  testWidgets('a short swipe stays on the page', variant: ios, (tester) async {
    await start(tester);
    router.go('/songs/$song');
    await settle(tester);
    await swipe(tester, by: 60);
    expect(place(), '/songs/$song');
    await close(tester);
  });

  testWidgets('elsewhere the edge does nothing',
      variant: TargetPlatformVariant.only(TargetPlatform.android),
      (tester) async {
    await start(tester);
    router.go('/songs/$song/details');
    await settle(tester);
    await swipe(tester);
    expect(place(), '/songs/$song/details');
    await close(tester);
  });

  testWidgets('unsaved input is not swiped away, the arrow asks',
      variant: ios, (tester) async {
    await start(tester);
    router.go('/songs/$song/edit');
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Neuer Titel');
    await settle(tester);
    await swipe(tester);
    expect(find.byType(SongEditorScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await settle(tester);
    expect(find.text('Neuer Titel'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.tap(find.text('Discard'));
    await settle(tester);
    expect(find.byType(SongEditorScreen), findsNothing);
    expect((await SongRepository(db).getSong(song))!.title, 'Lied');
    await close(tester);
  });

  testWidgets('saving is not asked about', variant: ios, (tester) async {
    await start(tester);
    router.go('/songs/$song/edit');
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Neuer Titel');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.byType(SongEditorScreen), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect((await SongRepository(db).getSong(song))!.title, 'Neuer Titel');
    await close(tester);
  });
}
