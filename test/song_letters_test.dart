// The library by title and by artist, with a line for each letter to jump by.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_letters.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/songs_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';


/// The whole screen counts, so not the harness of the other tests: it says
/// that the screen has no size.
Widget app(AppDatabase db, SharedPreferences prefs, Widget page) => ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: page,
      ),
    );

void main() {
  test('letters and order', () {
    String l(String s) => letterOf(sortKey(s));
    expect([for (final s in ['Ähre', 'Ähre', 'éclair', "'O sole mio", '  zu', 'ßa', 'Žal', 'Мир']) l(s)],
        ['A', 'A', 'E', 'O', 'Z', 'S', 'Z', 'М']);
    expect((l('99 Luftballons'), l('???'), l('')), ('#', '#', ''));
    final names = ['', 'Zug', '99', 'Öl', 'Oma', 'Ofen', 'ära', 'Art'];
    names.sort((a, b) => compareSortKeys(sortKey(a), sortKey(b)));
    expect(names, ['ära', 'Art', 'Ofen', 'Öl', 'Oma', 'Zug', '99', '']);
  });

  late AppDatabase db;
  late SharedPreferences prefs;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    final repo = SongRepository(db);
    // 20 titles each for A to T; the artists run the other way.
    for (var i = 0; i < 400; i++) {
      final letter = String.fromCharCode(65 + i ~/ 20);
      final n = '${i % 20}'.padLeft(2, '0');
      await repo.createSong(
        title: '$letter-Lied $n',
        artist: i == 5 ? null : 'Interpret ${String.fromCharCode(84 - i ~/ 20)}',
      );
    }
    await repo.createSong(title: '99 Ballons', artist: 'Älter');
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  double top(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  for (final (name, size, text) in [
    ('phone', const Size(390, 800), 1.0),
    ('small phone with large text', const Size(320, 640), 2.0),
  ]) {
    testWidgets('jumping to a letter is exact, $name', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(app(db, prefs, const SongsScreen()));
      await settle(tester);
      expect(find.text('A'), findsOneWidget);
      final first = top(tester, 'A');

      // By the line …
      await tester.tap(find.text('A'));
      await settle(tester);
      // … only letters that occur.
      expect(find.widgetWithText(OutlinedButton, 'U'), findsNothing);
      expect(find.widgetWithText(OutlinedButton, '#'), findsOneWidget);
      await tester.ensureVisible(find.widgetWithText(OutlinedButton, 'M'));
      await tester.tap(find.widgetWithText(OutlinedButton, 'M'));
      await settle(tester);
      expect(top(tester, 'M'), first);
      expect(find.text('M-Lied 00'), findsOneWidget);

      // Upwards the list goes on in the right order.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 150));
      await settle(tester);
      expect(find.text('L-Lied 19'), findsOneWidget);
      expect(top(tester, 'L-Lied 19'), lessThan(top(tester, 'M')));

      // … and by the button.
      await tester.tap(find.byTooltip('Sort and jump'));
      await settle(tester);
      await tester.ensureVisible(find.widgetWithText(OutlinedButton, 'M'));
      await tester.tap(find.widgetWithText(OutlinedButton, 'M'));
      await settle(tester);
      expect(top(tester, 'M'), first);

      // A search begins at its own top.
      await tester.enterText(find.byType(TextField).first, 'Lied 07');
      await settle(tester);
      expect(top(tester, 'A'), first);
      expect(find.text('A-Lied 07'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
    });
  }

  testWidgets('by artist, songs without one last', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(db, prefs, const SongsScreen()));
    await settle(tester);
    await tester.tap(find.byTooltip('Sort and jump'));
    await settle(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Artist'));
    await settle(tester);
    expect(find.widgetWithText(OutlinedButton, 'I'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'M'), findsNothing);
    await tester.tap(find.widgetWithText(OutlinedButton, 'No artist'));
    await settle(tester);
    expect(find.text('No artist'), findsOneWidget);
    expect(find.text('A-Lied 05'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('as tiles', (tester) async {
    tester.view.physicalSize = const Size(700, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(db, prefs, const SongsScreen()));
    await settle(tester);
    await tester.tap(find.byTooltip('Sort'));
    await settle(tester);
    await tester.tap(find.text('Grid'));
    await settle(tester);
    expect(top(tester, 'A-Lied 00'), top(tester, 'A-Lied 02'));
    await tester.tap(find.text('A'));
    await settle(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'K'));
    await settle(tester);
    expect(find.text('K-Lied 00'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
