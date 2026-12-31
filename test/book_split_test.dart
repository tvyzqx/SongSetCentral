// A book of songs: its table of contents, cutting pages out, bookmarks.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart' hide Page;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart' as pw show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/book_split.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/sheet_source.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/split_book_screen.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';
import 'package:songsetcentral/features/songs/widgets/stage_pdf.dart';

import 'setlists_screen_test.dart' show harness;
import 'sheet_pages_test.dart' show FakeSheet;

class _Book extends FakeSheet {
  _Book(super.count, this.contents);

  final List<SheetEntry> contents;

  @override
  Future<List<SheetEntry>> entries() async => contents;

  @override
  Future<String?> titleOn(int page) async => page == 5 ? null : 'Lied $page';
}

List<(int, int, String, bool)> view(List<BookPart> parts) =>
    [for (final p in parts) (p.first, p.last, p.title, p.chosen)];

/// A cover, a table of contents and three songs of 2, 1 and 3 pages.
Future<Uint8List> book() async {
  final doc = pw.Document();
  void page(String title, [String? entry]) => doc.addPage(pw.Page(
        pageFormat: pw.PdfPageFormat.a4,
        build: (_) => pw.Column(children: [
          entry == null
              ? pw.Text(title, style: const pw.TextStyle(fontSize: 28))
              : pw.Outline(
                  name: 'e$entry',
                  title: entry,
                  child:
                      pw.Text(title, style: const pw.TextStyle(fontSize: 28))),
          pw.Text('Worte und Weise: niemand', textScaleFactor: 0.8),
        ]),
      ));
  page('Mein Buch');
  page('Inhalt', 'Inhalt');
  page('Alter Wind', '1. Alter Wind');
  page('Zweite Seite');
  page('Morgen', '2. Morgen');
  page('Der Stern', '3. Der Stern');
  page('Strophe');
  page('Ende');
  return doc.save();
}

void main() {
  setUpAll(() => Pdfrx.pdfiumModulePath =
      File('build/native_assets/linux/libpdfium.so').absolute.path);

  test('from a table of contents to songs', () {
    final parts = partsOf(const [
      SheetEntry(title: 'Lieder A–M', page: 3, heading: true),
      SheetEntry(title: '1. Alter Wind', page: 3, depth: 1),
      SheetEntry(title: '3. Morgen', page: 7, depth: 1),
      SheetEntry(title: '2. Lied', page: 5, depth: 1, below: true),
      SheetEntry(title: '4. Nacht', page: 7, depth: 1, below: true),
      SheetEntry(title: 'Inhaltsverzeichnis', page: 9),
    ], 10);
    expect(view(parts), [
      (3, 5, 'Alter Wind', true),
      (5, 6, 'Lied', true),
      (7, 7, 'Morgen', true),
      (7, 8, 'Nacht', true),
      (9, 10, 'Inhaltsverzeichnis', false),
    ]);
  });

  test('tapping the first pages', () {
    final parts = <BookPart>[];
    togglePart(parts, 3, 10);
    togglePart(parts, 7, 10)!.title = 'Zwei';
    togglePart(parts, 5, 10);
    expect(view(parts), [(3, 4, '', true), (5, 6, '', true), (7, 10, 'Zwei', true)]);
    togglePart(parts, 1, 10);
    expect(view(parts).first, (1, 2, '', true));
    expect(togglePart(parts, 5, 10), isNull);
    expect(view(parts)[1], (3, 6, '', true));
    togglePart(parts, 1, 10);
    expect(parts.first.first, 3);
  });

  test('bookmarks are kept with the other settings', () {
    const look = PageLook(marks: [(page: 3, title: 'B', last: null), (page: 9, title: 'C', last: null)]);
    final again = PageLook.decode(look.encode());
    expect(again.marks, look.marks);
    expect(again.plain, isTrue);
    expect(again.isEmpty, isFalse);
    expect(PageLook.decode('{"cut":[0,0,0,0]}').marks, isEmpty);
    expect(PageLook.decode('{"marks":[[1],[2,"x"],"y"]}').marks,
        [(page: 2, title: 'x', last: null)]);
  });

  test('a book is read and cut, marks and margins go along', () async {
    final dir = await Directory.systemTemp.createTemp('book');
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => dir.path);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      await db.close();
      await dir.delete(recursive: true);
    });
    final store = MemoryFileStore();
    final repo = SongRepository(db, files: store);
    final files = AttachmentCacheService(repo, store);
    final id = await repo.createSong(title: 'Mein Buch');
    await repo.addFile(id, kind: 'pdf', title: 'Buch.pdf', bytes: await book());
    final file = (await repo.attachmentsOf(id)).single;
    final extras = SongExtras(db);
    await extras.savePlan(
        file.id,
        const PageLook(
            left: 0.1, order: [2, 1], marks: [(page: 3, title: 'x', last: null)]));
    await db.into(db.inkLayers).insert(InkLayersCompanion.insert(
          id: 'pdf/${file.id}',
          songId: id,
          strokesJson: InkStroke.encode(const [
            InkStroke(anchor: 3, tool: InkTool.red, points: [0, 0]),
            InkStroke(anchor: 7, tool: InkTool.blue, points: [0.1, 0.2]),
          ]),
          updatedAt: DateTime(2026),
        ));

    final cutter = (await BookCutter.open(files, file))!;
    addTearDown(cutter.dispose);
    final doc = await PdfDocument.openData((await store.read(file.fileKey!))!,
        sourceName: 'book');
    addTearDown(doc.dispose);
    final parts = partsOf(await entriesOf(doc), cutter.count);
    expect(view(parts), [
      (2, 2, 'Inhalt', false),
      (3, 4, 'Alter Wind', true),
      (5, 5, 'Morgen', true),
      (6, 8, 'Der Stern', true),
    ]);
    final text = (await doc.pages[2].loadText())!;
    expect(titleOnPage(text, doc.pages[2].height), 'Alter Wind');

    final p = parts.last;
    final pdf = await cutter.cut(p.first, p.last);
    final song = await repo.createFromBook(file, pdf,
        title: 'Der/Stern', first: p.first, last: p.last);
    final made = (await repo.attachmentsOf(song)).single;
    expect(made.title, 'Der Stern.pdf');
    final small = await PdfDocument.openData((await store.read(made.fileKey!))!,
        sourceName: 'small');
    addTearDown(small.dispose);
    expect(small.pages, hasLength(3));
    expect((await small.pages.first.loadText())!.fullText, contains('Der Stern'));
    final look = await extras.plan(made.id);
    expect((look.left, look.order), (0.1, null));
    expect(look.marks, isEmpty);
    final ink = await (db.select(db.inkLayers)
          ..where((t) => t.id.equals('pdf/${made.id}')))
        .getSingle();
    final stroke = InkStroke.decode(ink.strokesJson).single;
    expect((stroke.anchor, stroke.tool), (2, InkTool.blue));
    // The book is as it was.
    expect(await repo.attachmentsOf(id), hasLength(1));
    expect(cutter.count, 8);
  });

  group('on the screen', () {
    late AppDatabase db;
    late SharedPreferences prefs;
    late String id, file;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      final repo = SongRepository(db);
      id = await repo.createSong(title: 'Buch');
      await repo.createSong(title: 'Morgen');
      await repo.addAttachment(songId: id, kind: 'pdf', title: 'Buch.pdf');
      file = (await repo.attachmentsOf(id)).single.id;
    });
    tearDown(() => db.close());

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 60));
      }
    }

    /// The database answers outside of the test's own time.
    Future<void> stored(WidgetTester t) async {
      for (var i = 0; i < 5; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await settle(t);
      }
    }

    Future<void> show(WidgetTester t, Widget child, Size size,
        [List<SheetEntry> contents = const []]) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(harness(db, prefs, child, overrides: [
        sheetPagesProvider.overrideWith((ref, _) async {
          final pages = SheetPages(_Book(12, contents));
          ref.onDispose(pages.dispose);
          return pages;
        }),
      ]));
      await settle(t);
    }

    Future<void> close(WidgetTester t) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    }

    const contents = [
      SheetEntry(title: '1. Alter Wind', page: 2),
      SheetEntry(title: '2. Morgen', page: 6),
      SheetEntry(title: '3. Stern', page: 8),
    ];

    testWidgets('songs from the table of contents', (t) async {
      await show(t, SplitBookScreen(songId: id, attachmentId: file),
          const Size(390, 844), contents);
      expect(find.text('Alter Wind'), findsOneWidget);
      expect(find.text('Pages 2 to 5'), findsOneWidget);
      expect(find.text('A song in your library already has this title.'),
          findsOneWidget);
      expect(find.text('Create 2 songs'), findsOneWidget);
      await t.tap(find.text('Pages 2 to 5'));
      await settle(t);
      await t.tap(find.byTooltip('Last page: Decrease'));
      await settle(t);
      await t.tap(find.text('Apply'));
      await settle(t);
      expect(find.text('Pages 2 to 4'), findsOneWidget);
      await t.tap(find.text('Select all'));
      await settle(t);
      expect(find.text('Create 3 songs'), findsOneWidget);
      await close(t);
    });

    testWidgets('songs by tapping where they begin', (t) async {
      await show(t, SplitBookScreen(songId: id, attachmentId: file),
          const Size(1180, 820));
      expect(find.text('Create songs'), findsOneWidget);
      for (final n in ['1', '5', '3']) {
        await t.tap(find.text(n));
        await settle(t);
      }
      expect(find.text('Create 3 songs'), findsOneWidget);
      expect(find.text('Lied 1'), findsNWidgets(2), reason: 'read from it');
      expect(find.text('Pages 3 to 4'), findsOneWidget);
      expect(find.text('Pages 5 to 12'), findsOneWidget);
      expect(find.text('A song begins here'), findsOneWidget);
      await t.enterText(find.byType(TextField).last, 'Stern');
      await settle(t);
      expect(find.text('A song begins here'), findsNothing);
      // Tapped again: it belongs to the one before.
      await t.tap(find.text('Lied 3').last);
      await settle(t);
      expect(find.text('Pages 1 to 4'), findsOneWidget);
      expect(find.text('Create 2 songs'), findsOneWidget);
      await close(t);
    });

    testWidgets('bookmarks on the stage', (t) async {
      await show(
          t, StageScreen(songId: id), const Size(390, 844), contents);
      int shown() => t.widget<SheetPage>(find.byType(SheetPage)).page;
      Future<void> open() async {
        await t.tap(find.byTooltip('Bookmarks'));
        await settle(t);
      }

      await open();
      await t.tap(find.text('2. Morgen'));
      await settle(t);
      expect(shown(), 6);
      t.widget<Slider>(find.byType(Slider)).onChanged!(8);
      await settle(t);
      await open();
      await t.tap(find.text('Bookmark page 9'));
      await stored(t);
      expect(find.text('Lied 9'), findsOneWidget);
      expect(find.text('Bookmark page 9'), findsNothing);
      await t.tap(find.byTooltip('Rename'));
      await settle(t);
      await t.enterText(find.byType(TextField), 'Coda');
      await t.tap(find.text('Save'));
      await stored(t);
      expect(
          (await t.runAsync(() => SongExtras(db).plan(file)))!.marks,
          [(page: 9, title: 'Coda', last: null)]);
      await t.tap(find.text('1. Alter Wind'));
      await settle(t);
      expect(shown(), 2);
      await open();
      await t.tap(find.text('Coda'));
      await settle(t);
      expect(shown(), 9);
      await open();
      await t.tap(find.byTooltip('Remove bookmark'));
      await stored(t);
      expect(find.text('Coda'), findsNothing);
      await close(t);
    });
  });
}
