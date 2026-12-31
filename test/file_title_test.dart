// Titles from the names of files and from what stands in a PDF.
import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/file_title.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/import_screen.dart';
import 'package:songsetcentral/features/songs/many_songs_screen.dart';
import 'package:songsetcentral/features/songs/widgets/selection_bar.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

Uint8List _pdf(String info) => Uint8List.fromList(latin1.encode(
    '%PDF-1.4\n11 0 obj << /Title (falsch) >> endobj\n'
    '1 0 obj << $info >> endobj\ntrailer << /Root 2 0 R /Info 1 0 R >>\n%%EOF'));

ChosenFile _file(String name, [String info = '']) =>
    ChosenFile(name: name, read: () async => _pdf('$info /Subject ($name)'));

void main() {
  test('numbers, signs and copies go, titles stay', () {
    const same = [
      '99 Luftballons', '500 Miles', 'Ave Maria', '7', '4 33', 'Lied 2', //
    ];
    for (final t in same) {
      expect(fileTitle(t), t);
    }
    expect(fileTitle('102_Alter_Wind', numbered: true), 'Alter Wind');
    expect(fileTitle('12 Alter Wind', numbered: true), 'Alter Wind');
    expect(fileTitle('01 Alter Wind'), 'Alter Wind');
    expect(fileTitle('3. Alter Wind'), 'Alter Wind');
    expect(fileTitle('12 - Alter Wind'), 'Alter Wind');
    expect(fileTitle('Alter Wind (1)'), 'Alter Wind');
    expect(fileTitle('Alter Wind Kopie 2'), 'Alter Wind');
    expect(areNumbered(['1_a.pdf', '2_b.pdf', '3_c.pdf', 'd.pdf']), isTrue);
    expect(areNumbered(['99 L.pdf', '7 Y.pdf', '500 M.pdf', for (var i = 0; i < 20; i++) 'x$i']), isFalse);
    expect(areNumbered(['99 Luftballons.pdf']), isFalse);
  });

  test('a line in the name: two parts, unless one is an instrument', () {
    expect(dashParts('Leonard Cohen - Hallelujah'),
        (first: 'Leonard Cohen', second: 'Hallelujah'));
    expect(dashParts('Blauer Garten - Klavier'), isNull);
    expect(dashParts('Blauer Garten – Violine 2'), isNull);
    expect(dashParts('Blauer Garten - in D'), isNull);
    expect(dashParts('Sing-Along'), isNull);
  });

  test('what a notation program wrote into a PDF', () {
    expect(
        pdfInfo(_pdf(r'/Title (Der \(alte\) Mond) /Author (E. Muster) /Creator (MuseScore 4)')),
        (title: 'Der (alte) Mond', composer: 'E. Muster'));
    // Who sat at the computer is not the composer.
    expect(pdfInfo(_pdf('/Title (Lied.docx) /Author (Anna) /Creator (Word)')),
        (title: 'Lied', composer: null));
    expect(pdfInfo(_pdf('/Title <FEFF00DC006200650072>')).title, 'Über');
    expect(pdfInfo(_pdf('/Title (untitled) /Author (anonymous)')),
        (title: null, composer: null));
    expect(pdfInfo(Uint8List.fromList([1, 2, 3])).title, isNull);
  });

  group('on the page', () {
    late AppDatabase db;
    late SongRepository repo;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = SongRepository(db, files: MemoryFileStore());
    });
    tearDown(() => db.close());

    Future<void> open(WidgetTester t, Widget page,
        [List<ChosenFile> files = const []]) async {
      t.view.physicalSize = const Size(390, 2000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({'song_rights_read': 1});
      final prefs = await SharedPreferences.getInstance();
      final router = GoRouter(initialLocation: '/', routes: [
        GoRoute(
            path: '/',
            builder: (_, _) => const Text('home'),
            routes: [GoRoute(path: 'page', builder: (_, _) => page)]),
      ]);
      addTearDown(router.dispose);
      await t.pumpWidget(ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          fileStoreProvider.overrideWithValue(MemoryFileStore()),
          sharedPreferencesInstanceProvider.overrideWithValue(prefs),
          sharedPreferencesProvider.overrideWith((ref) async => prefs),
          filesChooserProvider.overrideWithValue(() async => files),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
        ),
      ));
      router.push('/page');
      await t.pumpAndSettle();
    }

    Future<void> close(WidgetTester t) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    }

    testWidgets('asked once who the artist is, for all files', (t) async {
      await open(t, const ImportScreen(), [
        _file('Leonard Cohen - Hallelujah.pdf'),
        _file('Anna Muster - Mond.pdf'),
        _file('Blauer Garten - Klavier.pdf'),
        _file('scan0001.pdf', '/Title (Abendlied)'),
      ]);
      await t.tap(find.text('Choose files'));
      await t.pumpAndSettle();
      expect(find.textContaining('2 names have a dash'), findsOneWidget);
      // Choosing more files is still at the top.
      expect(t.getTopLeft(find.text('Choose files')).dy,
          lessThan(t.getTopLeft(find.text('Import')).dy));
      await t.tap(find.text('“Leonard Cohen”'));
      await t.pumpAndSettle();
      expect(find.textContaining('have a dash'), findsNothing);
      final songs = await db.select(db.songs).get();
      expect({for (final s in songs) s.title: s.artist}, {
        'Hallelujah': 'Leonard Cohen',
        'Mond': 'Anna Muster',
        'Blauer Garten - Klavier': null,
        'Abendlied': null,
      });
      expect(find.text('Edit all 4 songs'), findsOneWidget);
      await close(t);
    });

    testWidgets('several songs at once: empty fields change nothing',
        (t) async {
      final a = await repo.createSong(title: 'A');
      final b = await repo.createSong(title: 'B');
      final c = await repo.createSong(title: 'C');
      await repo.updateSong(
          a, const SongsCompanion(composer: Value('Alt'), genre: Value('x')));
      final church = await repo.createTag('Kirche');
      final old = await repo.createTag('Alt');
      await repo.setSongTags(a, {old, church});
      await open(t, ManySongsScreen(ids: [a, b]));
      expect(find.text('Kirche (1 of 2)'), findsOneWidget);
      await t.enterText(find.widgetWithText(TextField, 'Artist'), 'Chor');
      await t.tap(find.text('Kirche (1 of 2)'));
      await t.pump();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(find.text('home'), findsOneWidget);
      final songs = {for (final s in await db.select(db.songs).get()) s.id: s};
      expect((songs[a]!.artist, songs[a]!.composer, songs[a]!.genre),
          ('Chor', 'Alt', 'x'));
      expect((songs[b]!.artist, songs[b]!.composer), ('Chor', null));
      expect(songs[c]!.artist, isNull);
      final tags = await db.select(db.songTags).get();
      expect({for (final x in tags) (x.songId, x.tagId)},
          {(a, old), (a, church), (b, church)});
      await close(t);
    });

    testWidgets('several songs are deleted after one question', (t) async {
      final ids = [
        for (final n in const ['A', 'B', 'C']) await repo.createSong(title: n),
      ];
      await open(
          t,
          Consumer(builder: (context, ref, _) {
            // The list is read here on the real page.
            ref.watch(songsStreamProvider);
            return Scaffold(
              body: TextButton(
                onPressed: () => ref
                    .read(songSelectionProvider.notifier)
                    .state = {ids[0], ids[2]},
                child: const Text('choose'),
              ),
              bottomNavigationBar: SelectionBar(all: ids),
            );
          }));
      await t.tap(find.text('choose'));
      await t.pumpAndSettle();
      Future<Set<String>> left() async => {
            for (final s in await db.select(db.songs).get())
              if (!s.deleted) s.title,
          };
      await t.tap(find.text('Delete'));
      await t.pumpAndSettle();
      expect(find.text('Delete 2 songs?'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(await left(), {'A', 'B', 'C'});
      await t.tap(find.text('Delete'));
      await t.pumpAndSettle();
      await t.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.text('Delete')));
      await t.pumpAndSettle();
      expect(await left(), {'B'});
      await close(t);
    });
  });
}
