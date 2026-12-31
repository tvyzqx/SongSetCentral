// ZIP files, OpenSong and doubtful texts through the queue; photos as pages;
// the song book.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/photo_pages.dart';
import 'package:songsetcentral/features/songs/data/song_book.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/text_review_screen.dart';

import 'setlists_screen_test.dart' show harness;

const _openSong = '<song><title>Offen</title><lyrics>[V]\n.G\n La</lyrics></song>';

void main() {
  late AppDatabase db;
  late MemoryFileStore files;
  late SharedPreferences prefs;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    files = MemoryFileStore();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });
  tearDown(() => db.close());

  Uint8List zip(Map<String, List<int>> of) {
    final a = Archive();
    for (final e in of.entries) {
      a.addFile(ArchiveFile(e.key, e.value.length, e.value));
    }
    return Uint8List.fromList(ZipEncoder().encode(a));
  }

  Future<(ProviderContainer, List<ImportJob>)> run(String name, List<int> bytes) async {
    final c = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      fileStoreProvider.overrideWithValue(files),
      sharedPreferencesProvider.overrideWith((ref) async => prefs),
    ]);
    addTearDown(c.dispose);
    c.listen(importQueueProvider, (_, _) {});
    await c.read(importQueueProvider.notifier).add(
        [ChosenFile(name: name, read: () async => Uint8List.fromList(bytes))]);
    return (c, c.read(importQueueProvider));
  }

  test('a ZIP file: everything that can be read, nothing hidden', () async {
    final (c, jobs) = await run('Lieder.zip', zip({
      'Lieder/Eins.cho': utf8.encode('{title: Eins}\n[C]Hallo'),
      'Lieder/Zwei.txt': utf8.encode('A\nHallo du'),
      'Lieder/Offen': utf8.encode(_openSong),
      'Lieder/Choral.musicxml': File('test/data/choral.musicxml').readAsBytesSync(),
      'Lieder/Foto.jpg': [1, 2, 3],
      'Lieder/Notiz': utf8.encode('kein Song'),
      '__MACOSX/Lieder/._Eins.cho': utf8.encode('x'),
      '.versteckt.txt': utf8.encode('x'),
    }));
    expect({for (final j in jobs) j.name: j.state}, {
      'Lieder.zip': ImportState.done,
      'Eins.cho': ImportState.done,
      'Zwei.txt': ImportState.done,
      'Offen': ImportState.done,
      'Choral.musicxml': ImportState.done,
      'Notiz': ImportState.failed,
    });
    expect(c.read(photoFilesProvider).single.name, 'Foto.jpg');
    final songs = await db.select(db.songs).get();
    expect({for (final s in songs) s.title}, containsAll(['Eins', 'Zwei', 'Offen']));
    expect(songs.firstWhere((s) => s.title == 'Offen').bodyChordPro, contains('[G]La'));
    // The doubtful one is on the list, also after a restart.
    final two = songs.firstWhere((s) => s.title == 'Zwei');
    expect(c.read(textReviewsProvider), {two.id: 1});
    expect(prefs.getString('text_reviews'), contains(two.id));
  });

  test('a ZIP file without songs says so', () async {
    final (_, jobs) = await run('leer.zip', zip({'a.mp3': [1]}));
    expect(jobs.single.problem, ImportProblem.zipEmpty);
    final (_, bad) = await run('kaputt.zip', [0x50, 0x4b, 3, 4, 9]);
    expect(bad.single.state, ImportState.failed);
  });

  testWidgets('the doubtful line is decided and the song has the result', (t) async {
    final id = await SongImporter(SongRepository(db, files: files), files)
        .import('Lied.txt', utf8.encode('A\nHallo du'));
    await t.pumpWidget(
        harness(db, prefs, TextReviewScreen(songId: id), files: files));
    for (var i = 0; i < 40 && find.text('Chord or word?').evaluate().isEmpty; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Chord or word?'), findsOneWidget);
    await t.tap(find.text('Words'));
    await t.pump();
    expect(t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Words')).selected, isTrue);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  group('photos', () {
    PhotoPage page({int turns = 0}) {
      final p = img.Image(width: 40, height: 80);
      return PhotoPage(id: 1, bytes: img.encodeJpg(p), width: 40, height: 80, turns: turns);
    }

    test('turning four times is the same, and the kept part turns along', () {
      var p = page().copyWith(corners: const [
        Offset(0.1, 0.2), Offset(0.6, 0.2), Offset(0.6, 0.9), Offset(0.1, 0.9), //
      ]);
      expect(p.ratio, closeTo(0.5 * 0.5 / 0.7, 1e-9));
      p = p.turned();
      expect(p.turnedRatio, 2);
      expect(p.corners[0].dx, closeTo(0.1, 1e-9));
      expect(p.corners[0].dy, closeTo(0.1, 1e-9));
      expect(p.corners[2].dx, closeTo(0.8, 1e-9));
      expect(p.corners[2].dy, closeTo(0.6, 1e-9));
      p = p.turned().turned().turned();
      expect(p.corners[0].dx, closeTo(0.1, 1e-9));
      expect(p.corners[2].dy, closeTo(0.9, 1e-9));
    });

    test('become a PDF with one page each', () async {
      final pdf = await buildPhotoPdf('Lied', [page(), page(turns: 1)]);
      final text = latin1.decode(pdf);
      expect(text, startsWith('%PDF'));
      expect(RegExp(r'/Type\s*/Page\b').allMatches(text), hasLength(2));
    });
  });

  test('song book: cover, contents and every song', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final repo = SongRepository(db);
    final songs = <BookSong>[];
    for (var i = 0; i < 40; i++) {
      final id = await repo.createSong(title: 'Lied $i', artist: i.isEven ? '周杰伦' : 'Trad');
      final song = (await repo.getSong(id))!;
      songs.add(i == 3
          ? BookSong.pages(song, [img.encodePng(img.Image(width: 60, height: 80)), img.encodePng(img.Image(width: 60, height: 80))])
          : BookSong.text(song, document: ChordProDocument.parse(
              [for (var n = 0; n < (i == 0 ? 90 : 4); n++) '[G]Zeile $n [D]hier'].join('\n'))));
    }
    final pdf = await buildSongBook(title: 'Sommer', line: 'Chor', contents: 'Inhalt', songs: songs);
    final text = latin1.decode(pdf);
    final pages = RegExp(r'/Type\s*/Page\b').allMatches(text).length;
    // Cover, two pages of contents, 38 short songs, a long one, two pictures.
    expect(pages, greaterThanOrEqualTo(1 + 2 + 38 + 3 + 2));
    expect(text, contains('song39'));
    File('/tmp/ssc-heft.pdf').writeAsBytesSync(pdf);
  });
}
