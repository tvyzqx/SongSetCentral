// Moving here from forScore: its list of files and its setlists.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/book_split.dart';
import 'package:songsetcentral/features/songs/data/forscore.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/import_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

const _head = 'Filename,Title,Start Page (Bookmark),End Page (Bookmark),Arranger,'
    'Genres,Tags,Books,Reference,Rating,Difficulty,Minutes,Seconds,keysf,keymi';
const _list = '$_head\n'
    'Alter_Wind.pdf,Alter Wind im März,,,"Muster, Eva","Folk, Tanz",'
    '"Fest, leise",Sommer,,5,2,2,34,2,0\n'
    // The file has "ü" as one sign, the list as two.
    'Fru\u0308hling - Lied.pdf,Fru\u0308hling - Lied,,,,,,,,0,0,,,-3,1\n'
    'Buch.pdf,Buch,,,,,,,,0,0,,,,\n'
    'Buch.pdf,"Lied ""Eins""",2,3,,,,,,0,0,,,,\n'
    'Buch.pdf,Lied Zwei,5,5,,,,,,0,0,,,,\n'
    'Weg.pdf,Weg,,,Niemand,,,,,0,0,,,,\n';
const _set = '<?xml version="1.0" encoding="UTF-8" ?>\n'
    '<forScore kind="setlist" version="1.0" title="Sommerfest">\n'
    '<score title="Buch" path="Buch.pdf" />\n'
    '<score title="Alter Wind im März" path="Alter_Wind.pdf" />\n'
    '<score title="Weg" path="Weg.pdf" />\n</forScore>';

Uint8List _bytes(String s) => Uint8List.fromList(utf8.encode(s));
ChosenFile _file(String name, String text) =>
    ChosenFile(name: name, read: () async => _bytes(text));

void main() {
  setUpAll(() {
    Pdfrx.pdfiumModulePath =
        File('build/native_assets/linux/libpdfium.so').absolute.path;
    final temp = Directory.systemTemp.createTempSync('ssc');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => temp.path);
    addTearDown(() => temp.deleteSync(recursive: true));
  });

  group('the list', () {
    test('columns count by their place, for they can have other names', () {
      final rows = readForScoreTable(_bytes(_list))!;
      expect(rows, hasLength(6));
      final r = rows.first;
      expect((r.title, r.composer, r.genre, r.seconds, r.key),
          ('Alter Wind im März', 'Muster, Eva', 'Folk, Tanz', 154, 'D'));
      expect(r.tags, ['Fest', 'leise', 'Sommer']);
      // Only the name of the file: no title.
      expect(rows[1].title, isNull);
      expect(rows[1].key, 'Cm');
      expect(rows[2].isEmpty, isTrue);
      expect((rows[3].title, rows[3].first, rows[3].last), ('Lied "Eins"', 2, 3));
    });

    test('semicolons, UTF-16, line ends of Windows, a table made by hand', () {
      const text = 'Datei;Titel;Komponist\r\na.pdf;"Zeile 1\r\nZeile 2";X\r\n';
      final wide = Uint8List.fromList([
        0xff, 0xfe, //
        for (final c in text.codeUnits) ...[c & 0xff, c >> 8],
      ]);
      final r = readForScoreTable(wide)!.single;
      expect((r.file, r.title, r.composer), ('a.pdf', 'Zeile 1\r\nZeile 2', 'X'));
    });

    test('anything else is none', () {
      expect(readForScoreTable(_bytes('Name,Alter\nEva,3')), isNull);
      expect(readForScoreTable(_bytes('')), isNull);
      expect(readForScoreSet(_bytes('<x title="a"/>')), isNull);
      expect(readForScoreSet(_bytes('PK..')), isNull);
      expect(readForScoreSet(_bytes(_set))!.songs, hasLength(3));
    });
  });

  test('bookmarks that say where a piece ends come before the contents', () {
    const contents = [SheetEntry(title: 'Teil', page: 1)];
    final parts = partsOf(
        piecesIn(contents, const [
          (page: 2, title: 'A', last: 3),
          (page: 7, title: 'eigenes', last: null),
          (page: 5, title: 'B', last: 99),
        ]),
        10);
    expect([for (final p in parts) (p.title, p.first, p.last)],
        [('A', 2, 3), ('B', 5, 10)]);
    expect(piecesIn(contents, const [(page: 7, title: 'x', last: null)]),
        contents);
  });

  testWidgets('files, list and setlist at once; nothing before the yes',
      (t) async {
    t.view.physicalSize = const Size(390, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final files = MemoryFileStore();
    SharedPreferences.setMockInitialValues({'song_rights_read': 1});
    final prefs = await SharedPreferences.getInstance();
    final book = pw.Document();
    for (var i = 0; i < 6; i++) {
      book.addPage(pw.Page(build: (_) => pw.Text('$i')));
    }
    final pages = await t.runAsync(book.save);
    var chosen = [
      _file('Export.csv', _list),
      _file('Sommerfest.4ss', _set),
      _file('Alter_Wind.pdf', '%PDF-1.4 eins'),
      _file('Frühling - Lied.pdf', '%PDF-1.4 zwei'),
      ChosenFile(name: 'Buch.pdf', read: () async => pages!),
    ];
    await t.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        fileStoreProvider.overrideWithValue(files),
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        sharedPreferencesProvider.overrideWith((ref) async => prefs),
        filesChooserProvider.overrideWithValue(() async => chosen),
      ],
      child: const MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: ImportScreen(),
      ),
    ));
    await t.pump();
    Future<void> settle() async {
      for (var i = 0; i < 25; i++) {
        await t.runAsync(() => Future<void>.delayed(
            const Duration(milliseconds: 4)));
        await t.pump(const Duration(milliseconds: 40));
      }
    }

    // As long as it takes: reading a PDF is slow on a busy computer.
    Future<void> until(Finder what) async {
      for (var i = 0; i < 40 && what.evaluate().isEmpty; i++) {
        await settle();
      }
      expect(what, findsOneWidget);
    }

    await t.tap(find.text('Choose files'));
    await until(find.text('From forScore'));
    expect(find.textContaining('2 songs get'), findsOneWidget);
    expect(find.textContaining('2 bookmarks in 1 file'), findsOneWidget);
    expect(find.text('1 setlist: Sommerfest'), findsOneWidget);
    expect(find.textContaining('1 file is missing'), findsOneWidget);
    Future<Map<String, Song>> songs() async => {
          for (final s in await db.select(db.songs).get()) s.title: s,
        };
    expect((await songs()).keys,
        unorderedEquals(['Alter Wind', 'Frühling - Lied', 'Buch']));

    await t.tap(find.text('Use these'));
    await until(find.text('Taken over from forScore'));
    // Small, but divided by what the list says.
    await until(find.text('6 pages: split into single songs'));
    final now = await songs();
    final wind = now['Alter Wind im März']!;
    expect((wind.composer, wind.genre, wind.songKey, wind.durationSeconds),
        ('Muster, Eva', 'Folk, Tanz', 'D', 154));
    expect(now['Frühling - Lied']!.songKey, 'Cm');
    expect({for (final x in await db.select(db.tags).get()) x.label},
        {'Fest', 'leise', 'Sommer'});
    final repo = SongRepository(db, files: files);
    Future<List<PageMark>> marksThere() async => PageLook.decode(
            (await db.select(db.pagePlans).getSingle()).planJson)
        .marks;
    final marks = await marksThere();
    expect(marks, [
      (page: 2, title: 'Lied "Eins"', last: 3),
      (page: 5, title: 'Lied Zwei', last: 5),
    ]);
    final set = (await SetlistRepository(db).setlists()).single;
    final items = await (db.select(db.setlistItems)
          ..where((x) => x.setlistId.equals(set.id)))
        .get()
      ..sort((a, b) => a.position.compareTo(b.position));
    expect([for (final i in items) i.songId], [now['Buch']!.id, wind.id]);

    // Once more, after the person changed a song: nothing of it is lost.
    await repo.updateSong(
        wind.id, const SongsCompanion(composer: Value('Ich'), title: Value('Wind')));
    await t.tap(find.text('Clear list'));
    await settle();
    chosen = [_file('Export.csv', _list), _file('Sommerfest.4ss', _set)];
    await t.tap(find.text('Choose files'));
    await until(find.textContaining('already here'));
    await t.tap(find.text('Use these'));
    await until(find.text('Taken over from forScore'));
    final again = (await songs())['Wind']!;
    expect(again.composer, 'Ich');
    expect(await marksThere(), marks);
    expect(await SetlistRepository(db).setlists(), hasLength(1));
    expect(await db.select(db.songTags).get(), hasLength(3));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });
}
