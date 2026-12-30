// Key and steps are two ways to say the same; the capo changes the shapes only.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/notation/verovio_view_io.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/song_view.dart';
import 'package:songsetcentral/features/songs/song_detail_screen.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';
import 'package:songsetcentral/features/songs/widgets/key_capo.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

import 'support/abc.dart';

/// The whole screen counts, so not the harness of the other tests: it says
/// that the screen has no size.
Widget app(AppDatabase db, SharedPreferences prefs, Widget page) => ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: page,
      ),
    );

void main() {
  test('another key stays in the octave the song is in', () {
    expect(nearestSteps(2, 0), 2);
    expect(nearestSteps(7, 0), -5);
    expect(nearestSteps(6, 0), 6);
    expect(nearestSteps(0, -12), -12);
    expect(nearestSteps(2, -12), -10);
    expect(nearestSteps(11, 36), 35);
    for (var from = -36; from <= 36; from++) {
      for (var n = 0; n < 12; n++) {
        final s = nearestSteps(n, from);
        expect(s % 12, n);
        expect(s.abs(), lessThanOrEqualTo(maxTranspose));
      }
    }
  });


  late AppDatabase db;
  late SongRepository repo;
  late SharedPreferences prefs;
  late String song;
  const body = '{title: T}\n[G]Hello [D]world [Em]again';

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = SongRepository(db);
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    song = await repo.createSong(title: 'T', bodyChordPro: body);
    await (db.update(db.songs)..where((s) => s.id.equals(song)))
        .write(const SongsCompanion(songKey: Value('G')));
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> show(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(app(db, prefs, page));
    await settle(tester);
  }

  Future<void> choose(WidgetTester tester, String list, String item) async {
    await tester.ensureVisible(find.byKey(ValueKey(list)));
    await settle(tester);
    await tester.tap(find.byKey(ValueKey(list)));
    await settle(tester);
    await tester.tap(find.text(item).last);
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  testWidgets('steps change the key, the key changes the steps',
      (tester) async {
    await show(tester, SongDetailScreen(songId: song));
    await tester.tap(find.byTooltip('Key G'));
    await settle(tester);
    expect(find.text('G (original)'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Transpose up'));
      await settle(tester);
    }
    expect(find.byTooltip('Key A (+2, original G)'), findsOneWidget);
    expect(find.text('Semitones +2'), findsOneWidget);
    expect(find.text('F#m'), findsOneWidget);

    await choose(tester, 'key', 'F');
    expect(find.text('Semitones -2'), findsOneWidget);
    expect(find.byTooltip('Key F (-2, original G)'), findsOneWidget);
    expect(find.text('Dm'), findsOneWidget);
    await choose(tester, 'key', 'G (original)');
    expect(find.text('Semitones 0'), findsOneWidget);
    expect(find.byTooltip('Key G'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a capo changes the shapes, not the key, and is kept',
      (tester) async {
    await show(tester, SongDetailScreen(songId: song));
    await tester.tap(find.byTooltip('No capo'));
    await settle(tester);
    await choose(tester, 'capo', 'Fret 2: shapes as in F');
    expect(find.byTooltip('Key G'), findsOneWidget);
    expect(find.byTooltip('Capo 2 · shapes as in F'), findsOneWidget);
    expect(find.text('C'), findsOneWidget);
    expect(find.text('Dm'), findsOneWidget);
    expect(find.text('Em'), findsNothing);
    // Both together: A with capo 2 is gripped as G.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Transpose up'));
      await settle(tester);
    }
    expect(find.byTooltip('Capo 2 · shapes as in G'), findsOneWidget);
    expect(find.text('Em'), findsOneWidget);
    await close(tester);

    // The song opens in its key again; the capo is still there, on the stage
    // of a song without notes too.
    await show(tester, SongDetailScreen(songId: song));
    expect(find.byTooltip('Key G'), findsOneWidget);
    expect(find.byTooltip('Capo 2 · shapes as in F'), findsOneWidget);
    await close(tester);
    await show(tester, StageScreen(songId: song));
    expect(find.text('2 · F shapes'), findsOneWidget);
    expect(find.text('Dm'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a key saved as a version is what the song opens with',
      (tester) async {
    await show(tester, SongDetailScreen(songId: song));
    await tester.tap(find.byTooltip('Key G'));
    await settle(tester);
    expect(find.text('Save as version'), findsNothing);
    await choose(tester, 'key', 'Bb');
    await tester.ensureVisible(find.text('Save as version'));
    await settle(tester);
    await tester.tap(find.text('Save as version'));
    await settle(tester);
    expect(find.text('In Bb'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.byTooltip('Key Bb (+3, original G)'), findsOneWidget);
    await close(tester);

    await show(tester, SongDetailScreen(songId: song));
    expect(find.byTooltip('Key Bb (+3, original G)'), findsOneWidget);
    expect(find.text('Gm'), findsOneWidget);
    expect((await repo.getSong(song))!.bodyChordPro, body);
    await close(tester);
  });

  test('one original key, whatever the versions do', () async {
    final s = (await repo.getSong(song))!;
    Future<({String? key, int steps})> of(int moved,
        {String? key, String text = ''}) async {
      final id = await repo.createVersion(songId: song, name: 'V');
      await repo.updateVersion(
          id,
          SongVersionsCompanion(
              transpose: Value(moved),
              songKey: Value(key),
              bodyChordPro: Value(text)));
      return originalKeyOf(viewSong(s, await repo.getVersion(id)));
    }

    expect(originalKeyOf(viewSong(s, null)), (key: 'G', steps: 0));
    expect(await of(2), (key: 'G', steps: 2));
    expect(await of(14), (key: 'G', steps: 14), reason: 'octaves are kept');
    expect(await of(0, key: 'A', text: '[A]own'), (key: 'G', steps: 2),
        reason: 'own text says only its key');
    expect(originalKeyOf(viewSong(s, null, keyOverride: 'F')),
        (key: 'G', steps: -2));
  });

  testWidgets('versions are changed beside the key, with one original',
      (tester) async {
    final id = await repo.createVersion(songId: song, name: 'High');
    await repo.updateVersion(
        id, const SongVersionsCompanion(transpose: Value(2)));
    await repo.setActiveVersion(song, id);
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(tester, SongDetailScreen(songId: song));
    await tester.tap(find.byTooltip('Key A (+2, original G)'));
    await settle(tester);
    expect(find.text('A (current)'), findsOneWidget);
    expect(find.text('Semitones +2'), findsOneWidget);
    expect(find.text('Reset'), findsNothing);
    await tester.tap(find.byTooltip('Transpose up'));
    await settle(tester);
    expect(find.text('Bb (current)'), findsOneWidget);
    expect(find.text('Semitones +3'), findsOneWidget);
    await tester.tap(find.text('Reset'));
    await settle(tester);
    expect(find.text('A (current)'), findsOneWidget);
    await tester.tap(find.text('Original'));
    await settle(tester);
    expect(find.text('G (original)'), findsOneWidget);
    expect(find.byTooltip('Key G'), findsOneWidget);
    expect((await repo.getSong(song))!.activeVersionId, '');
    await tester.tap(find.text('High'));
    await settle(tester);
    expect(find.text('A (current)'), findsOneWidget);
    // The octaves stand whole beside their buttons.
    final down = tester.getCenter(find.byTooltip('Octave down'));
    expect(tester.getCenter(find.byTooltip('Octave up')).dy, down.dy);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('the notes name the key once moved, also when opened again',
      (tester) async {
    VerovioView.stub = (_) => const SizedBox.expand();
    addTearDown(() => VerovioView.stub = null);
    final score = loadSongs().first.score;
    final id = await repo.importSongScore(score, fallbackTitle: 'Noten');
    await show(tester, SongDetailScreen(songId: id, initialTab: SongTab.score));
    final sheet = find.byTooltip('Key');
    Future<String> keyIn() async {
      await tester.tap(sheet.first);
      await settle(tester);
      final box = tester.widget<DropdownButton<int>>(
          find.byKey(const ValueKey('key')));
      return '${box.value}';
    }

    expect(await keyIn(), '0');
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Transpose up'));
      await settle(tester);
    }
    await settle(tester);
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);
    expect(await keyIn(), '2');
    // The button and the line above the notes say it, too.
    expect(find.textContaining('(+2)'), findsNWidgets(2));
    await close(tester);
  });

  test('a version with own text and notes is moved with them', () async {
    final score = loadSongs().first.score;
    final from = await repo.createVersion(
        songId: song, name: 'Band', songKey: 'A', bodyChordPro: '[A]Eigen [E]es');
    await repo.updateVersion(
        from, SongVersionsCompanion(scoreDoc: Value(encodeSongScore(score))));
    final original = (await repo.getSong(song))!;
    final id = await repo.createVersionInKey(original,
        from: await repo.getVersion(from), steps: 1, name: 'Hoch');
    final v = (await repo.getVersion(id))!;
    final view = viewSong(original, v);
    expect(view.song.songKey, 'Bb');
    expect(view.song.bodyChordPro, contains('[Bb]Eigen [F]es'));
    expect(v.scoreDoc, isNot((await repo.getVersion(from))!.scoreDoc));
    expect(view.scoreTranspose, 0);
    // Never further than the server allows.
    final far = await repo.createVersionInKey(original,
        from: v.copyWith(transpose: 9), steps: 5, name: 'Weit');
    expect((await repo.getVersion(far))!.transpose, 14);
    final further = await repo.createVersionInKey(original,
        from: v.copyWith(transpose: 30), steps: 10, name: 'Zu weit');
    expect((await repo.getVersion(further))!.transpose, 28);
  });

  test('capo is kept with the song', () {
    expect(SongView.decode(const SongView(capo: 3).encode()).capo, 3);
    expect(signedSteps(-3), '-3');
  });

  test('which server knows limits', () {
    bool at(String? v) =>
        ServerInfo(inviteOnly: true, minAppVersion: '0', serverVersion: v)
            .atLeast(accountPageVersion);
    expect([for (final v in ['0.1.5', '0.1.6', '0.1.10', '0.2.0', '1.0.0', 'v0.1.6-3-gab']) at(v)],
        [false, true, true, true, true, true]);
    expect((at(null), at(''), at('dev')), (true, true, true));
  });
}
