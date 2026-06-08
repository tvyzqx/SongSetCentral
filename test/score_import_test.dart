import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/score_import.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';

const _musicXml = '''
<score-partwise version="4.0">
  <work><work-title>XML Tune</work-title></work>
  <identification><creator type="composer">Comp</creator></identification>
  <part-list><score-part id="P1"><part-name>Voice</part-name></score-part></part-list>
  <part id="P1"><measure number="1">
    <attributes><divisions>1</divisions></attributes>
    <harmony><root><root-step>C</root-step></root><kind>major</kind></harmony>
    <note><pitch><step>C</step><octave>4</octave></pitch><duration>4</duration><type>whole</type>
      <lyric><text>do</text></lyric></note>
  </measure></part>
</score-partwise>
''';

const _gpif = '''
<GPIF>
  <Score><Title>GP Tune</Title></Score>
  <Tracks><Track id="0"><Name>Guitar</Name>
    <Staves><Staff><Properties>
      <Property name="Tuning"><Pitches>40 45 50 55 59 64</Pitches></Property>
    </Properties></Staff></Staves></Track></Tracks>
  <MasterBars><MasterBar><Time>4/4</Time><Bars>0</Bars></MasterBar></MasterBars>
  <Bars><Bar id="0"><Clef>G2</Clef><Voices>0</Voices></Bar></Bars>
  <Voices><Voice id="0"><Beats>0</Beats></Voice></Voices>
  <Beats><Beat id="0"><Rhythm ref="0"/><Notes>0</Notes></Beat></Beats>
  <Notes><Note id="0"><Properties>
    <Property name="String"><String>0</String></Property>
    <Property name="Fret"><Fret>3</Fret></Property>
  </Properties></Note></Notes>
  <Rhythms><Rhythm id="0"><NoteValue>Quarter</NoteValue></Rhythm></Rhythms>
</GPIF>
''';

Uint8List _gpZip() {
  final a = Archive()..addFile(ArchiveFile.string('Content/score.gpif', _gpif));
  return Uint8List.fromList(ZipEncoder().encode(a));
}

void main() {
  group('parseMusicScoreFile dispatch', () {
    test('routes MusicXML by extension', () {
      final score = parseMusicScoreFile(
          Uint8List.fromList(utf8.encode(_musicXml)), 'tune.musicxml');
      expect(score?.work.title, 'XML Tune');
    });

    test('routes a .gp Guitar Pro container', () {
      final score = parseMusicScoreFile(_gpZip(), 'riff.gp');
      expect(score?.work.title, 'GP Tune');
      expect(score?.parts.single.isFretted, isTrue);
    });

    test('falls back to content sniffing for an unknown extension', () {
      final score = parseMusicScoreFile(
          Uint8List.fromList(utf8.encode(_musicXml)), 'mystery.dat');
      expect(score?.work.title, 'XML Tune');
    });

    test('returns null for junk', () {
      expect(parseMusicScoreFile(Uint8List.fromList([1, 2, 3]), 'x.bin'), isNull);
    });

    test('flags an unsupported legacy Guitar Pro file', () {
      const banner = 'FICHIER GUITAR PRO v5.10';
      final legacy = Uint8List.fromList([banner.length, ...ascii.encode(banner)]);
      expect(isUnsupportedGuitarPro(legacy, 'song.gp5'), isTrue);
      expect(isUnsupportedGuitarPro(_gpZip(), 'song.gp'), isFalse);
    });
  });

  group('SongRepository.importSongScore', () {
    late AppDatabase db;
    late SongRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = SongRepository(db);
    });
    tearDown(() => db.close());

    test('creates a song with body, scoreDoc and parts from MusicXML', () async {
      final score = parseMusicScoreFile(
          Uint8List.fromList(utf8.encode(_musicXml)), 'tune.musicxml')!;
      final id = await repo.importSongScore(score, fallbackTitle: 'tune');

      final song = await repo.getSong(id);
      expect(song!.title, 'XML Tune');
      expect(song.artist, 'Comp');
      expect(song.bodyChordPro, contains('do')); // derived ChordPro body
      expect(song.bodyChordPro, contains('[C]'));
      expect(song.scoreDoc, isNotNull);

      final reloaded = await repo.loadSongScore(id);
      expect(reloaded!.toJson(), score.toJson());

      final parts = await repo.watchSongParts(id).first;
      expect(parts.single.name, 'Voice');
    });

    test('uses the fallback title when the score has none', () async {
      final score = parseMusicScoreFile(_gpZip(), 'riff.gp')!
          .copyWith(work: const Work());
      final id = await repo.importSongScore(score, fallbackTitle: 'My Riff');
      final song = await repo.getSong(id);
      expect(song!.title, 'My Riff');
    });
  });
}
