import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

/// Same harness as the songs-screen test: in-memory drift, mock prefs, app
/// localizations and reduce-motion.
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
}
