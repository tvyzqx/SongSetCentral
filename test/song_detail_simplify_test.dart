import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/song_detail_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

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
  late String songId;
  const body = '{title: T}\n[Am7]Hello [D/F#]world';

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    songId = await SongRepository(db).createSong(title: 'T', bodyChordPro: body);
    await (db.update(db.songs)..where((s) => s.id.equals(songId)))
        .write(const SongsCompanion(songKey: Value('C')));
  });
  tearDown(() => db.close());

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
        harness(db, prefs, SongDetailScreen(songId: songId)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // The settings are in a sheet, so that the music has the page.
    expect(find.byType(FilterChip), findsNothing);
    await tester.tap(find.byTooltip('View and key'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> tapChip(WidgetTester tester, String label) async {
    await tester.tap(find.widgetWithText(FilterChip, label));
    await tester.pump();
  }

  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 5));
  }

  testWidgets('simplify chip: default off, on, off, stored song unchanged',
      (tester) async {
    await open(tester);
    expect(find.text('Am7'), findsOneWidget);
    expect(find.text('D/F#'), findsOneWidget);
    expect(tester.widget<FilterChip>(find.widgetWithText(FilterChip, 'Simplify')).selected,
        isFalse);

    await tapChip(tester, 'Simplify');
    expect(find.text('Am'), findsOneWidget);
    expect(find.text('D'), findsOneWidget);
    expect(find.text('Am7'), findsNothing);
    expect(find.text('D/F#'), findsNothing);

    await tapChip(tester, 'Simplify');
    expect(find.text('Am7'), findsOneWidget);
    expect(find.text('D/F#'), findsOneWidget);

    final stored = await (db.select(db.songs)
          ..where((s) => s.id.equals(songId)))
        .getSingle();
    expect(stored.bodyChordPro, body);
    await dispose(tester);
  });

  testWidgets('simplify combines with transpose', (tester) async {
    await open(tester);
    await tapChip(tester, 'Simplify');
    await tester.tap(find.byTooltip('Transpose up'));
    await tester.pump();
    expect(find.text('A#m'), findsOneWidget);
    expect(find.text('D#'), findsOneWidget);
    await dispose(tester);
  });

  testWidgets('simplify combines with Nashville', (tester) async {
    await open(tester);
    await tapChip(tester, 'Simplify');
    await tapChip(tester, 'Nashville');
    expect(find.text('6m'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    await dispose(tester);
  });
}
