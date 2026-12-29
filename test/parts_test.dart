// Parts of a score: other names and instruments, copies, parts of other files.
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/music/part_edit.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_edit.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/voice_match.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/my_voice.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/widgets/song_voices_tab.dart';

import 'setlists_screen_test.dart' show harness;

/// One part with the notes [steps] (a bar each), written in [fifths].
String _xml(String name, List<String> steps,
        {int fifths = 0, int chromatic = 0}) =>
    '<score-partwise version="3.1"><part-list><score-part id="P1">'
    '<part-name>$name</part-name></score-part></part-list><part id="P1">'
    '${[
      for (final (i, s) in steps.indexed)
        '<measure number="${i + 1}">'
            '${i > 0 ? '' : '<attributes><divisions>1</divisions><key><fifths>$fifths</fifths></key>'
                '<time><beats>4</beats><beat-type>4</beat-type></time>'
                '<clef><sign>G</sign><line>2</line></clef>'
                '${chromatic == 0 ? '' : '<transpose><chromatic>$chromatic</chromatic></transpose>'}</attributes>'}'
            '<note><pitch><step>${s[0]}</step>'
            '${s.length > 1 ? '<alter>1</alter>' : ''}<octave>4</octave></pitch>'
            '<duration>4</duration><type>whole</type></note></measure>',
    ].join()}</part></score-partwise>';

SongScore _score(String xml) =>
    MusicXmlScoreImport.fromBytes(Uint8List.fromList(utf8.encode(xml)))!;

/// What sounds, bar by bar.
List<int> _sound(Part p) => [
      for (final m in p.measures)
        for (final v in m.voices)
          for (final e in v.events)
            for (final n in e.pitches) n.midiNote! + p.transposeSemitones,
    ];

void main() {
  final song = _score(_xml('Sopran', ['C', 'E', 'G']));

  test('a copy has its own notes, name and place', () {
    var s = duplicatePart(song, 'P1');
    expect([for (final p in s.parts) p.name], ['Sopran', 'Sopran 2']);
    expect({for (final p in s.parts) p.id}, hasLength(2));
    s = transposeEvent(
        s,
        const ScoreAddress(
            partIndex: 1, measureIndex: 1, voiceIndex: 0, eventIndex: 0),
        -4);
    expect(_sound(s.parts[0]), [60, 64, 67]);
    expect(_sound(s.parts[1]), [60, 60, 67]);
    s = duplicatePart(s, 'P1');
    expect([for (final p in s.parts) p.name],
        ['Sopran', 'Sopran 3', 'Sopran 2']);
    s = movePart(s, 2, 0);
    expect([for (final p in s.parts) p.position], [0, 1, 2]);
    s = removePart(s, 'P1');
    expect(s.partById('P1'), isNull);
    expect(removePart(song, 'P1').parts, hasLength(1), reason: 'never none');
  });

  test('assigned: name, kind and sound; the notes stay', () {
    final s = assignPart(song, 'P1',
        name: 'Cello', kind: PartKind.instrument, program: 42);
    expect(s.parts.single.instrument!.midiProgram, 42);
    expect(_sound(s.parts.single), _sound(song.parts.single));
  });

  test('a file in another key is moved to the key of the song', () {
    final alto = _score(_xml('Alt', ['D', 'F#', 'A'], fifths: 2));
    final fit = comparePart(song, alto);
    expect((fit.key, fit.otherKey, fit.move), ('C', 'D', -2));
    final s = addParts(song, alto, {'P1'}, move: fit.move);
    expect(_sound(s.parts[1]), [60, 64, 67]);
    expect(s.global.keySignatures.single.fifths, 0);
    expect(comparePart(song, song).move, 0);
  });

  test('minor and major are compared by their signs', () {
    final fSharpMinor = _score(_xml('Bass', ['F#'], fifths: 3)
        .replaceFirst('</fifths>', '</fifths><mode>minor</mode>'));
    final g = _score(_xml('Alt', ['G'], fifths: 1));
    final fit = comparePart(fSharpMinor, g);
    expect((fit.key, fit.otherKey, fit.move), ('F#m', 'G', 2));
    expect(comparePart(fSharpMinor, _score(_xml('Alt', ['A'], fifths: 3))).move,
        0);
  });

  test('a clarinet written in D sounds in C and keeps its own key', () {
    final clarinet =
        _score(_xml('Klarinette', ['D', 'F#', 'A'], fifths: 2, chromatic: -2));
    final fit = comparePart(song, clarinet);
    expect((fit.otherKey, fit.move), ('C', 0));
    final s = addParts(song, clarinet, {'P1'});
    expect(_sound(s.parts[1]), [60, 64, 67]);
    final xml = songScoreToMusicXml(s, visibleParts: {s.parts[1].id});
    expect(xml, contains('<fifths>2</fifths>'));
  });

  test('a shorter file gets empty bars, a longer one makes them for all', () {
    final short = _score(_xml('Alt', ['C']));
    expect(comparePart(song, short).otherBars, 1);
    expect(addParts(song, short, {'P1'}).parts[1].measures, hasLength(3));
    final long = _score(_xml('Alt', ['C', 'C', 'C', 'C', 'C']));
    expect(addParts(song, long, {'P1'}).parts[0].measures, hasLength(5));
  });

  group('page', () {
    late AppDatabase db;
    late SharedPreferences prefs;
    late SongRepository repo;
    late String id;
    final files = MemoryFileStore();
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repo = SongRepository(db, files: files);
      id = await repo.importSongScore(song, fallbackTitle: 'Lied');
    });
    tearDown(() => db.close());

    testWidgets('duplicate, assign, and add from a file', (t) async {
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      Future<void> settle() async {
        for (var i = 0; i < 14; i++) {
          await t.pump(const Duration(milliseconds: 60));
        }
      }

      await t.pumpWidget(harness(
          db,
          prefs,
          // The size matters for the sheet.
          MediaQuery(
            data: const MediaQueryData(size: Size(390, 900)),
            child: SongVoicesTab(songId: id),
          )));
      await settle();
      expect(find.text('Sopran'), findsOneWidget);

      await t.tap(find.byTooltip('More actions'));
      await settle();
      await t.tap(find.text('Duplicate'));
      await settle();
      expect(find.text('Sopran 2'), findsOneWidget);

      await t.tap(find.text('Sopran 2'));
      await settle();
      await t.ensureVisible(find.text('Cello'));
      await settle();
      await t.tap(find.text('Cello'));
      await settle();
      expect(find.text('Cello'), findsOneWidget);
      expect(find.text('Sopran 2'), findsNothing);
      await t.pump(const Duration(seconds: 5));
      await settle();
      expect(t.takeException(), isNull);

      final saved = (await t.runAsync(() => repo.loadSongScore(id)))!;
      expect([for (final p in saved.parts) p.name], ['Sopran', 'Cello']);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    });

    testWidgets('the notes of a file stay; all changes go into one version',
        (t) async {
      Future<void> settle() async {
        for (var i = 0; i < 14; i++) {
          await t.pump(const Duration(milliseconds: 60));
        }
      }

      final xml = Uint8List.fromList(utf8.encode(_xml('Sopran', ['C', 'E'])));
      final own = (await t.runAsync(() => repo.importSongScore(
          _score(_xml('Sopran', ['C', 'E'])),
          fallbackTitle: 'Datei', original: xml, fileName: 'a.musicxml')))!;
      await t.pumpWidget(harness(
          db,
          prefs,
          MediaQuery(
            data: const MediaQueryData(size: Size(800, 600)),
            child: SongVoicesTab(songId: own),
          ),
          files: files));
      await settle();
      for (var i = 0; i < 3; i++) {
        await t.tap(find.byTooltip('More actions').first);
        await settle();
        await t.tap(find.text('Duplicate'));
        await settle();
      }
      final versions = (await t.runAsync(() => repo.getVersions(own)))!;
      expect(versions, hasLength(1));
      expect(find.textContaining('original notes'), findsNothing);
      expect((await t.runAsync(() => repo.loadSongScore(own)))!.parts,
          hasLength(1));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    });

    testWidgets('the dialog for a file says what does not fit', (t) async {
      Future<void> settle() async {
        for (var i = 0; i < 14; i++) {
          await t.pump(const Duration(milliseconds: 60));
        }
      }

      await t.pumpWidget(harness(
        db,
        prefs,
        ProviderScope(
          overrides: [
            partFileChooserProvider.overrideWithValue(() async => PickedFile(
                name: 'alt.musicxml',
                bytes: Uint8List.fromList(
                    utf8.encode(_xml('Alt', ['D', 'F#'], fifths: 2))))),
          ],
          child: SongVoicesTab(songId: id),
        ),
      ));
      await settle();
      await t.tap(find.text('Part from a file'));
      await settle();
      expect(find.text('The file is in D, the song in C.'), findsOneWidget);
      expect(find.textContaining('The file has 2 bars, the song 3'),
          findsOneWidget);
      await t.tap(find.text('Add'));
      await settle();
      expect(find.text('Alt'), findsOneWidget);
      final saved = (await t.runAsync(() => repo.loadSongScore(id)))!;
      expect(_sound(saved.parts[1]), [60, 64]);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    });

    group('one list of voices', () {
      Future<void> settle(WidgetTester t) async {
        for (var i = 0; i < 14; i++) {
          await t.pump(const Duration(milliseconds: 60));
        }
      }

      Future<void> show(WidgetTester t, String song) async {
        await t.pumpWidget(harness(
            db,
            prefs,
            MediaQuery(
              data: const MediaQueryData(size: Size(800, 600)),
              child: SongVoicesTab(songId: song),
            )));
        await settle(t);
      }

      Future<void> end(WidgetTester t) async {
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 3));
      }

      Future<String> file(String song, String voice, String title) async {
        final v = await repo.addVoice(songId: song, name: voice, position: 0);
        await repo.addAttachment(
            songId: song, kind: 'link', title: title,
            remoteUrl: 'https://example.org', voiceId: v);
        return v;
      }

      testWidgets('files are with the part of the same name; the rest is '
          'assigned, and nothing is lost', (t) async {
        await t.runAsync(() async {
          await file(id, 'soprano', 'Sopran langsam');
          await file(id, 'Männer', 'Männerprobe');
        });
        await show(t, id);
        expect(find.text('Sopran'), findsOneWidget);
        expect(find.text('soprano'), findsNothing);
        expect(find.text('Sopran langsam'), findsOneWidget);
        expect(find.text('Without notes'), findsOneWidget);
        expect(find.text('Männer'), findsOneWidget);

        await t.ensureVisible(find.text('Assign'));
        await t.tap(find.text('Assign'));
        await settle(t);
        await t.tap(find.descendant(
            of: find.byType(SimpleDialog), matching: find.text('Sopran')));
        await settle(t);
        expect(find.text('Männer'), findsNothing);
        expect(find.text('Without notes'), findsNothing);
        expect(find.text('Männerprobe'), findsOneWidget);
        expect(find.text('Sopran langsam'), findsOneWidget);
        await end(t);
      });

      testWidgets('a part takes its files along when it is renamed',
          (t) async {
        await t.runAsync(() => file(id, 'Sopran', 'Sopran langsam'));
        await show(t, id);
        await t.tap(find.text('Sopran'));
        await settle(t);
        await t.ensureVisible(find.text('Cello'));
        await settle(t);
        await t.tap(find.text('Cello'));
        await settle(t);
        await t.pump(const Duration(seconds: 5));
        expect(find.text('Cello'), findsOneWidget);
        expect(find.text('Without notes'), findsNothing);
        expect(find.text('Sopran langsam'), findsOneWidget);
        await end(t);
      });

      testWidgets('without notes the voices stay, but none are made',
          (t) async {
        final (plain, empty) = (await t.runAsync(() async => (
              await repo.createSong(title: 'Text', bodyChordPro: '[G]la'),
              await repo.createSong(title: 'Leer', bodyChordPro: '[G]la'),
            )))!;
        await t.runAsync(() => file(plain, 'Bass', 'Bass langsam'));
        await show(t, plain);
        expect(find.text('Bass'), findsOneWidget);
        expect(find.text('Bass langsam'), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsNothing);
        await show(t, empty);
        await end(t);
      });

      testWidgets('the voice of the settings also counts in groups',
          (t) async {
        final c = ProviderContainer(
            overrides: [appDatabaseProvider.overrideWithValue(db)]);
        final mine = MyVoiceRepository(db);
        await t.runAsync(() async {
          await mine.save('local', VoiceKind.vocal, 'Bass', preferred: true);
          c.listen(voicesInUseProvider('g'), (_, _) {});
          Future<List<String>> wishes() async {
            await Future<void>.delayed(const Duration(milliseconds: 80));
            return [for (final v in c.read(voicesInUseProvider('g'))) v.wish];
          }

          expect(await wishes(), ['Bass']);
          await mine.save('g', VoiceKind.vocal, 'Tenor', preferred: true);
          expect(await wishes(), ['Tenor']);
        });
        c.dispose();
        await end(t);
      });
    });
  });
}
