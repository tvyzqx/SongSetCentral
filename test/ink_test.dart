// Pen marks: stored on this device, per PDF and per view of the notes.
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/db/db_backup.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/widgets/ink_view.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const target = (id: 'pdf/a', songId: 's');
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  ProviderContainer open([AppDatabase? other]) {
    final c = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(other ?? db),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  Future<InkNotifier> load(ProviderContainer c, [InkTarget t = target]) async {
    c.listen(inkProvider(t), (_, _) {});
    for (var i = 0; i < 100 && !c.read(inkProvider(t)).loaded; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    return c.read(inkProvider(t).notifier);
  }

  InkStroke line(int page, double y, [InkTool tool = InkTool.red]) =>
      InkStroke(anchor: page, tool: tool, points: [0.1, y, 0.5, y]);

  test('strokes come back after closing the page', () async {
    var c = open();
    final ink = await load(c);
    ink.add(line(1, 0.2));
    ink.add(line(2, 0.3, InkTool.marker));
    await ink.saved;
    c.dispose();
    c = open();
    await load(c);
    final strokes = c.read(inkProvider(target)).strokes;
    expect([for (final s in strokes) (s.anchor, s.tool, s.points.length)],
        [(1, InkTool.red, 4), (2, InkTool.marker, 4)]);
    // Another file, other marks.
    const other = (id: 'pdf/b', songId: 's');
    await load(c, other);
    expect(c.read(inkProvider(other)).strokes, isEmpty);
  });

  test('undo takes back drawing, erasing and deleting everything', () async {
    final c = open();
    final ink = await load(c);
    List<int> pages() =>
        [for (final s in c.read(inkProvider(target)).strokes) s.anchor];
    ink.add(line(1, 0.1));
    ink.add(line(2, 0.1));
    ink.change([line(2, 0.1)]);
    ink.clear();
    expect(pages(), isEmpty);
    ink.undo();
    expect(pages(), [2]);
    ink.undo();
    expect(pages(), [1, 2]);
    ink.undo();
    ink.undo();
    expect(pages(), isEmpty);
    expect(c.read(inkProvider(target)).canUndo, isFalse);
    ink.undo();
    await ink.saved;
    expect(await db.select(db.inkLayers).get(), isEmpty);
  });

  test('nothing is drawn before the marks are there', () async {
    final first = open();
    final ink = await load(first);
    ink.add(line(1, 0.1));
    await ink.saved;
    final c = open();
    c.listen(inkProvider(target), (_, _) {});
    final early = c.read(inkProvider(target).notifier)
      ..use(InkTool.red)
      ..add(line(9, 0.9));
    expect(c.read(inkProvider(target)).tool, isNull);
    await load(c);
    await early.saved;
    expect((await db.select(db.inkLayers).get()).single.strokesJson,
        contains('"a":1'));
  });

  test('notes: other parts or another version are other marks', () {
    final a = scoreInk('s', null, ['P2', 'P1']);
    expect(a, scoreInk('s', null, ['P1', 'P2']));
    expect(a, isNot(scoreInk('s', null, ['P1'])));
    expect(a, isNot(scoreInk('s', 'v', ['P1', 'P2'])));
  });

  test('what cannot be read is no error', () {
    expect(InkStroke.decode('kaputt'), isEmpty);
    expect(
        InkStroke.decode('[{"a":1,"t":"laser","p":[1,2]},{"a":1,"t":"red",'
            '"p":[1]},7,{"a":3,"x":0.5,"t":"blue","p":[1,2.5]}]')
            .single
            .toJson(),
        {'a': 3, 'x': 0.5, 't': 'blue', 'p': [1.0, 2.5]});
  });

  test('they are in the backup, and the table comes with the update',
      () async {
    final dir = Directory.systemTemp.createTempSync('ssc_ink');
    addTearDown(() => dir.deleteSync(recursive: true));
    final old = AppDatabase(NativeDatabase(
        File('test/data/bestand_v4.sqlite').copySync('${dir.path}/db.sqlite')));
    addTearDown(old.close);
    final ink = await load(open(old));
    ink.add(line(1, 0.4));
    await ink.saved;
    final backup =
        await DatabaseBackup(old, files: MemoryFileStore()).exportToJson();
    expect(backup, contains('ink_layers'));
    expect(backup, contains('pdf/a'));
  });

  group('drawing', () {
    late ProviderContainer c;

    Future<void> show(WidgetTester tester) async {
      c = open();
      await tester.pumpWidget(UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: AppTheme.light(),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: Column(
              children: [
                Expanded(
                  child: ListView(
                    children: const [
                      SizedBox(
                          height: 900, child: InkPage(target: target, page: 1)),
                    ],
                  ),
                ),
                const InkBar(target: target),
              ],
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    List<InkStroke> strokes() => c.read(inkProvider(target)).strokes;

    Future<void> draw(WidgetTester tester, Offset from, Offset by,
        {PointerDeviceKind kind = PointerDeviceKind.touch}) async {
      final g = await tester.startGesture(from, kind: kind);
      for (var i = 0; i < 5; i++) {
        await g.moveBy(by / 5);
      }
      await g.up();
      await tester.pumpAndSettle();
    }

    double scrolled(WidgetTester tester) => tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;

    testWidgets('a finger scrolls until a pen is chosen, then it draws',
        (tester) async {
      await show(tester);
      await draw(tester, const Offset(300, 400), const Offset(0, -100));
      expect(strokes(), isEmpty);
      expect(scrolled(tester), greaterThan(0));
      final before = scrolled(tester);

      await tester.tap(find.text('Annotate'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Blue pen'));
      await tester.pumpAndSettle();
      await draw(tester, const Offset(100, 100), const Offset(200, 100));
      expect(scrolled(tester), before);
      expect(strokes().single.tool, InkTool.blue);
      expect(strokes().single.points.length, greaterThan(6));

      // A tap is a dot, and the eraser takes what it touches.
      await tester.tapAt(const Offset(500, 300));
      await tester.pumpAndSettle();
      expect(strokes(), hasLength(2));
      await tester.tap(find.byTooltip('Eraser'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(500, 300));
      await tester.pumpAndSettle();
      expect(strokes().single.tool, InkTool.blue);

      await tester.tap(find.byTooltip('Delete all annotations'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete all annotations').last);
      await tester.pumpAndSettle();
      expect(strokes(), isEmpty);
      await tester.tap(find.byTooltip('Undo'));
      await tester.pumpAndSettle();
      expect(strokes(), hasLength(1));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Annotate'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
    });

    testWidgets('with a pen in use, fingers move the page', (tester) async {
      await show(tester);
      await tester.tap(find.text('Annotate'));
      await tester.pumpAndSettle();
      await draw(tester, const Offset(100, 100), const Offset(200, 50),
          kind: PointerDeviceKind.stylus);
      expect(strokes(), hasLength(1));
      await draw(tester, const Offset(300, 400), const Offset(0, -100));
      expect(strokes(), hasLength(1));
      expect(scrolled(tester), greaterThan(0));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
    });
  });
}
