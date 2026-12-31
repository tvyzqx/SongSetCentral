// Stamps, text and widths on pages, the pen on the stage, jumps, and margins
// of single pages.
import 'dart:ui' show PictureRecorder;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/ink_stamps.dart';
import 'package:songsetcentral/features/songs/data/sheet_source.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/pages_screen.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';
import 'package:songsetcentral/features/songs/widgets/ink_view.dart';
import 'package:songsetcentral/features/songs/widgets/stage_pdf.dart';

import 'setlists_screen_test.dart' show harness;
import 'sheet_pages_test.dart' show FakeSheet;

void main() {
  test('stamps, text and widths are stored, plain lines as ever', () {
    const line = InkStroke(anchor: 1, tool: InkTool.red, points: [0, 0, 1, 1]);
    expect(line.toJson().keys, ['a', 'x', 't', 'p']);
    expect(InkStroke.isNewer(line.toJson()), isFalse);
    final all = [
      line,
      const InkStroke(
          anchor: 1, tool: InkTool.blue, points: [0, 0, 1, 1], width: 2),
      InkStroke.at(0.5, 0.4,
          anchor: 2, tool: InkTool.black, stamp: 'coda', size: 1.6),
      InkStroke.at(0.2, 0.1, anchor: 2, tool: InkTool.red, text: 'Langsam\n!'),
    ];
    final again = InkStroke.decode(InkStroke.encode(all));
    expect(InkStroke.encode(again), InkStroke.encode(all));
    expect(again.map((s) => s.placed), [false, false, true, true]);
    expect(again.skip(1).map((s) => InkStroke.isNewer(s.toJson())),
        everyElement(isTrue));
    expect(again[2].passes(0.52, 0.42, 0.01), isTrue);
    expect(again[2].passes(0.6, 0.4, 0.01), isFalse);
    expect(again[3].passes(0.25, 0.1, 0.01), isTrue);
    expect(again[2].moved(0.1, 0, page: 1).toJson(),
        {...again[2].toJson(), 'a': 1, 'p': [0.6, 0.4]});
  });

  test('every stamp can be drawn, an unknown one is no error', () {
    expect(inkStamps.toSet(), hasLength(inkStamps.length));
    final canvas = Canvas(PictureRecorder());
    for (final s in inkStamps) {
      expect(paintStamp(canvas, s, Offset.zero, 30, Colors.red), isTrue,
          reason: s);
    }
    expect(paintStamp(canvas, 'later', Offset.zero, 30, Colors.red), isFalse);
  });

  test('own margins and jumps are stored, and go into a part of a book', () {
    const look = PageLook(
      left: 0.1,
      own: {3: (left: 0.2, top: 0, right: 0, bottom: 0.1)},
      jumps: [
        (from: (page: 4, x: 0.5, y: 0.9), to: (page: 3, x: 0.1, y: 0.2)),
        (from: (page: 4, x: 0.5, y: 0.9), to: (page: 9, x: 0.1, y: 0.2)),
      ],
    );
    final again = PageLook.decode(look.encode());
    expect(again.own, look.own);
    expect(again.jumps, look.jumps);
    expect((again.on(3).left, again.on(4).left), (0.2, 0.1));
    expect(again.plain, isFalse);
    final part = again.part(3, 5);
    expect(part.own.keys, [1]);
    expect(part.jumps.single.from.page, 2);
    expect(part.jumps.single.to.page, 1);
  });

  group('on the screen', () {
    late AppDatabase db;
    late SharedPreferences prefs;
    late SongRepository repo;
    late String id;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repo = SongRepository(db);
      id = await repo.createSong(title: 'Lied');
    });
    tearDown(() => db.close());

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 3; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)));
        for (var k = 0; k < 6; k++) {
          await t.pump(const Duration(milliseconds: 60));
        }
      }
    }

    Future<void> show(WidgetTester t, Widget child,
        [Size size = const Size(390, 844)]) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(harness(db, prefs, child, overrides: [
        sheetPagesProvider.overrideWith((ref, sheet) async {
          final pages =
              SheetPages(FakeSheet(sheet.isPdf ? 6 : sheet.files.length));
          ref.onDispose(pages.dispose);
          return pages;
        }),
      ]));
      await settle(t);
    }

    Future<void> close(WidgetTester t) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    }

    Future<List<InkStroke>> strokes(WidgetTester t, String file) async =>
        (await t.runAsync(() async => InkStroke.decode((await (db
                            .select(db.inkLayers)
                          ..where((l) => l.id.equals('pdf/$file')))
                        .getSingleOrNull())
                    ?.strokesJson ??
                '[]')))!;

    Future<void> tap(WidgetTester t, String tip) async {
      await t.tap(find.byTooltip(tip));
      await settle(t);
    }

    int shown(WidgetTester t) =>
        t.widget<SheetPage>(find.byType(SheetPage)).page;

    testWidgets('the pen on the stage: stamps, text, and no turning by tap',
        (t) async {
      await repo.addAttachment(songId: id, kind: 'pdf', title: 'a.pdf');
      final file = (await t.runAsync(() => repo.attachmentsOf(id)))!.single.id;
      await show(t, StageScreen(songId: id));
      await tap(t, 'Annotate');
      expect(find.byType(InkBar), findsOneWidget);
      final page = t.getRect(find.byType(SheetPage));
      final right = Offset(page.right - 12, page.center.dy);
      await t.tapAt(right);
      await settle(t);
      expect(shown(t), 1);
      expect((await strokes(t, file)).single.points, hasLength(2));

      await tap(t, 'Stamps');
      await t.tap(find.byTooltip('Blue pen').last);
      await settle(t);
      await tap(t, 'Coda');
      await t.tapAt(page.center);
      await settle(t);
      var all = await strokes(t, file);
      expect((all.last.stamp, all.last.tool), ('coda', InkTool.blue));
      expect(all.last.points[0], closeTo(0.5, 0.01));
      // Dragged, not put down once more.
      await t.dragFrom(page.center, const Offset(60, 0));
      await settle(t);
      all = await strokes(t, file);
      expect(all, hasLength(2));
      expect(all.last.points[0], closeTo(0.5 + 60 / page.width, 0.01));

      await tap(t, 'Text');
      final place = page.topLeft + const Offset(100, 60);
      await t.tapAt(place);
      await settle(t);
      await t.enterText(find.byType(TextField), 'Langsam');
      await t.tap(find.text('Apply'));
      await settle(t);
      expect((await strokes(t, file)).last.text, 'Langsam');
      await t.tapAt(place);
      await settle(t);
      await t.enterText(find.byType(TextField), 'Schnell');
      await t.tap(find.text('Apply'));
      await settle(t);
      expect([for (final s in await strokes(t, file)) ?s.text], ['Schnell']);

      await tap(t, 'Next page');
      expect(shown(t), 2);
      expect(find.byType(InkBar), findsOneWidget, reason: 'goes on');
      await t.tap(find.text('Done'));
      await settle(t);
      expect(find.byType(InkBar), findsNothing);
      await t.tapAt(right);
      await settle(t);
      expect(shown(t), 3);
      await close(t);
    });

    testWidgets('two fingers make it larger and leave no line', (t) async {
      await repo.addAttachment(songId: id, kind: 'pdf', title: 'a.pdf');
      final file = (await t.runAsync(() => repo.attachmentsOf(id)))!.single.id;
      await show(t, StageScreen(songId: id));
      await tap(t, 'Annotate');
      final at = t.getCenter(find.byType(SheetPage));
      final wide = t.getSize(find.byType(SheetPage)).width;
      final a = await t.startGesture(at - const Offset(20, 0), pointer: 7);
      await a.moveBy(const Offset(-10, 0));
      final b = await t.startGesture(at + const Offset(20, 0), pointer: 8);
      await a.moveBy(const Offset(-30, 0));
      await b.moveBy(const Offset(40, 0));
      await a.up();
      await b.up();
      await settle(t);
      expect(await strokes(t, file), isEmpty);
      expect(t.getSize(find.byType(SheetPage)).width, greaterThan(wide * 1.5));
      await close(t);
    });

    testWidgets('pictures: the pen goes along to the next one', (t) async {
      for (final n in ['a.jpg', 'b.jpg']) {
        await repo.addAttachment(songId: id, kind: 'image', title: n);
      }
      final files = (await t.runAsync(() => repo.attachmentsOf(id)))!;
      await show(t, StageScreen(songId: id), const Size(1180, 820));
      expect(find.byType(SheetPage), findsNWidgets(2));
      await tap(t, 'Annotate');
      expect(find.byType(SheetPage), findsOneWidget);
      await tap(t, 'Highlighter');
      // Across the screen: first the lower half of the same picture.
      await tap(t, 'Next page');
      expect(shown(t), 1);
      await tap(t, 'Next page');
      expect(shown(t), 2);
      await t.dragFrom(const Offset(500, 400), const Offset(80, 0));
      await settle(t);
      expect(await strokes(t, files.first.id), isEmpty);
      expect((await strokes(t, files.last.id)).single.tool, InkTool.marker);
      await t.tap(find.text('Done'));
      await settle(t);
      expect(find.byType(InkBar), findsNothing);
      await close(t);
    });

    testWidgets('a jump is made, followed and taken away', (t) async {
      await repo.addAttachment(songId: id, kind: 'pdf', title: 'a.pdf');
      final file = (await t.runAsync(() => repo.attachmentsOf(id)))!.single.id;
      PageLook? look;
      Future<void> read() async =>
          look = await t.runAsync(() => SongExtras(db).plan(file));
      await show(t, PagesScreen(songId: id, attachmentId: file),
          const Size(390, 3000));
      await t.tap(find.text('Add a jump'));
      await settle(t);
      Rect page() => t.getRect(find.byType(SheetPage).last);
      await t.tapAt(page().center);
      await settle(t);
      await t.tap(find.byTooltip('Next page').last);
      await settle(t);
      await t.tap(find.byTooltip('Next page').last);
      await settle(t);
      await t.tapAt(page().topLeft + const Offset(20, 20));
      await settle(t);
      expect(find.text('From page 1 to page 3'), findsOneWidget);
      await t.tap(find.text('Apply'));
      await settle(t);
      await read();
      expect((look!.jumps.single.from.page, look!.jumps.single.to.page), (1, 3));
      expect(look!.jumps.single.from.x, closeTo(0.5, 0.01));

      await show(t, StageScreen(songId: id));
      await t.tap(find.byType(JumpDot));
      await settle(t);
      expect(shown(t), 3);
      expect(find.byType(JumpDot), findsNothing);
      await close(t);

      await show(t, PagesScreen(songId: id, attachmentId: file),
          const Size(390, 3000));
      await tap(t, 'Remove jump');
      await read();
      expect(look!.isEmpty, isTrue);
      await close(t);
    });

    testWidgets('margins for one page only', (t) async {
      await repo.addAttachment(songId: id, kind: 'pdf', title: 'a.pdf');
      final file = (await t.runAsync(() => repo.attachmentsOf(id)))!.single.id;
      await show(t, PagesScreen(songId: id, attachmentId: file),
          const Size(390, 3000));
      void left(double v) {
        final s = t.widget<Slider>(find.byType(Slider).at(2));
        s.onChanged!(v);
        s.onChangeEnd!(v);
      }

      left(0.1);
      await settle(t);
      await tap(t, 'Next page');
      await t.tap(find.text('Own margins for this page'));
      await settle(t);
      left(0.2);
      await settle(t);
      final look = (await t.runAsync(() => SongExtras(db).plan(file)))!;
      expect((look.left, look.on(2).left, look.on(3).left), (0.1, 0.2, 0.1));
      await t.tap(find.text('Own margins for this page'));
      await settle(t);
      expect((await t.runAsync(() => SongExtras(db).plan(file)))!.own, isEmpty);
      await close(t);
    });
  });
}
