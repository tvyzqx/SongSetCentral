// Keys, own notes, page plans and following on the stage.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/sync/stage_session.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/settings/keys_screen.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/stage_keys.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart' show StageFollow, StageScreen;
import 'package:songsetcentral/features/songs/widgets/stage_pdf.dart';

import 'setlists_screen_test.dart' show harness;

void main() {
  group('keys', () {
    test('a key belongs to one action, and Escape to none', () {
      var k = StageKeys.usual.assign(LogicalKeyboardKey.space, StagePedalAction.back);
      expect(k.of(LogicalKeyboardKey.space), StagePedalAction.back);
      k = k.assign(LogicalKeyboardKey.escape, StagePedalAction.back);
      expect(k.of(LogicalKeyboardKey.escape), StagePedalAction.none);
      final again = StageKeys.decode(k.encode());
      expect(again.actions, k.actions);
      expect(StageKeys.decode('x').actions, StageKeys.usual.actions);
    });
  });

  group('pages', () {
    test('order, repeats, and pages that are not there', () {
      expect(const PageLook().pages(3), [1, 2, 3]);
      expect(const PageLook(order: [2, 1, 2, 9]).pages(3), [2, 1, 2]);
      expect(const PageLook(order: [9]).pages(2), [1, 2]);
      const p = PageLook(left: 0.1, bottom: 0.2, order: [1, 1]);
      final q = PageLook.decode(p.encode());
      expect((q.left, q.bottom, q.order.toString()), (0.1, 0.2, '[1, 1]'));
      expect(PageLook.decode('{"cut":[5,0,0,0]}').left, PageLook.maxCut);
      expect(PageLook.decode('nonsense').isEmpty, isTrue);
    });

    test('white margins, without being fooled by specks', () {
      const w = 100, h = 200;
      final px = Uint8List(w * h * 4)..fillRange(0, w * h * 4, 255);
      void dot(int x, int y) =>
          px.fillRange((y * w + x) * 4, (y * w + x) * 4 + 3, 0);
      dot(1, 1);
      for (var x = 20; x < 90; x++) {
        for (var y = 30; y < 150; y++) {
          dot(x, y);
        }
      }
      expect(whiteMargins(px, w, h), (left: 0.2, top: 0.15, right: 0.1, bottom: 0.25));
      final empty = Uint8List(w * h * 4)..fillRange(0, w * h * 4, 255);
      expect(whiteMargins(empty, w, h), (left: 0.0, top: 0.0, right: 0.0, bottom: 0.0));
    });

    test("the leader's page, where it is nearest in the own order", () {
      expect(stagePdfFind([1, 2, 1, 3], 0, 4), 4);
      expect(stagePdfFind([1, 2, 1, 3], 0, 0), 0);
      expect(stagePdfFind([1, 2, 1, 3], 5, 0), 7);
      expect(stagePdfFind([1, 2], 4, 0), isNull);
    });
  });

  group('screens', () {
    late AppDatabase db;
    late SharedPreferences prefs;
    late String song;
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      song = await SongRepository(db).createSong(
          title: 'Lied',
          bodyChordPro: [for (var i = 0; i < 80; i++) '[C]Zeile $i'].join('\n'));
    });
    tearDown(() => db.close());
    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 60));
      }
    }

    Future<void> close(WidgetTester t) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    }

    testWidgets('a pedal with other keys, and the note large above the music',
        (t) async {
      await prefs.setString(
          'stage_keys',
          StageKeys.usual
              .assign(LogicalKeyboardKey.keyX, StagePedalAction.forward)
              .encode());
      await SongExtras(db).saveNote(song, 'Leise anfangen');
      await t.pumpWidget(harness(db, prefs, StageScreen(songId: song)));
      await settle(t);
      expect(find.text('Leise anfangen'), findsOneWidget);
      await t.pump(const Duration(seconds: 2));
      await t.pump(const Duration(seconds: 2));
      expect(t.binding.hasScheduledFrame, isFalse,
          reason: 'a stage that stands still draws nothing');
      expect(tester(t, 'Leise anfangen').style!.fontSize, greaterThan(24));
      final sheet = find.byWidgetPredicate((w) =>
          w is SingleChildScrollView && w.controller != null);
      double at() =>
          (t.widget<SingleChildScrollView>(sheet).controller!).offset;
      expect(at(), 0);
      await t.sendKeyEvent(LogicalKeyboardKey.keyX);
      await settle(t);
      expect(at(), greaterThan(100));
      await t.sendKeyEvent(LogicalKeyboardKey.keyM);
      await settle(t);
      expect(find.text('Leise anfangen'), findsNothing);
      await close(t);
    });

    testWidgets('follows until a page is turned here, and again on demand',
        (t) async {
      var following = true;
      Future<void> show(double part, int step) async {
        await t.pumpWidget(harness(
            db,
            prefs,
            StageScreen(
              songId: song,
              follow: StageFollow(
                place: StagePlace(part: part),
                step: step,
                name: 'Anna',
                ended: false,
                following: following,
                onLeave: () => following = false,
                onReturn: () => following = true,
              ),
            )));
        await settle(t);
      }

      double at() => t
          .widget<SingleChildScrollView>(find.byWidgetPredicate(
              (w) => w is SingleChildScrollView && w.controller != null))
          .controller!
          .offset;
      await show(0, 1);
      expect(find.text('Following Anna'), findsOneWidget);
      await show(0.5, 2);
      final there = at();
      expect(there, greaterThan(200));
      await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await settle(t);
      expect(following, isFalse);
      final mine = at();
      expect(mine, lessThan(there));
      await show(0.7, 3);
      expect(at(), mine, reason: 'on their own');
      await t.tap(find.text('Follow again'));
      expect(following, isTrue);
      await show(0.5, 3);
      expect(at(), closeTo(there, 1));
      await close(t);
    });

    testWidgets('learning a key and trying it', (t) async {
      t.view.physicalSize = const Size(400, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(harness(db, prefs, const KeysScreen()));
      await settle(t);
      await t.sendKeyEvent(LogicalKeyboardKey.keyQ);
      await settle(t);
      expect(find.text('Q: no action'), findsOneWidget);
      await t.tap(find.text('Add a key').first);
      await settle(t);
      await t.sendKeyEvent(LogicalKeyboardKey.keyQ);
      await settle(t);
      expect(find.text('Q: Page forward'), findsOneWidget);
      expect(StageKeys.decode(prefs.getString('stage_keys')).of(LogicalKeyboardKey.keyQ),
          StagePedalAction.forward);
      await close(t);
    });
  });
}

Text tester(WidgetTester t, String text) => t.widget<Text>(find.text(text));
