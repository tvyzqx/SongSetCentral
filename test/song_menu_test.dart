// The menu of a song on a small phone, and what moved out of it: the ways to
// give a song away, and the sound files of its parts.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/notation/verovio_view_io.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/song_detail_screen.dart';
import 'package:songsetcentral/features/songs/widgets/chord_patterns_sheet.dart';
import 'package:songsetcentral/features/songs/widgets/export_sheet.dart';
import 'package:songsetcentral/features/songs/widgets/practice_track.dart';
import 'package:songsetcentral/features/songs/widgets/song_voices_tab.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';


class _Player extends Fake implements SongPlayer {
  final rendered = <PlaybackSchedule>[];
  @override
  final status = ValueNotifier(PlaybackStatus.idle);
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
  @override
  Future<Uint8List> render(PlaybackSchedule schedule) async {
    rendered.add(schedule);
    return Uint8List(100);
  }
}

Part _part(String id, String name, int octave) => Part(
      id: id,
      name: name,
      kind: PartKind.voice,
      measures: [
        Measure(index: 0, voices: [
          Voice(events: [
            MusicEvent(
                duration: const NoteDuration(base: 'whole'),
                pitches: [Pitch(step: 'C', octave: octave)]),
          ]),
        ]),
      ],
    );

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;
  late MemoryFileStore files;
  late SongRepository songs;
  late _Player player;
  late String id;

  setUp(() async {
    VerovioView.stub = (_) => const SizedBox.expand();
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    files = MemoryFileStore();
    songs = SongRepository(db, files: files);
    player = _Player();
    id = await songs.importSongScore(
        SongScore(parts: [
          _part('P1', 'Sopran', 5),
          _part('P2', 'Alt', 4),
          _part('P3', 'Bass', 3),
        ]),
        fallbackTitle: 'Lied');
  });
  tearDown(() {
    VerovioView.stub = null;
    return db.close();
  });

  /// The system makes no M4A here.
  void noEncoder(WidgetTester t) {
    const channel = MethodChannel('app.tvelope.songsetcentral/audio_file');
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester t, Widget page,
      {Size size = const Size(375, 667),
      double text = 1,
      String lang = 'en'}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
        fileStoreProvider.overrideWithValue(files),
        songPlayerProvider.overrideWithValue(player),
      ],
      child: MaterialApp(
        locale: Locale(lang),
        theme: AppTheme.light(),
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(text)),
          child: child!,
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: page,
      ),
    ));
    await settle(t);
  }

  Future<void> end(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  }

  testWidgets('the whole menu is on a small phone', (t) async {
    await open(t, SongDetailScreen(songId: id));
    await t.tap(find.byType(PopupMenuButton<String>).last);
    await settle(t);
    final entries = find.byType(PopupMenuItem<String>);
    expect(entries, findsAtLeastNWidgets(8));
    for (final e in entries.evaluate()) {
      final box = t.getRect(find.byWidget(e.widget));
      expect(box.top, greaterThanOrEqualTo(0));
      expect(box.bottom, lessThanOrEqualTo(667));
    }
    expect(find.text('Export'), findsOneWidget);
    await end(t);
  });

  testWidgets('every part as a file of its own, with its name', (t) async {
    noEncoder(t);
    await open(t, SongDetailScreen(songId: id));
    await t.tap(find.byType(PopupMenuButton<String>).last);
    await settle(t);
    await t.tap(find.text('Export'));
    await settle(t);
    await t.tap(find.text('As a sound file'));
    await settle(t);
    // Not white, as the icons in the bar it was opened from.
    final close = find.byTooltip('Close').last;
    final icon = find.descendant(
        of: close, matching: find.byType(Icon), matchRoot: true);
    final ground = Theme.of(t.element(close)).colorScheme;
    expect(IconTheme.of(t.element(icon.first)).color, isNot(ground.onPrimary));
    // All that are shown are chosen already.
    await t.tap(find.text('One file per part'));
    await settle(t);
    expect(find.text('Listen to Sopran'), findsOneWidget);
    expect(find.text('Share 3 files'), findsOneWidget);
    await t.ensureVisible(find.text('Keep with the song'));
    await settle(t);
    await t.tap(find.text('Keep with the song'));
    await settle(t);
    expect(player.rendered, hasLength(3));
    // Each with the notes of one part only, behind the count-in.
    expect([
      for (final s in player.rendered)
        [for (final n in s.notes) if (n.channel != 9) n.key],
    ], [[72], [60], [48]]);
    expect([for (final a in await songs.attachmentsForSongs([id])) a.title], [
      'Lied - Sopran.wav',
      'Lied - Alt.wav',
      'Lied - Bass.wav',
    ]);
    await end(t);
  });

  testWidgets('two parts on one staff, from the menu of a part', (t) async {
    await open(t, Scaffold(body: SongVoicesTab(songId: id)));
    await t.tap(find.byTooltip('More actions').first);
    await settle(t);
    await t.tap(find.text('Put together with a part'));
    await settle(t);
    expect(find.text('Sopran + Alt'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Put parts together'));
    await settle(t);
    final saved = (await t.runAsync(() => songs.loadSongScore(id)))!;
    expect([for (final p in saved.parts) p.name],
        ['Sopran', 'Alt', 'Sopran + Alt', 'Bass']);
    await end(t);
  });

  testWidgets('a set says that it has the song already', (t) async {
    final sets = SetlistRepository(db, songs: songs);
    final twice = await sets.createSetlist(name: 'Zweimal');
    await sets.createSetlist(name: 'Ohne');
    await sets.addSong(twice, id);
    await sets.addSong(twice, id);
    await open(t, SongDetailScreen(songId: id));
    await t.tap(find.byType(PopupMenuButton<String>).last);
    await settle(t);
    await t.tap(find.text('Add to a setlist'));
    await settle(t);
    expect(find.text('Ohne'), findsOneWidget);
    expect(find.text('Already in it 2 times'), findsOneWidget);
    // It only says so.
    await t.tap(find.text('Zweimal'));
    await settle(t);
    expect(await sets.items(twice), hasLength(3));
    await end(t);
  });

  for (final lang in ['de', 'en', 'es', 'fr', 'it']) {
    for (final (size, text) in const [
      (Size(320, 568), 2.0),
      (Size(667, 375), 1.3),
    ]) {
      testWidgets('the new sheets fit: $lang, ${size.width.round()} dp',
          (t) async {
        await songs.updateSong(
            id,
            const SongsCompanion(
                bodyChordPro: Value('{title: Lied}\n'
                    '{x_patterns: Strophe und Zwischenspiel: G D Em C | '
                    'Am7 D7 Gmaj7 Cmaj7; Refrain: C G}\n'
                    '[G]La [D]la [Em]la [C]la [G]la [D]la [Em]la [C]la')));
        final l10n = lookupAppLocalizations(Locale(lang));
        late BuildContext page;
        late WidgetRef ref;
        final request = songRequest(id);
        await open(
          t,
          Consumer(builder: (context, r, _) {
            page = context;
            ref = r;
            r.watch(songVersionViewProvider(request));
            r.watch(songRequestScoreProvider(request));
            return const Scaffold();
          }),
          size: size,
          text: text,
          lang: lang,
        );
        Future<void> shown(Future<void> Function() open, String title) async {
          open().ignore();
          await settle(t);
          expect(find.text(title), findsWidgets);
          expect(t.takeException(), isNull, reason: title);
          Navigator.of(page).pop();
          await settle(t);
        }

        await shown(() => showExportSheet(page, ref, request: request),
            l10n.exportTitle);
        await shown(
            () => showPracticeTrack(page,
                request: request,
                score: ref.read(songRequestScoreProvider(request)).value!,
                parts: {'P1', 'P2'}),
            l10n.trackTitle);
        await shown(
            () => showPatternsSheet(
                page, ref.read(songVersionViewProvider(request)).value!),
            l10n.patterns);
        await end(t);
      });
    }
  }
}
