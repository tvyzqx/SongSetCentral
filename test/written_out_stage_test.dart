// On the stage: written out from the menu, and following someone whose notes
// are not.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/notation/verovio_view_io.dart';
import 'package:songsetcentral/core/sync/stage_session.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';

import 'setlists_screen_test.dart' show harness;

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;
  late VerovioView view;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    VerovioView.stub = (v) {
      view = v;
      return const SizedBox.expand();
    };
  });
  tearDown(() async {
    VerovioView.stub = null;
    await db.close();
  });

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
  }

  int bars() => '<measure '.allMatches(view.musicXml).length;

  testWidgets('from the menu, and following by the bar of the song',
      (t) async {
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final id = (await t.runAsync(() => SongRepository(db).importSongScore(
          SongScore(
            global: const GlobalTimeline(
                repeats: [RepeatMarker(measureIndex: 3, kind: 'backward')]),
            parts: [
              Part(id: 'a', name: 'Alt', kind: PartKind.voice, measures: [
                for (var i = 0; i < 4; i++)
                  Measure(index: i, voices: const [
                    Voice(events: [
                      MusicEvent(
                        duration: NoteDuration(base: 'whole'),
                        pitches: [Pitch(step: 'G', octave: 4)],
                        lyrics: [
                          Lyric(verse: 1, text: 'eins'),
                          Lyric(verse: 2, text: 'zwei'),
                        ],
                      ),
                    ]),
                  ]),
              ]),
            ],
          ),
          fallbackTitle: 'Lied',
        )))!;
    late StateSetter change;
    var step = 1;
    var bar = 3;
    await t.pumpWidget(harness(
      db,
      prefs,
      StatefulBuilder(builder: (context, set) {
        change = set;
        return StageScreen(
          songId: id,
          follow: StageFollow(
            place: StagePlace(kind: 'notes', bar: bar),
            step: step,
            name: 'Kim',
            ended: false,
            following: true,
            onLeave: () {},
            onReturn: () {},
          ),
        );
      }),
    ));
    await settle(t);
    await t.tap(find.byTooltip('What is shown'));
    await settle(t);
    await t.tap(find.text('Score'));
    await settle(t);
    expect(bars(), 4);
    await t.tap(find.byTooltip('More actions'));
    await settle(t);
    await t.tap(find.text('Written out'));
    await settle(t);
    expect(bars(), 8);
    view.onElementTap!('bar:3:0.4');
    // The leader goes back to the beginning for the second verse.
    change(() {
      step = 2;
      bar = 0;
    });
    await settle(t);
    expect(view.scrollTo!.id, 'bar:4');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });
}
