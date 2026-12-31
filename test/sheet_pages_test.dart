// PDF pages and pictures on the stage: what stands side by side, turning into
// the next song, and which pages are kept ready.
import 'dart:async';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/sync/stage_session.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/setlist_runner_screen.dart';
import 'package:songsetcentral/features/songs/data/sheet_source.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/open_song.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';
import 'package:songsetcentral/features/songs/widgets/stage_pdf.dart';

import 'setlists_screen_test.dart' show harness;

ui.Image picture(int width, int height) {
  final r = ui.PictureRecorder();
  ui.Canvas(r).drawColor(Colors.white, BlendMode.src);
  return r.endRecording().toImageSync(width, height);
}

class FakeSheet extends SheetSource {
  FakeSheet(this.count, {this.wait});

  @override
  final int count;
  final Future<void> Function()? wait;
  final drawn = <(int, int)>[];
  bool closed = false;

  @override
  double ratio(int page) => 0.7;

  @override
  Future<ui.Image?> render(int page, int width) async {
    drawn.add((page, width));
    await wait?.call();
    return page == 99 ? null : picture(width, (width / 0.7).round());
  }

  @override
  void dispose() => closed = true;
}

void main() {
  test('what fits the screen', () {
    SheetMode mode(double w, double h, {bool half = false, bool? two}) =>
        sheetMode(Size(w, h), 0.707, half: half, two: two);
    expect(mode(390, 844), SheetMode.whole);
    expect(mode(390, 844, half: true), SheetMode.halves);
    expect(mode(844, 390), SheetMode.wide, reason: 'a phone is too low for two');
    expect(mode(844, 390, two: true), SheetMode.two);
    expect(mode(1180, 820), SheetMode.two);
    expect(mode(1180, 820, two: false), SheetMode.wide);
    expect(mode(820, 1180), SheetMode.whole);
    expect(sheetMode(const Size(1180, 820), 1.4, half: false, two: null),
        SheetMode.whole);
  });

  test('turning ends at both sides', () {
    int? turn(int at, int by, SheetMode mode, [int pages = 3]) =>
        sheetTurn(at, by, pages: pages, mode: mode);
    expect(turn(0, 1, SheetMode.whole), 2);
    expect(turn(4, 1, SheetMode.whole), isNull);
    expect(turn(0, -1, SheetMode.whole), isNull);
    expect(turn(1, -1, SheetMode.whole), 0);
    expect(turn(3, 1, SheetMode.halves), 4);
    expect(turn(4, 1, SheetMode.halves), isNull);
    expect(turn(4, 1, SheetMode.wide), 5);
    expect(turn(5, 1, SheetMode.wide), isNull);
    expect(turn(0, 1, SheetMode.two), 4);
    expect(turn(2, 1, SheetMode.two), 4, reason: 'page 2 is on the right');
    expect(turn(4, 1, SheetMode.two), isNull);
    expect(turn(6, -1, SheetMode.two, 4), 0);
    expect(turn(0, 1, SheetMode.two, 2), isNull);
    expect(turn(0, 1, SheetMode.whole, 0), isNull);
    expect(sheetEnd(3, SheetMode.whole), 4);
    expect(sheetEnd(3, SheetMode.wide), 5);
    expect(sheetEnd(3, SheetMode.two), 4);
    expect(sheetEnd(4, SheetMode.two), 4);
    expect(sheetEnd(0, SheetMode.two), 0);
  });

  test('which file goes to those who follow', () {
    const place = StagePlace(kind: 'pdf', page: 2, file: 'abc');
    expect(StagePlace.fromJson(place.toJson()), place);
    expect(const StagePlace(kind: 'pdf', page: 2).toJson().containsKey('file'),
        isFalse);
  });

  test('pages in sight and the next ones are kept, the rest is let go',
      () async {
    final source = FakeSheet(10);
    final pages = SheetPages(source);
    pages.want('a', [(3, 100), (4, 100), (2, 100)]);
    await pumpEventQueue();
    expect(source.drawn, [(3, 100), (4, 100), (2, 100)]);
    pages.want('a', [(4, 100), (5, 100), (3, 100)]);
    expect(pages.of(4), isNotNull, reason: 'there at once');
    await pumpEventQueue();
    expect(source.drawn.last, (5, 100));
    expect(pages.kept, unorderedEquals([3, 4, 5]));
    // Sharper, and no smaller again.
    pages.want('a', [(4, 300)]);
    expect(pages.of(4)!.width, 100, reason: 'shown until the sharp one is there');
    await pumpEventQueue();
    expect(pages.of(4)!.width, 300);
    pages.want('a', [(4, 100)]);
    await pumpEventQueue();
    expect(source.drawn.last, (4, 300));
    // Another screen above keeps its own.
    pages.want('b', [(1, 20)]);
    pages.want('a', [(4, 100)]);
    await pumpEventQueue();
    expect(pages.kept, unorderedEquals([1, 4]));
    pages.release('b');
    pages.want('a', [(4, 100), (99, 10)]);
    await pumpEventQueue();
    expect(pages.kept, [4]);
    expect(pages.broken(99), isTrue);
    final many = source.drawn.length;
    pages.want('a', [(99, 10)]);
    await pumpEventQueue();
    expect(source.drawn, hasLength(many), reason: 'not tried for ever');
    pages.want('a', [(1, 1 << 20)]);
    await pumpEventQueue();
    expect(source.drawn.last.$2, lessThan(3400));
    pages.dispose();
    expect(source.closed, isTrue);
  });

  test('closed while a page is drawn', () async {
    final gate = Completer<void>();
    final pages = SheetPages(FakeSheet(3, wait: () => gate.future));
    pages.want('a', [(1, 10)]);
    pages.dispose();
    gate.complete();
    await pumpEventQueue();
    expect(pages.kept, isEmpty);
  });

  group('songs', () {
    late AppDatabase db;
    late SongRepository repo;
    late SharedPreferences prefs;
    late Map<String, FakeSheet> open;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repo = SongRepository(db);
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      open = {};
    });
    tearDown(() => db.close());

    Future<String> song(String title, {int files = 1, String body = ''}) async {
      final id = await repo.createSong(title: title, bodyChordPro: body);
      for (var i = 1; i <= files; i++) {
        await repo.addAttachment(songId: id, kind: 'pdf', title: '$title $i.pdf');
      }
      return id;
    }

    final fakes = <Override>[];
    setUp(() => fakes
      ..clear()
      ..add(sheetPagesProvider.overrideWith((ref, sheet) async {
        final s = open[sheet.title ?? 'pictures'] =
            FakeSheet(sheet.isPdf ? 3 : sheet.files.length);
        final pages = SheetPages(s);
        ref.onDispose(pages.dispose);
        return pages;
      })));

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 60));
      }
    }

    Future<void> show(WidgetTester t, Widget child, Size size) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(harness(db, prefs, child, overrides: fakes));
      await settle(t);
    }

    Future<void> close(WidgetTester t) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    }

    const phone = Size(390, 844);
    const tablet = Size(1180, 820);
    List<int> shown(WidgetTester t) =>
        [for (final p in t.widgetList<SheetPage>(find.byType(SheetPage))) p.page];

    test('pictures are pages together, drawings and links are not', () async {
      final id = await song('Lied');
      for (final (kind, name) in [
        ('image', 'a.jpg'),
        ('image', 'b.png'),
        ('image', 'plan.svg'),
        ('audio', 'c.mp3'),
      ]) {
        await repo.addAttachment(songId: id, kind: kind, title: name);
      }
      final sheets = sheetsOf(await repo.watchAttachments(id).first);
      expect(sheets.map((s) => s.files.length), [1, 2]);
      expect(sheets.last.title, isNull);
      final ink = sheets.last.ink(2);
      expect(ink.page, 1);
      expect(ink.target.id, 'pdf/${sheets.last.files[1].id}');
      expect(sheets.first.ink(2).page, 2);
      expect(sheets, sheetsOf(await repo.watchAttachments(id).first));
    });

    testWidgets('a set: behind the last page is the next song, and back again',
        (t) async {
      final sets = SetlistRepository(db);
      final set = await sets.createSetlist(name: 'Set');
      await sets.addSong(set, await song('Eins'));
      await sets.addSong(set, await song('Zwei'));
      await show(t, SetlistRunnerScreen(setlistId: set), phone);
      expect(shown(t), [1]);
      expect(find.text('1 / 3'), findsOneWidget);
      expect(open.keys, contains('Zwei 1.pdf'), reason: 'made ready');
      expect(open['Zwei 1.pdf']!.drawn.single.$1, 1);
      // Forward by tap: the bars make room for the notes.
      await t.tapAt(const Offset(370, 400));
      await settle(t);
      expect(shown(t), [2]);
      expect(find.byType(Slider), findsNothing);
      await t.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await settle(t);
      expect(shown(t), [3]);
      await t.tapAt(const Offset(370, 400));
      await settle(t);
      await t.tapAt(const Offset(195, 400));
      await settle(t);
      expect(find.text('Zwei'), findsOneWidget);
      expect(shown(t), [1]);
      await t.tapAt(const Offset(10, 400));
      await settle(t);
      expect(shown(t), [3], reason: 'back to where one came from');
      await t.tapAt(const Offset(195, 400));
      await settle(t);
      expect(find.text('Eins'), findsOneWidget);
      // A swipe begins at the first page.
      await t.fling(find.byType(StagePdf), const Offset(-300, 0), 1000);
      await settle(t);
      expect(shown(t), [1]);
      expect(find.text('Zwei'), findsOneWidget);
      // Nothing behind the last song.
      for (var i = 0; i < 4; i++) {
        await t.sendKeyEvent(LogicalKeyboardKey.pageDown);
        await settle(t);
      }
      expect(shown(t), [3]);
      await close(t);
      expect(open.values.every((s) => s.closed), isTrue);
    });

    testWidgets('two pages on a tablet, one by one if wished, and the slider',
        (t) async {
      await show(t, StageScreen(songId: await song('Eins')), tablet);
      expect(shown(t), [1, 2]);
      expect(find.text('1–2 / 3'), findsOneWidget);
      await t.tap(find.byTooltip('Next page'));
      await settle(t);
      expect(shown(t), [3]);
      expect(find.byType(Slider), findsOneWidget, reason: 'its own button');
      await t.tap(find.text('Two pages'));
      await settle(t);
      expect(prefs.getBool('stage_two_pages'), isFalse);
      expect(shown(t), [3]);
      t.widget<Slider>(find.byType(Slider)).onChanged!(1);
      await settle(t);
      expect(shown(t), [2]);
      expect(find.text('2 / 3'), findsOneWidget);
      // Turned: the bar offers what is possible now, and the page stays.
      t.view.physicalSize = phone;
      await settle(t);
      expect(find.byTooltip('Half pages'), findsOneWidget);
      expect(shown(t), [2]);
      t.view.physicalSize = tablet;
      await settle(t);
      expect(find.text('Two pages'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      expect(t.binding.hasScheduledFrame, isFalse,
          reason: 'a page that stands still draws nothing');
      await close(t);
    });

    testWidgets('pages keep their own colours', (t) async {
      final id = await song('Eins');
      bool dark(WidgetTester t) =>
          t.widget<StagePdf>(find.byType(StagePdf)).dark;
      await show(t, StageScreen(songId: id), phone);
      expect(dark(t), isFalse);
      await t.tap(find.byTooltip('White on black'));
      await settle(t);
      expect(dark(t), isTrue);
      expect(prefs.getBool('stage_dark_pages'), isTrue);
      expect(prefs.getBool('stage_light'), isNull);
      await close(t);
    });

    testWidgets('one of several files, and the order of the pages', (t) async {
      final id = await song('Eins', files: 2);
      final files = sheetsOf(
          (await t.runAsync(() => repo.watchAttachments(id).first))!);
      await SongExtras(db)
          .savePlan(files.last.id, const PageLook(order: [2, 1, 2]));
      await show(t, StageScreen(songId: id), phone);
      await t.tap(find.byTooltip('What is shown'));
      await settle(t);
      await t.tap(find.text('Eins 2.pdf'));
      await settle(t);
      expect(shown(t), [2]);
      expect(t.widget<StagePdf>(find.byType(StagePdf)).file, files.last);
      await close(t);
    });

    testWidgets('only pages: full screen at once, its own page behind it',
        (t) async {
      final pages = await song('Seiten');
      final text = await song('Text', body: '[C]Hallo');
      final router = GoRouter(routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Consumer(
            builder: (context, ref, _) => Column(children: [
              for (final id in [pages, text])
                TextButton(
                    onPressed: () => openSong(context, ref, id),
                    child: Text(id)),
            ]),
          ),
        ),
        GoRoute(
            path: '/songs/:id',
            builder: (_, _) => const Text('own page'),
            routes: [
              GoRoute(path: 'stage', builder: (_, _) => const Text('stage')),
            ]),
      ]);
      await t.pumpWidget(ProviderScope(
        overrides: [
          songRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp.router(routerConfig: router),
      ));
      await t.tap(find.text(pages));
      await settle(t);
      expect(find.text('stage'), findsOneWidget);
      router.pop();
      await settle(t);
      expect(find.text('own page'), findsOneWidget);
      router.pop();
      await settle(t);
      await t.tap(find.text(text));
      await settle(t);
      expect(find.text('own page'), findsOneWidget);
      expect(find.text('stage'), findsNothing);
      await close(t);
    });
  });
}
