// The song side by side on large screens.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart' show StageScreen;
import 'package:songsetcentral/features/songs/widgets/stage_columns.dart';

import 'setlists_screen_test.dart' show harness;

String _song(int verses) => [
      for (var v = 1; v <= verses; v++) ...[
        '{start_of_verse: Strophe $v}',
        for (var i = 1; i <= 4; i++) '[G]Vers $v Z$i [C]weiter',
        '{end_of_verse}',
      ],
    ].join('\n');

void main() {
  test('columns are filled in turn, sections stay whole when asked', () {
    const h = [10.0, 10.0, 10.0, 10.0, 10.0, 10.0];
    const b = [true, false, false, false, true, false];
    expect(splitColumns(h, b, 30), [0, 3]);
    expect(splitColumns(h, b, 50), [0, 5]);
    expect(splitColumns(h, b, 50, whole: true), [0, 4]);
    expect(splitColumns(h, b, 30, whole: true), isNull);
    expect(splitColumns(h, b, 60, whole: true), [0]);
    expect(splitColumns(const [90, 10], const [true, true], 30), [0, 1],
        reason: 'what is taller than a column has one of its own');
  });

  group('stage', () {
    late AppDatabase db;
    late SharedPreferences prefs;
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });
    tearDown(() => db.close());

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 60));
      }
    }

    Future<void> show(WidgetTester t, Size size, int verses) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final id = (await t.runAsync(() => SongRepository(db).createSong(
          title: 'Lied', bodyChordPro: _song(verses))))!;
      await t.pumpWidget(harness(db, prefs, StageScreen(songId: id)));
      await settle(t);
      expect(t.takeException(), isNull);
    }

    Future<void> close(WidgetTester t) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    }

    List<Rect> lines(WidgetTester t) => [
          for (final e in find.textContaining(RegExp(r'^Vers')).evaluate())
            () {
              final b = e.renderObject! as RenderBox;
              return b.localToGlobal(Offset.zero) &
                  Size(b.localToGlobal(b.size.bottomRight(Offset.zero)).dx - b.localToGlobal(Offset.zero).dx,
                      b.localToGlobal(b.size.bottomRight(Offset.zero)).dy - b.localToGlobal(Offset.zero).dy);
            }(),
        ];

    for (final (name, size, verses, columns) in [
      ('tablet, landscape', const Size(1180, 820), 6, greaterThan(1)),
      ('tablet, portrait', const Size(820, 1180), 6, greaterThan(0)),
      ('large screen, long song', const Size(1600, 1000), 11, equals(3)),
    ]) {
      testWidgets('everything is in sight: $name', (t) async {
        await show(t, size, verses);
        final box = t.renderObject<RenderStageColumns>(find.byType(StageColumns));
        final all = lines(t);
        // Screen readers get it, too.
        expect(find.bySemanticsLabel(RegExp('Vers 1 Z1')), findsOneWidget);
        expect(all, hasLength(greaterThanOrEqualTo(verses * 4)));
        for (final r in all) {
          expect(r.left, greaterThanOrEqualTo(0));
          expect(r.right, lessThanOrEqualTo(size.width));
          expect(r.bottom, lessThanOrEqualTo(size.height - 60));
        }
        final starts = {
          for (final e in find.textContaining(RegExp('^STROPHE')).evaluate())
            (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dx.round(),
        };
        expect(starts.length, columns);
        expect(box.size.height, lessThan(size.height));
        await close(t);
      });
    }

    testWidgets('a phone scrolls as before, and so does one column', (t) async {
      await show(t, const Size(390, 844), 6);
      expect(find.byType(StageColumns), findsNothing);
      await close(t);
      await prefs.setInt('stage_columns', 1);
      await show(t, const Size(1180, 820), 6);
      expect(find.byType(StageColumns), findsNothing);
      expect(find.byTooltip('Let the text scroll'), findsWidgets);
      await close(t);
    });

    testWidgets('too long: readable, turned by whole pages; a size of one\'s '
        'own and back', (t) async {
      await show(t, const Size(1000, 700), 40);
      final scroll = t
          .widget<SingleChildScrollView>(find.byWidgetPredicate(
              (w) => w is SingleChildScrollView && w.controller != null))
          .controller!;
      final page = scroll.position.viewportDimension;
      expect(scroll.position.maxScrollExtent / page,
          closeTo((scroll.position.maxScrollExtent / page).round(), 0.01));
      expect(scroll.position.maxScrollExtent, greaterThan(0));
      await t.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await settle(t);
      expect(scroll.offset, closeTo(page, 1));
      final before = scroll.position.maxScrollExtent;
      await t.tap(find.byTooltip('Increase'));
      await t.tap(find.byTooltip('Increase'));
      await t.tap(find.byTooltip('Increase'));
      await settle(t);
      expect(scroll.position.maxScrollExtent, greaterThan(before));
      await t.tap(find.byTooltip('Show everything at once'));
      await settle(t);
      expect(scroll.position.maxScrollExtent, before);
      await close(t);
    });
  });
}
