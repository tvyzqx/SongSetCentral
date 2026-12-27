// Fingers, size and colours on the stage.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/setlist_runner_screen.dart';
import 'package:songsetcentral/features/settings/stage_card.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_view.dart';
import 'package:songsetcentral/features/songs/widgets/stage_touch.dart';

import 'setlists_screen_test.dart' show harness;

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;
  late String set;
  late String song;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    final repo = SetlistRepository(db);
    set = await repo.createSetlist(name: 'Konzert');
    for (final title in ['Eins', 'Zwei', 'Drei']) {
      song = await SongRepository(db).createSong(
          title: title,
          bodyChordPro: [
            for (var i = 0; i < 80; i++) '[C]$title $i',
          ].join('\n'));
      await repo.addSong(set, song);
    }
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> show(WidgetTester t, Widget page) async {
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(harness(db, prefs, page));
    await settle(t);
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  }

  final sheet = find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.controller != null);
  double at(WidgetTester t) =>
      t.widget<SingleChildScrollView>(sheet).controller!.offset;
  double size(WidgetTester t) =>
      t.widget<ChordProView>(find.byType(ChordProView)).fontScale / 1.6;

  Future<void> pinch(WidgetTester t, double from, double to) async {
    const middle = Offset(200, 400);
    final a = await t.startGesture(middle - Offset(0, from / 2), pointer: 7);
    final b = await t.startGesture(middle + Offset(0, from / 2), pointer: 8);
    for (var i = 1; i <= 5; i++) {
      final far = (from + (to - from) * i / 5) / 2;
      await a.moveTo(middle - Offset(0, far));
      await b.moveTo(middle + Offset(0, far));
      await t.pump(const Duration(milliseconds: 16));
    }
    await a.up();
    await b.up();
    await settle(t);
  }

  testWidgets('a song is there at once, and a swipe goes to the next one',
      (t) async {
    final ui = <Object?>[];
    t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setEnabledSystemUIMode') {
        ui.add(call.arguments);
      }
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await show(t, SetlistRunnerScreen(setlistId: set));
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text('Up next'), findsNothing);
    expect(sheet.hitTestable(), findsOneWidget);
    // Nothing before the first one.
    await t.fling(sheet, const Offset(300, 0), 1000);
    await settle(t);
    expect(find.text('1 / 3'), findsOneWidget);
    await t.fling(sheet, const Offset(-300, 0), 1000);
    await settle(t);
    expect(find.text('2 / 3'), findsOneWidget);
    expect(ui, ['SystemUiMode.immersiveSticky'],
        reason: 'the screen stays full and awake from song to song');
    // Up and down is no swipe.
    await t.drag(sheet, const Offset(-30, -200));
    await settle(t);
    expect(find.text('2 / 3'), findsOneWidget);
    expect(at(t), greaterThan(100));
    await t.fling(sheet, const Offset(300, 0), 1000);
    await settle(t);
    expect(find.text('1 / 3'), findsOneWidget);
    await close(t);
    expect(ui.last, 'SystemUiMode.edgeToEdge');
  });

  testWidgets('a finger moves the text while it runs, and it goes on from there',
      (t) async {
    await show(t, StageScreen(songId: song));
    await t.tap(find.byTooltip('Let the text scroll'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    final slowly = at(t);
    expect(slowly, greaterThan(0));
    final finger = await t.startGesture(const Offset(200, 400));
    for (var i = 0; i < 20; i++) {
      await finger.moveBy(const Offset(0, -15));
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(at(t), greaterThan(slowly + 250));
    final held = at(t);
    await t.pump(const Duration(milliseconds: 300));
    expect(at(t), held, reason: 'it waits for the finger');
    await finger.up();
    await settle(t);
    await t.pump(const Duration(seconds: 1));
    final later = at(t);
    await t.pump(const Duration(seconds: 1));
    expect(at(t), closeTo(later + 24, 3), reason: 'runs on');
    await close(t);
  });

  testWidgets('two fingers change the size, also for the next song', (t) async {
    await show(t, SetlistRunnerScreen(setlistId: set));
    expect(size(t), 1);
    await pinch(t, 200, 300);
    expect(size(t), closeTo(1.5, 0.05));
    expect(find.text('150 %'), findsOneWidget);
    expect(find.byTooltip('Next song'), findsOneWidget,
        reason: 'two fingers are no tap');
    await t.fling(sheet, const Offset(-300, 0), 1000);
    await settle(t);
    expect(find.text('2 / 3'), findsOneWidget);
    expect(size(t), closeTo(1.5, 0.05));
    await pinch(t, 300, 30);
    expect(size(t), 0.5);
    // Kept only when asked for.
    expect(prefs.getDouble('stage_size'), isNull);
    await t.tap(find.byTooltip('More actions'));
    await settle(t);
    await t.tap(find.text('Always open songs at 50 %'));
    await settle(t);
    expect(prefs.getDouble('stage_size'), 0.5);
    await close(t);
  });

  testWidgets('the place in the text stays when the size changes', (t) async {
    await show(t, StageScreen(songId: song));
    t.widget<SingleChildScrollView>(sheet).controller!.jumpTo(1500);
    await settle(t);
    double part() {
      final p = t.widget<SingleChildScrollView>(sheet).controller!.position;
      return p.pixels / (p.maxScrollExtent + p.viewportDimension);
    }

    final before = part();
    await pinch(t, 200, 300);
    expect(part(), closeTo(before, 0.01));
    await close(t);
  });

  testWidgets('settings: every song begins in this size, black on white',
      (t) async {
    await show(t, const Scaffold(body: SingleChildScrollView(child: StageCard())));
    await t.tap(find.text('Black on white'));
    await settle(t);
    t.widget<Slider>(find.byType(Slider)).onChanged!(1.3);
    await settle(t);
    expect(find.text('130 %'), findsOneWidget);
    await close(t);
    await show(t, StageScreen(songId: song));
    expect(size(t), closeTo(1.3, 0.001));
    final page = t.element(find.byType(ChordProView));
    expect(StageColors.of(page), StageColors.light);
    expect(Theme.of(page).scaffoldBackgroundColor, Colors.white);
    // And back, on the stage itself.
    await t.tap(find.byTooltip('More actions'));
    await settle(t);
    await t.tap(find.text('White on black'));
    await settle(t);
    expect(StageColors.of(t.element(find.byType(ChordProView))),
        StageColors.dark);
    expect(prefs.getBool('stage_light'), isFalse);
    await close(t);
  });

  testWidgets('one finger moves what two have enlarged', (t) async {
    final said = <String>[];
    await show(
        t,
        StageTouch(
          onTap: (x) => said.add('tap'),
          onSwipe: (by) => said.add('swipe $by'),
          onPinch: (by, _) => said.add('pinch'),
          onPinchEnd: () => said.add('end'),
          onPan: (by) => said.add('pan'),
          child: const SizedBox.expand(),
        ));
    await pinch(t, 100, 200);
    expect(said.toSet(), {'pinch', 'end'});
    said.clear();
    await t.tapAt(const Offset(50, 50));
    expect(said, ['tap']);
    said.clear();
    await t.dragFrom(const Offset(300, 300), const Offset(-200, 0));
    expect(said.toSet(), {'pan', 'swipe 1'});
  });

  test('both kinds of colours can be read', () {
    double ratio(Color a, Color b) {
      final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
      return x > y ? x / y : y / x;
    }

    for (final c in [StageColors.dark, StageColors.light]) {
      for (final text in [c.textStrong, c.muted, c.accent, c.chord]) {
        for (final page in [c.background, c.surface]) {
          expect(ratio(text, page), greaterThanOrEqualTo(4.5),
              reason: '$text on $page');
        }
      }
    }
  });
}
