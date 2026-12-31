// Words and chords out of a PDF, and tablature in cells.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/widgets/tab_text.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/pdf_sheet_text.dart';
import 'package:songsetcentral/features/songs/data/song_export.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';

const _sheet = '''
Feldweg Chords by Karla Beispiel
Difficulty: novice
Tuning: E A D G B E
Key: Bb
Capo: 3rd fret

[Intro]
G  Em  C  D

[Verse 1]
G              Em
Langsam geht der Weg nach Haus
C            D
und die Lichter gehen aus

e|--3-----0--|
B|----0------|
G|------0----|
''';

Future<Uint8List> _mono(String text) {
  final doc = pw.Document();
  final font = pw.Font.courier();
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    build: (_) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (final l in text.split('\n'))
          pw.Text(l.isEmpty ? ' ' : l,
              style: pw.TextStyle(font: font, fontSize: 10)),
      ],
    ),
  ));
  return doc.save();
}

/// Proportional letters, each chord placed over its syllable.
Future<Uint8List> _placed() {
  final doc = pw.Document();
  final font = pw.Font.helvetica();
  pw.Widget at(double x, double y, String s, [double size = 11]) =>
      pw.Positioned(
          left: x,
          top: y,
          child: pw.Text(s, style: pw.TextStyle(font: font, fontSize: size)));
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    build: (context) {
      final f = font.getFont(context);
      double w(String s) => f.stringMetrics(s).advanceWidth * 11;
      return pw.Stack(children: [
        pw.SizedBox.expand(),
        at(0, 0, 'Seilerlied', 20),
        at(0, 24, 'Karla Beispiel'),
        for (final (i, l) in const [
          [('', 'Dreh das '), ('G', 'Seil am '), ('D7', 'Morgen')],
          [('G', 'illig '), ('C', 'willig '), ('G', 'weiter')],
          [('Em', 'bis der '), ('D', 'Abend '), ('G', 'kommt')],
        ].indexed) ...[
          for (final (k, p) in l.indexed)
            if (p.$1.isNotEmpty)
              at(w([for (final q in l.take(k)) q.$2].join()), 60 + i * 30, p.$1),
          at(0, 73 + i * 30, [for (final p in l) p.$2].join()),
        ],
      ]);
    },
  ));
  return doc.save();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory folder;
  setUpAll(() async {
    Pdfrx.pdfiumModulePath =
        File('build/native_assets/linux/libpdfium.so').absolute.path;
    folder = await Directory.systemTemp.createTemp('ssc-pdf');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => folder.path);
  });
  tearDownAll(() => folder.delete(recursive: true));

  Future<Song> import(String name, Uint8List bytes) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final files = MemoryFileStore();
    final repo = SongRepository(db, files: files);
    final id =
        await SongImporter(repo, files, pdfText: pdfSheetText).import(name, bytes);
    final kept = await db.select(db.songAttachments).get();
    expect(kept.where((a) => a.kind == 'pdf'), hasLength(1));
    return (await repo.getSong(id))!;
  }

  test('a sheet with grips becomes a song with names, key and capo', () async {
    final song = await import('download_4711.pdf', await _mono(_sheet));
    expect((song.title, song.artist, song.songKey),
        ('Feldweg', 'Karla Beispiel', 'Bb'));
    expect(song.bodyChordPro, contains('{x_capo: 3}'));
    expect(song.bodyChordPro, contains('[Bb]Langsam geht de[Gm]r Weg nach Haus'));
    expect(song.bodyChordPro, contains('e|--3-----0--|\nB|----0------|'));
  });

  test('chords stand above the letter they are over', () async {
    final song = await import('Seilerlied.pdf', await _placed());
    expect(song.title, 'Seilerlied');
    expect(song.artist, 'Karla Beispiel');
    expect(song.bodyChordPro, contains('Dreh das [G]Seil am [D7]Morgen'));
    expect(song.bodyChordPro, contains('[G]illig [C]willig [G]weiter'));
    expect(song.bodyChordPro, contains('[Em]bis der [D]Abend [G]kommt'));
  });

  test('words in pieces keep their blanks, syllables stay together', () {
    // As a browser prints cells of a chord and its words.
    final runs = <List<Glyph>>[];
    for (var i = 0; i < 3; i++) {
      final y = 700.0 - i * 40;
      var x = 50.0;
      void piece(String chord, String words, double gap) {
        Glyph at(String c, double left, double y) => (
              text: c,
              left: left,
              right: left + 6,
              top: y + 9,
              bottom: y,
              spaced: false,
            );
        runs
          ..add([at(chord, x, y + 13)])
          ..add([
            for (final (i, c) in words.split('').indexed) at(c, x + i * 7, y),
          ]);
        x += words.length * 7 - 1 + gap;
      }

      piece('G', 'der', 5);
      piece('D', 'wil', 1.5);
      piece('C', 'lige', 5);
      piece('G', 'Wind', 0);
    }
    expect(sheetText([runs]), contains('G   D  C    G\nder willige Wind'));
  });

  test('a sheet this app printed comes back', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = SongRepository(db);
    final id = await repo.createSong(
        title: 'Rundlauf',
        artist: 'Wir',
        bodyChordPro: '[C]Eins und [G]zwei und [Am]drei\n'
            '[F]vier und [C]fünf und [G]sechs\n[C]sieben [G]acht\n');
    final song = await import(
        'Rundlauf.pdf', await buildSongPdf((await repo.getSong(id))!));
    expect(song.title, 'Rundlauf');
    expect(song.bodyChordPro, contains('[C]Eins und [G]zwei und [Am]drei'));
    expect(song.bodyChordPro, contains('[F]vier und [C]fünf und [G]sechs'));
  });

  test('letters, notes and other papers stay pages', () async {
    expect(await pdfSheetText(await _mono('Liebe Karla,\nA\nviele Grüße')), isNull);
    expect(await pdfSheetText(Uint8List.fromList('%PDF-1.4 x'.codeUnits)), isNull);
    Glyph g(String c, double x, double y, [bool spaced = false]) =>
        (text: c, left: x, right: x + 5, top: y + 8, bottom: y, spaced: spaced);
    List<Glyph> row(String s, double y) => [
          for (final (i, c) in s.split('').indexed)
            if (c != ' ') g(c, i * 6.0, y, i > 0 && s[i - 1] == ' '),
        ];
    final chords = [
      for (var i = 0; i < 4; i++) ...[
        row('G      D     C', 700.0 - i * 30),
        row('hier steht ein Text', 688.0 - i * 30),
      ],
    ];
    expect(sheetText([chords]), contains('G      D     C\nhier steht ein Text'));
    expect(
        sheetText([
          [...chords, row('\ue050\ue0a4\ue0a4\ue0a4', 400)]
        ]),
        isNull);
    final syllables = [
      for (var i = 0; i < 4; i++) ...[
        row('G      D     C', 700.0 - i * 30),
        row('Hal - le - lu - ja', 688.0 - i * 30),
      ],
    ];
    expect(sheetText([syllables]), isNull);
    // Two columns: the left one first.
    final two = [
      for (var i = 0; i < 8; i++) ...[
        row('G      D', 700.0 - i * 30),
        row('links steht $i', 688.0 - i * 30),
        [for (final x in row('Em     C', 700.0 - i * 30)) g(x.text, x.left + 200, x.bottom, x.spaced)],
        [for (final x in row('rechts ist $i', 688.0 - i * 30)) g(x.text, x.left + 200, x.bottom, x.spaced)],
      ],
    ];
    final read = sheetText([two])!;
    expect(read.indexOf('links steht 7'), lessThan(read.indexOf('rechts ist 0')));
  });

  test('tablature is cut at a bar', () {
    const lines = ['e|--0--1--|--3--5--|--7--|', 'B|--0--1--|--3--5--|--7--|'];
    expect(tabCuts(lines, 40), [(0, 26)]);
    expect(tabCuts(lines, 22), [(0, 20), (20, 26)]);
    expect(tabCuts(['-' * 30], 10), [(0, 10), (10, 20), (20, 30)]);
  });

  testWidgets('tablature takes the room it needs, in any letters', (t) async {
    Future<Size> at(double width) async {
      await t.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: const IntrinsicHeight(
              child: TabText('e|--0--1--|--3--5--|\nB|--0--1--|--3--5--|',
                  style: TextStyle(fontSize: 10, color: Color(0xFF000000))),
            ),
          ),
        ),
      ));
      return t.getSize(find.byType(TabText));
    }

    expect((await at(300)).height, 25);
    expect((await at(80)).height, 57);
    expect(t.takeException(), isNull);
  });
}
