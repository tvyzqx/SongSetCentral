// The stage of a setlist on a tablet: its colours and the list beside the song.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/setlist_runner_screen.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';

import 'setlists_screen_test.dart' show harness;

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;
  late String set;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final repo = SetlistRepository(db);
    set = await repo.createSetlist(name: 'Konzert');
    for (final title in ['Eins', 'Zwei']) {
      await repo.addSong(
          set,
          await SongRepository(db).createSong(
              title: title, bodyChordPro: '{sov: Strophe}\n[C]Morgen [G]kommt\n{eov}'));
    }
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> show(WidgetTester t, {bool light = false}) async {
    SharedPreferences.setMockInitialValues({'stage_light': light});
    prefs = await SharedPreferences.getInstance();
    t.view.physicalSize = const Size(1180, 820);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(harness(
        db,
        prefs,
        MediaQuery(
          data: const MediaQueryData(
              size: Size(1180, 820), disableAnimations: true),
          child: SetlistRunnerScreen(setlistId: set),
        )));
    await settle(t);
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(milliseconds: 5));
  }

  for (final light in [true, false]) {
    testWidgets('words and chords have the colours of the stage, light: $light',
        (t) async {
      await show(t, light: light);
      final c = light ? StageColors.light : StageColors.dark;
      Color? of(String s) =>
          t.widget<Text>(find.textContaining(s).first).style?.color;
      expect(of('Morgen'), c.textStrong);
      expect(of('G'), c.chord);
      await close(t);
    });
  }

  Finder song(String title) => find.widgetWithText(ListTile, title);

  testWidgets('the list: only numbers, hidden, back again, and kept',
      (t) async {
    await show(t);
    final stage = t.state(find.byType(StageScreen));
    double width() => t.getSize(find.byType(StageScreen)).width;
    expect(song('Zwei'), findsOneWidget);
    expect(width(), 1180 - 264);

    await t.tap(find.byTooltip('Show numbers only'));
    await settle(t);
    expect(song('Zwei'), findsNothing);
    expect(width(), 1180 - 64);
    await t.tap(song('2'));
    await settle(t);
    expect(find.text('2 / 2'), findsOneWidget);
    await t.tap(song('1'));
    await settle(t);

    final before = t.state(find.byType(StageScreen));
    expect(before, isNot(stage)); // Each song has its own.
    await t.tap(find.byTooltip('Hide the setlist'));
    await settle(t);
    expect(find.byType(ListTile), findsNothing);
    expect(width(), 1180);
    // The song stays where it is.
    expect(t.state(find.byType(StageScreen)), before);
    expect(prefs.getBool('stage_list'), isFalse);

    // Back as it was: narrow.
    await t.tap(find.byTooltip('Show or hide the setlist'));
    await settle(t);
    expect(width(), 1180 - 64);
    await t.tap(find.byTooltip('Show titles'));
    await settle(t);
    expect(song('Zwei'), findsOneWidget);
    expect(prefs.getBool('stage_list_narrow'), isFalse);
    expect(t.takeException(), isNull);
    await close(t);
  });
}
