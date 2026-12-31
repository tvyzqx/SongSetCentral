// Tablature is switched on under the plain notes, for the strings one plays.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/music/harmony_text.dart';
import 'package:songsetcentral/core/notation/verovio_view_io.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/song_detail_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

import 'support/abc.dart';

void main() {
  testWidgets('under the notes, off at first', (t) async {
    t.view.physicalSize = const Size(390, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var xml = '';
    VerovioView.stub = (v) {
      xml = v.musicXml;
      return const SizedBox.expand();
    };
    addTearDown(() => VerovioView.stub = null);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final score = loadSongs().firstWhere((s) => hasHarmonies(s.score)).score;
    final id = await SongRepository(db).importSongScore(score, fallbackTitle: 'Lied');
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    await t.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SongDetailScreen(songId: id, initialTab: SongTab.score),
      ),
    ));
    await settle();
    expect(xml, isNotEmpty);
    expect(xml, isNot(contains('TAB')));
    await t.tap(find.text('View').first);
    await settle();
    await t.tap(find.text('Tablature below the notes'));
    await settle();
    expect(xml, contains('<sign>TAB</sign>'));
    expect(xml, contains('<staff-lines>6</staff-lines>'));
    expect(xml, contains('id="PGT"'));
    await t.tap(find.text('Ukulele'));
    await settle();
    expect(xml, contains('<staff-lines>4</staff-lines>'));
    await t.tap(find.text('Chord shapes'));
    await settle();
    expect(xml, isNot(contains('id="PGT"')));
    // One of the two stays.
    await t.tap(find.text('Melody'));
    await settle();
    expect(xml, contains('id="PGT"'));
    expect(xml, isNot(contains('id="P0T"')));
    expect(prefs.getString('tab_look'), 'ukulele,grips');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(milliseconds: 10));
  });
}
