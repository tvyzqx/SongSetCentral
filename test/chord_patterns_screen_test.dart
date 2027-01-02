// The chord patterns on the screen: above the song, in its key, hidden when
// the person wants, and written down from what the text has.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/music/chord_patterns.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/song_detail_screen.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';
import 'package:songsetcentral/features/songs/widgets/chord_patterns_view.dart';

import 'song_detail_simplify_test.dart' show harness;

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;
  late SongRepository songs;
  const body = '{title: T}\n[G]Eins [D]zwei [Em]drei [C]vier '
      '[G]fünf [D]sechs [Em]sieben [C]acht';

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    songs = SongRepository(db);
  });
  tearDown(() => db.close());

  Future<String> song(String title, String text, String key) async {
    final id = await songs.createSong(title: title, bodyChordPro: text);
    await songs.updateSong(id, SongsCompanion(songKey: Value(key)));
    return id;
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
  }

  Future<void> end(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(milliseconds: 5));
  }

  Finder inBar(String chord) =>
      find.descendant(of: find.byType(PatternsBar), matching: find.text(chord));

  Future<void> menu(WidgetTester t, String entry) async {
    await t.tap(find.byType(PopupMenuButton<String>).last);
    await settle(t);
    await t.tap(find.text(entry));
    await settle(t);
  }

  testWidgets('found in the text, kept, shown, and hidden again', (t) async {
    final id = await song('T', body, 'G');
    await t.pumpWidget(harness(db, prefs, SongDetailScreen(songId: id)));
    await settle(t);
    expect(inBar('Em'), findsNothing);
    await menu(t, 'Chord patterns');
    await t.tap(find.text('Verse: G D Em C'));
    await settle(t);
    await t.ensureVisible(find.text('Save'));
    await t.tap(find.text('Save'));
    await settle(t);
    expect(patternsOf((await songs.getSong(id))!.bodyChordPro),
        const [ChordPattern('Verse', ['G', 'D', 'Em', 'C'])]);
    expect(inBar('Em'), findsOneWidget);
    await menu(t, 'Chord patterns');
    await t.tap(find.byType(Switch));
    await settle(t);
    expect(inBar('Em'), findsNothing);
    await end(t);
  });

  testWidgets('from another song, into this key', (t) async {
    await song('Anderer', withPatterns(body, const [
      ChordPattern('Refrain', ['G', 'D', 'Em', 'C'])
    ]), 'G');
    final id = await song('T', '{title: T}\n[C]La', 'C');
    await t.pumpWidget(harness(db, prefs, SongDetailScreen(songId: id)));
    await settle(t);
    await menu(t, 'Chord patterns');
    await t.tap(find.text('From another song'));
    await settle(t);
    await t.tap(find.text('C G Am F'));
    await settle(t);
    await t.ensureVisible(find.text('Save'));
    await t.tap(find.text('Save'));
    await settle(t);
    expect(patternsOf((await songs.getSong(id))!.bodyChordPro).single.text,
        'C G Am F');
    await end(t);
  });

  testWidgets('on stage in the key that is played', (t) async {
    final id = await song('T', withPatterns(body, const [
      ChordPattern('Strophe', ['G', 'D', 'Em', 'C'])
    ]), 'G');
    await t.pumpWidget(
        harness(db, prefs, StageScreen(songId: id, transpose: 2)));
    await settle(t);
    for (final c in ['A', 'E', 'F#m', 'D']) {
      expect(inBar(c), findsOneWidget, reason: c);
    }
    await end(t);
  });
}
