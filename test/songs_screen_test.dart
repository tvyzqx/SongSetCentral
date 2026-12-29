import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/songs_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

/// Wraps a screen with an in-memory drift DB, mock prefs, the app's
/// localizations and reduce-motion (so flutter_animate entrances don't leave
/// pending timers).
Widget harness(AppDatabase db, SharedPreferences prefs, Widget child) =>
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
      ],
      child: MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: child,
        ),
      ),
    );

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });
  tearDown(() => db.close());

  // Tearing down the screen cancels its drift stream subscriptions, which
  // schedule a zero-duration cleanup timer; flush it so the test framework's
  // "no pending timers" invariant is satisfied.
  Future<void> settle(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 5));
  }

  testWidgets('shows the empty state when the library has no songs',
      (tester) async {
    await tester.pumpWidget(harness(db, prefs, const SongsScreen()));
    await tester.pump(); // let the (empty) drift stream emit

    expect(find.text('No songs yet'), findsOneWidget);
    await settle(tester);
  });

  testWidgets('lists seeded songs by title', (tester) async {
    final repo = SongRepository(db);
    await repo.createSong(title: 'Wonderwall', artist: 'Oasis');
    await repo.createSong(title: 'Africa', artist: 'Toto');

    await tester.pumpWidget(harness(db, prefs, const SongsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Wonderwall'), findsOneWidget);
    expect(find.text('Africa'), findsOneWidget);
    await settle(tester);
  });

  testWidgets('search filters the visible songs', (tester) async {
    final repo = SongRepository(db);
    await repo.createSong(title: 'Wonderwall', artist: 'Oasis');
    await repo.createSong(title: 'Africa', artist: 'Toto');

    await tester.pumpWidget(harness(db, prefs, const SongsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.enterText(find.byType(TextField).first, 'africa');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Africa'), findsOneWidget);
    expect(find.text('Wonderwall'), findsNothing);
    await settle(tester);
  });

  // Nobody has opened the sets since the app began: nothing listens to them.
  for (final there in [true, false]) {
    testWidgets('the menu adds a song to ${there ? 'a' : 'a new'} set',
        (tester) async {
      await SongRepository(db).createSong(title: 'Africa', artist: 'Toto');
      final sets = SetlistRepository(db);
      if (there) await sets.createSetlist(name: 'Sommerfest');
      Future<void> go() async {
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 60));
        }
      }

      await tester.pumpWidget(harness(db, prefs, const SongsScreen()));
      await go();
      await tester.longPress(find.text('Africa').first);
      await go();
      await tester.ensureVisible(find.text('Add to a setlist'));
      await tester.tap(find.text('Add to a setlist'));
      await go();
      if (there) {
        await tester.tap(find.text('Sommerfest'));
      } else {
        await tester.tap(find.text('New setlist'));
        await go();
        await tester.enterText(find.byType(TextField).last, 'Sommerfest');
        await tester.tap(find.text('Save'));
      }
      await go();
      final set = (await tester
              .runAsync(() => db.select(db.setlists).get()))!
          .single;
      expect(set.name, 'Sommerfest');
      expect((await tester.runAsync(() => sets.items(set.id)))!, hasLength(1));
      await settle(tester);
    });
  }
}
