// What a file did not say is asked for; the capo of the original.
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/routing/app_router.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/song_io.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/song_detail_screen.dart';
import 'package:songsetcentral/features/songs/song_editor_screen.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

void main() {
  late AppDatabase db;
  late SongRepository repo;
  late SharedPreferences prefs;
  final files = MemoryFileStore();
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = SongRepository(db, files: files);
    SharedPreferences.setMockInitialValues({'song_rights_read': 1});
    prefs = await SharedPreferences.getInstance();
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(milliseconds: 10));
  }

  Widget scope(Widget child, {List<ChosenFile> chosen = const []}) =>
      ProviderScope(overrides: [
        appDatabaseProvider.overrideWithValue(db),
        fileStoreProvider.overrideWithValue(files),
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
        filesChooserProvider.overrideWithValue(() async => chosen),
      ], child: child);

  Future<void> show(WidgetTester t, Widget page) async {
    await t.pumpWidget(scope(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: page,
    )));
    await settle(t);
  }

  void large(WidgetTester t) {
    t.view.physicalSize = const Size(390, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  /// The page for importing within the app.
  Future<void> importPage(WidgetTester t, List<ChosenFile> chosen) async {
    large(t);
    await t.pumpWidget(scope(
      Consumer(builder: (context, ref, _) {
        final router = ref.watch(appRouterProvider);
        return MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        );
      }),
      chosen: chosen,
    ));
    await settle(t);
    final context = t.element(find.byType(Navigator).first);
    ProviderScope.containerOf(context).read(appRouterProvider).go('/songs/import');
    await settle(t);
  }

  ChosenFile file(String name, String text) =>
      ChosenFile(name: name, read: () async => Uint8List.fromList(utf8.encode(text)));

  testWidgets('pasted words get a title and an artist', (t) async {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => call.method == 'Clipboard.getData'
            ? {'text': '[G]Hallo [D]du'}
            : null);
    await importPage(t, const []);
    await t.tap(find.text('From the clipboard'));
    await settle(t);
    expect(find.text('What is the song called?'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('names-title')), 'Karla');
    await t.enterText(find.byKey(const ValueKey('names-artist')), 'Hallo');
    await t.pump();
    await t.tap(find.text('Swap title and artist'));
    await t.pump();
    await t.tap(find.text('Save'));
    await settle(t);
    final song = (await db.select(db.songs).get()).single;
    expect((song.title, song.artist), ('Hallo', 'Karla'));
    expect(find.byType(SongDetailScreen), findsOneWidget);
    await close(t);
  });

  testWidgets('a file with both names opens without a question', (t) async {
    await importPage(t, [file('x.txt', 'Title: Weg\nArtist: Karla\n\nG  D\nHallo du')]);
    await t.tap(find.text('Choose files'));
    await settle(t);
    await settle(t);
    expect(find.text('What is the song called?'), findsNothing);
    expect(find.byType(SongDetailScreen), findsOneWidget);
    await close(t);
  });

  testWidgets('many files: the names are asked when the person wants', (t) async {
    await importPage(t, [
      file('eins.cho', '[C]eins'),
      file('zwei.cho', '{title: Zwei}\n{artist: Wir}\n[C]zwei'),
      file('drei.cho', '[C]drei'),
    ]);
    await t.tap(find.text('Choose files'));
    await settle(t);
    await settle(t);
    await t.tap(find.text('2 songs have no artist'));
    await settle(t);
    await t.enterText(find.byKey(const ValueKey('names-artist')), 'Karla');
    await t.pump();
    await t.tap(find.text('Save'));
    await settle(t);
    // The next one; later is fine.
    expect(find.text('What is the song called?'), findsOneWidget);
    await t.tap(find.text('Later'));
    await settle(t);
    expect(find.text('One song has no artist'), findsOneWidget);
    await close(t);
  });

  testWidgets('the capo of the original is where the song opens', (t) async {
    large(t);
    final id = await repo.importChordPro(
        content: '{key: Bb}\n{x_capo: 3}\n[Bb]Hallo [Gm]du', fallbackTitle: 'T');
    await show(t, SongDetailScreen(songId: id));
    expect(find.byTooltip('Key Bb'), findsOneWidget);
    expect(find.byTooltip('Capo 3 · shapes as in G'), findsOneWidget);
    expect(find.text('Em'), findsOneWidget);
    await t.tap(find.byTooltip('Capo 3 · shapes as in G'));
    await settle(t);
    expect(find.textContaining('(original)'), findsWidgets);
    await close(t);
    await show(t, StageScreen(songId: id));
    expect(find.text('Em'), findsOneWidget);
    await close(t);
  });

  testWidgets('an old song with grips is put right with one tap, and back',
      (t) async {
    large(t);
    const old = '{key: Bb}\n[G]Hallo [Em]du [D]da';
    final id = await repo.createSong(title: 'T', bodyChordPro: old);
    await repo.updateSong(id, const SongsCompanion(songKey: Value('Bb')));
    await show(t, SongDetailScreen(songId: id));
    await t.tap(find.byTooltip('No capo'));
    await settle(t);
    await t.ensureVisible(find.byKey(const ValueKey('capo')));
    await t.tap(find.byKey(const ValueKey('capo')));
    await settle(t);
    await t.tap(find.textContaining('Fret 3').last);
    await settle(t);
    await t.ensureVisible(find.text('These are shapes already'));
    await t.tap(find.text('These are shapes already'));
    await settle(t);
    var song = (await repo.getSong(id))!;
    expect(song.bodyChordPro, contains('[Bb]Hallo [Gm]du [F]da'));
    expect(song.bodyChordPro, contains('{x_capo: 3}'));
    expect(song.songKey, 'Bb');
    expect(find.text('Em'), findsOneWidget);
    await t.tap(find.text('Undo').last);
    await settle(t);
    song = (await repo.getSong(id))!;
    expect(song.bodyChordPro, old);
    await close(t);
  });

  testWidgets('the editor has the capo beside the key', (t) async {
    large(t);
    final id = await repo.createSong(
        title: 'T', bodyChordPro: '[G]Hallo [Em]du [D]da');
    await repo.updateSong(id, const SongsCompanion(songKey: Value('Bb')));
    // A version must not end up in the original.
    final v = await repo.createVersion(songId: id, name: 'Hoch');
    await repo.updateVersion(v, const SongVersionsCompanion(transpose: Value(2)));
    await repo.setActiveVersion(id, v);
    await show(t, Builder(builder: (context) => TextButton(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => SongEditorScreen(songId: id))),
        child: const Text('go'))));
    await t.tap(find.text('go'));
    await settle(t);
    await t.ensureVisible(find.byKey(const ValueKey('song-capo')));
    await t.tap(find.byKey(const ValueKey('song-capo')));
    await settle(t);
    await t.tap(find.textContaining('Fret 3').last);
    await settle(t);
    final box = find.widgetWithText(CheckboxListTile, 'The chords in the text are shapes');
    expect(t.widget<CheckboxListTile>(box).value, isTrue);
    await t.tap(find.text('Save').last);
    await settle(t);
    final song = (await repo.getSong(id))!;
    expect(song.bodyChordPro, contains('[Bb]Hallo [Gm]du [F]da'));
    expect(song.bodyChordPro, contains('{x_capo: 3}'));
    expect(song.songKey, 'Bb');
    // Another program gets the grips and the usual word.
    expect(songToChordPro(song),
        allOf(contains('{capo: 3}'), contains('[G]Hallo [Em]du [D]da')));
    await close(t);
  });
}
