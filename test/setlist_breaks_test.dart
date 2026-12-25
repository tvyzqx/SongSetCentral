// Breaks and announcements in a set: adding, changing, moving, on stage.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/break_dialog.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/setlist_builder_screen.dart';
import 'package:songsetcentral/features/setlists/setlist_runner_screen.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';

import 'setlists_screen_test.dart' show harness;

void main() {
  test('a length is minutes, or minutes and seconds', () {
    final cases = {
      '15': 900, ' 1:30 ': 90, '0:05': 5, '1:5': 65, //
      '': null, 'x': null, '1:75': null, '-3': null, '1,5': null,
    };
    for (final e in cases.entries) {
      expect(parseBreakLength(e.key), e.value, reason: e.key);
    }
    for (final s in [900, 90, 5, 3600]) {
      expect(parseBreakLength(breakLengthText(s)), s);
    }
  });

  late AppDatabase db;
  late SharedPreferences prefs;
  late SetlistRepository repo;
  late String set;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    repo = SetlistRepository(db);
    set = await repo.createSetlist(name: 'Konzert');
    for (final title in ['Eins', 'Zwei']) {
      await repo.addSong(set, await SongRepository(db).createSong(title: title));
    }
  });
  tearDown(() => db.close());

  // The stage never comes to rest.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> show(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness(db, prefs, page));
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 5));
  }

  Future<List<String?>> labels() async =>
      [for (final i in await repo.items(set)) i.label];

  Future<void> choose(WidgetTester tester, int row, String entry) async {
    // The menu of the page is the last one.
    await tester.tap(find.byTooltip('More actions').at(row));
    await tester.pumpAndSettle();
    await tester.tap(find.text(entry).last);
    await tester.pumpAndSettle();
  }

  testWidgets('added below a song, changed, moved and removed',
      (tester) async {
    await show(tester, SetlistBuilderScreen(setlistId: set));
    await choose(tester, 0, 'Break or announcement below');
    await tester.enterText(find.byType(TextField).at(1), 'viel');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Minutes, for example 15 or 1:30'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), '15');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(await labels(), [null, 'Break', null]);
    // The break has no number of its own.
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsWidgets);
    expect(find.text('3'), findsNothing);

    await choose(tester, 1, 'Edit');
    await tester.tap(find.text('Announcement'));
    await tester.enterText(find.byType(TextField).first, 'Begrüßung');
    await tester.enterText(find.byType(TextField).last, 'Guten Abend');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(await labels(), [null, 'Begrüßung', null]);
    expect(find.text('Guten Abend'), findsOneWidget);

    await choose(tester, 1, 'Move up');
    expect(await labels(), ['Begrüßung', null, null]);
    await choose(tester, 0, 'Remove entry');
    expect(await labels(), [null, null]);
    await close(tester);
  });

  testWidgets('on stage it is shown before the next song', (tester) async {
    final first = (await repo.items(set)).first;
    await repo.addBreak(set,
        kind: talkKind, label: 'Dank', note: 'An die Technik', after: first.id);
    await show(tester, SetlistRunnerScreen(setlistId: set));
    expect(find.text('Dank\nAn die Technik'), findsNothing);
    expect(find.text('1 / 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Next song'));
    await settle(tester);
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.text('Dank\nAn die Technik'), findsOneWidget);
    await close(tester);
  });
}
