import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

/// Same harness as the songs-screen test: in-memory drift, mock prefs, app
/// localizations and reduce-motion.
Widget harness(AppDatabase db, SharedPreferences prefs, Widget child,
        {FileStore? files, List<Override> overrides = const []}) =>
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
        if (files != null) fileStoreProvider.overrideWithValue(files),
        ...overrides,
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

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 5));
  }

  testWidgets('shows the empty state with no setlists', (tester) async {
    await tester.pumpWidget(harness(db, prefs, const SetlistsScreen()));
    await tester.pump();

    expect(find.text('No setlists yet'), findsOneWidget);
    await settle(tester);
  });

  testWidgets('lists created setlists', (tester) async {
    final repo = SetlistRepository(db);
    await repo.createSetlist(name: 'Sunday Service');
    await repo.createSetlist(name: 'Summer Gig');

    await tester.pumpWidget(harness(db, prefs, const SetlistsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Sunday Service'), findsOneWidget);
    expect(find.text('Summer Gig'), findsOneWidget);
    await settle(tester);
  });

  Future<void> choose(WidgetTester tester, String set, String entry) async {
    await tester.tap(find.descendant(
        of: find.widgetWithText(SetlistTile, set),
        matching: find.byTooltip('More actions')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(entry).last);
    await tester.pumpAndSettle();
  }

  testWidgets('a pinned set comes first', (tester) async {
    final repo = SetlistRepository(db);
    await repo.createSetlist(name: 'A');
    await repo.createSetlist(name: 'B');
    await tester.pumpWidget(harness(db, prefs, const SetlistsScreen()));
    await tester.pumpAndSettle();
    await choose(tester, 'B', 'Pin');
    expect(tester.getTopLeft(find.text('B')).dy,
        lessThan(tester.getTopLeft(find.text('A')).dy));
    await choose(tester, 'B', 'Unpin');
    expect(tester.getTopLeft(find.text('B')).dy,
        greaterThan(tester.getTopLeft(find.text('A')).dy));
    await settle(tester);
  });

  testWidgets('an archived set is only in the archive, and comes back',
      (tester) async {
    final repo = SetlistRepository(db);
    await repo.createSetlist(name: 'A');
    await repo.createSetlist(name: 'B');
    await tester.pumpWidget(harness(db, prefs, const SetlistsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Archive'), findsNothing);
    await choose(tester, 'B', 'Archive');
    expect(find.text('B'), findsNothing);
    expect(find.text('“B” is in the archive.'), findsOneWidget);
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(find.text('B'), findsOneWidget);
    expect(find.text('A'), findsNothing);
    await choose(tester, 'B', 'Take out of the archive');
    // The archive is empty and gone; the list shows both.
    expect(find.text('Archive'), findsNothing);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
    await settle(tester);
  });

  testWidgets('taking the archiving back', (tester) async {
    final repo = SetlistRepository(db);
    await repo.createSetlist(name: 'A');
    await tester.pumpWidget(harness(db, prefs, const SetlistsScreen()));
    await tester.pumpAndSettle();
    await choose(tester, 'A', 'Archive');
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('A'), findsOneWidget);
    await settle(tester);
  });
}
