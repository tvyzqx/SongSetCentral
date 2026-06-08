import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/music/song_score.dart';

const _xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<score-partwise version="4.0">
  <work><work-title>Imported Song</work-title></work>
  <identification>
    <creator type="composer">J. S. Composer</creator>
    <creator type="lyricist">L. Writer</creator>
    <rights>© 2026 Test</rights>
  </identification>
  <part-list>
    <score-part id="P1">
      <part-name>Voice</part-name>
      <part-abbreviation>Vo</part-abbreviation>
      <midi-instrument><midi-program>53</midi-program><midi-channel>1</midi-channel></midi-instrument>
    </score-part>
    <score-part id="P2"><part-name>Guitar</part-name></score-part>
  </part-list>
  <part id="P1">
    <measure number="1">
      <attributes>
        <divisions>2</divisions>
        <key><fifths>-1</fifths><mode>major</mode></key>
        <time><beats>3</beats><beat-type>4</beat-type></time>
        <clef><sign>G</sign><line>2</line></clef>
      </attributes>
      <direction>
        <direction-type><dynamics><mf/></dynamics></direction-type>
        <sound tempo="90"/>
      </direction>
      <harmony>
        <root><root-step>B</root-step><root-alter>-1</root-alter></root>
        <kind text="m7">minor-seventh</kind>
        <bass><bass-step>D</bass-step></bass>
      </harmony>
      <note>
        <pitch><step>G</step><octave>4</octave></pitch>
        <duration>3</duration><type>quarter</type><dot/>
        <tie type="start"/>
        <lyric number="1"><syllabic>single</syllabic><text>Hel-</text></lyric>
      </note>
      <note>
        <pitch><step>A</step><alter>1</alter><octave>4</octave></pitch>
        <duration>1</duration><type>eighth</type>
        <tie type="stop"/>
      </note>
      <note><rest/><duration>2</duration><type>quarter</type></note>
    </measure>
    <measure number="2">
      <note>
        <pitch><step>C</step><octave>5</octave></pitch>
        <duration>2</duration><type>quarter</type>
        <notations><articulations><staccato/></articulations></notations>
      </note>
      <note>
        <chord/>
        <pitch><step>E</step><octave>5</octave></pitch>
        <duration>2</duration><type>quarter</type>
      </note>
    </measure>
  </part>
  <part id="P2">
    <measure number="1">
      <attributes>
        <divisions>1</divisions>
        <clef><sign>TAB</sign></clef>
        <transpose><chromatic>0</chromatic><octave-change>-1</octave-change></transpose>
      </attributes>
      <note><rest measure="yes"/><duration>3</duration></note>
    </measure>
    <measure number="2"><note><rest measure="yes"/><duration>2</duration></note></measure>
  </part>
</score-partwise>
''';

void main() {
  group('MusicXmlScoreImport.parse', () {
    late SongScore score;
    setUp(() => score = MusicXmlScoreImport.parse(_xml)!);

    test('rejects non-score-partwise', () {
      expect(MusicXmlScoreImport.parse('<foo/>'), isNull);
      expect(MusicXmlScoreImport.parse('not xml <'), isNull);
    });

    test('reads work metadata', () {
      expect(score.work.title, 'Imported Song');
      expect(score.work.composer, 'J. S. Composer');
      expect(score.work.lyricist, 'L. Writer');
      expect(score.work.copyright, '© 2026 Test');
    });

    test('builds one part per <part>, with names/instrument', () {
      expect(score.parts.map((p) => p.name), ['Voice', 'Guitar']);
      expect(score.parts.first.abbreviation, 'Vo');
      // MusicXML midi-program 53 → GM 0-based 52.
      expect(score.parts.first.instrument!.midiProgram, 52);
    });

    test('global timeline carries key/time/tempo once', () {
      expect(score.global.keySignatures.single.fifths, -1);
      expect(score.global.keySignatures.single.mode, 'major');
      expect(score.global.timeSignatures.single.beats, 3);
      expect(score.global.timeSignatures.single.beatType, 4);
      expect(score.global.tempoMap.single.bpm, 90);
    });

    test('first part captures clef + measures', () {
      final voice = score.parts.first;
      expect(voice.clefs.single.sign, 'G');
      expect(voice.measures.length, 2);
    });

    test('notes keep pitch, dotted rhythm, tie and lyric', () {
      final events = score.parts.first.measures.first.voices.single.events;
      final first = events.first;
      expect(first.pitches.single.step, 'G');
      expect(first.duration.base, 'quarter');
      expect(first.duration.dots, 1);
      expect(first.tieStart, isTrue);
      expect(first.lyrics.single.text, 'Hel-');
      expect(first.lyrics.single.syllabic, 'single');

      final second = events[1];
      expect(second.pitches.single.step, 'A');
      expect(second.pitches.single.alter, 1);
      expect(second.tieStop, isTrue);

      expect(events[2].isRest, isTrue);
    });

    test('chord-member notes merge into one chord event', () {
      final events = score.parts.first.measures[1].voices.single.events;
      expect(events.length, 1);
      expect(events.single.type, EventType.chord);
      expect(events.single.pitches.map((p) => p.step), ['C', 'E']);
      expect(events.single.articulations, ['staccato']);
    });

    test('harmony preserved with beat/root/kind/bass', () {
      final h = score.parts.first.measures.first.harmonies.single;
      expect(h.root, 'Bb');
      expect(h.kind, 'minor-seventh');
      expect(h.bass, 'D');
      expect(h.text, 'm7');
      expect(h.beat, 0);
    });

    test('dynamics captured as a direction', () {
      final dirs = score.parts.first.measures.first.directions;
      expect(dirs.any((d) => d.type == 'dynamics' && d.text == 'mf'), isTrue);
    });

    test('second part reads TAB clef + octave transpose + whole-bar rest', () {
      final gtr = score.parts[1];
      expect(gtr.clefs.single.sign, 'TAB');
      expect(gtr.transposeSemitones, -12);
      final rest = gtr.measures.first.voices.single.events.single;
      expect(rest.isRest, isTrue);
      expect(rest.duration.base, 'whole');
    });

    test('the result round-trips through the JSON codec', () {
      final back = decodeSongScore(encodeSongScore(score));
      expect(back.toJson(), score.toJson());
    });
  });

  group('MusicXmlScoreImport.fromBytes', () {
    test('reads plain UTF-8 MusicXML bytes', () {
      final score =
          MusicXmlScoreImport.fromBytes(Uint8List.fromList(utf8.encode(_xml)));
      expect(score?.work.title, 'Imported Song');
    });

    test('unzips an .mxl container', () {
      final archive = Archive()
        ..addFile(ArchiveFile.string(
            'META-INF/container.xml', '<container/>'))
        ..addFile(ArchiveFile.string('score.xml', _xml));
      final zip = Uint8List.fromList(ZipEncoder().encode(archive));
      final score = MusicXmlScoreImport.fromBytes(zip);
      expect(score?.work.title, 'Imported Song');
      expect(score?.parts.length, 2);
    });
  });
}
