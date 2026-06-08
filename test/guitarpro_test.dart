import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/guitarpro.dart';
import 'package:songsetcentral/core/music/song_score.dart';

const _gpif = '''
<?xml version="1.0" encoding="UTF-8"?>
<GPIF>
  <Score>
    <Title>GP Song</Title>
    <Music>M. Composer</Music>
    <Words>W. Writer</Words>
    <Copyright>© 2026</Copyright>
  </Score>
  <MasterTrack>
    <Automations>
      <Automation><Type>Tempo</Type><Bar>0</Bar><Value>100 2</Value></Automation>
    </Automations>
  </MasterTrack>
  <Tracks>
    <Track id="0">
      <Name>Guitar</Name>
      <ShortName>gtr</ShortName>
      <Program>27</Program>
      <Staves><Staff><Properties>
        <Property name="Tuning"><Pitches>40 45 50 55 59 64</Pitches></Property>
        <Property name="CapoFret"><Fret>2</Fret></Property>
      </Properties></Staff></Staves>
    </Track>
  </Tracks>
  <MasterBars>
    <MasterBar>
      <Time>4/4</Time>
      <Key><AccidentalCount>1</AccidentalCount><Mode>Major</Mode></Key>
      <Bars>0</Bars>
    </MasterBar>
    <MasterBar><Time>4/4</Time><Bars>1</Bars></MasterBar>
  </MasterBars>
  <Bars>
    <Bar id="0"><Clef>G2</Clef><Voices>0 -1 -1 -1</Voices></Bar>
    <Bar id="1"><Clef>G2</Clef><Voices>1 -1 -1 -1</Voices></Bar>
  </Bars>
  <Voices>
    <Voice id="0"><Beats>0 1</Beats></Voice>
    <Voice id="1"><Beats>2</Beats></Voice>
  </Voices>
  <Beats>
    <Beat id="0"><Rhythm ref="0"/><Notes>0</Notes></Beat>
    <Beat id="1"><Rhythm ref="1"/></Beat>
    <Beat id="2"><Rhythm ref="0"/><Notes>1 2</Notes></Beat>
  </Beats>
  <Notes>
    <Note id="0"><Properties>
      <Property name="String"><String>5</String></Property>
      <Property name="Fret"><Fret>3</Fret></Property>
    </Properties></Note>
    <Note id="1">
      <Tie destination="true"/>
      <Properties>
        <Property name="String"><String>0</String></Property>
        <Property name="Fret"><Fret>0</Fret></Property>
      </Properties>
    </Note>
    <Note id="2"><Properties>
      <Property name="String"><String>1</String></Property>
      <Property name="Fret"><Fret>1</Fret></Property>
    </Properties></Note>
  </Notes>
  <Rhythms>
    <Rhythm id="0"><NoteValue>Quarter</NoteValue></Rhythm>
    <Rhythm id="1"><NoteValue>Eighth</NoteValue><AugmentationDot count="1"/></Rhythm>
  </Rhythms>
</GPIF>
''';

Uint8List _gpZip() {
  final archive = Archive()
    ..addFile(ArchiveFile.string('Content/score.gpif', _gpif));
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

void main() {
  group('GuitarProImport.parseGpif', () {
    late SongScore score;
    setUp(() => score = GuitarProImport.parseGpif(_gpif)!);

    test('rejects non-GPIF xml', () {
      expect(GuitarProImport.parseGpif('<foo/>'), isNull);
      expect(GuitarProImport.parseGpif('nope'), isNull);
    });

    test('reads score metadata', () {
      expect(score.work.title, 'GP Song');
      expect(score.work.composer, 'M. Composer');
      expect(score.work.lyricist, 'W. Writer');
      expect(score.work.copyright, '© 2026');
    });

    test('track has name, midi, clef and a fretted tuning (high→low)', () {
      final gtr = score.parts.single;
      expect(gtr.name, 'Guitar');
      expect(gtr.abbreviation, 'gtr');
      expect(gtr.instrument!.midiProgram, 27);
      expect(gtr.clefs.single.sign, 'G');
      expect(gtr.isFretted, isTrue);
      expect(gtr.fretted!.tuning, [64, 59, 55, 50, 45, 40]);
      expect(gtr.fretted!.stringCount, 6);
      expect(gtr.fretted!.capo, 2);
    });

    test('global timeline: tempo, time and key', () {
      expect(score.global.tempoMap.single.bpm, 100);
      expect(score.global.timeSignatures.single.beats, 4);
      expect(score.global.keySignatures.single.fifths, 1);
      expect(score.global.keySignatures.single.mode, 'major');
    });

    test('one measure per master bar', () {
      expect(score.parts.single.measures.length, 2);
    });

    test('a note carries fret position AND a pitch derived from the tuning', () {
      final note = score.parts.single.measures.first.voices.single.events.first;
      expect(note.type, EventType.note);
      // GPIF String 5 (lowest), fret 3 on low-E (40) ⇒ MIDI 43 = G2.
      expect(note.fretting.single.string, 6);
      expect(note.fretting.single.fret, 3);
      expect(note.pitches.single.step, 'G');
      expect(note.pitches.single.octave, 2);
      expect(note.duration.base, 'quarter');
    });

    test('an empty beat becomes a dotted-eighth rest', () {
      final rest = score.parts.single.measures.first.voices.single.events[1];
      expect(rest.isRest, isTrue);
      expect(rest.duration.base, 'eighth');
      expect(rest.duration.dots, 1);
    });

    test('a multi-note beat becomes a chord, tie carried', () {
      final chord = score.parts.single.measures[1].voices.single.events.single;
      expect(chord.type, EventType.chord);
      expect(chord.fretting.map((f) => f.string), [1, 2]);
      // String 0 fret 0 (E4=64) and String 1 fret 1 (B3=59 +1 = C4=60).
      expect(chord.pitches.map((p) => '${p.step}${p.octave}'), ['E4', 'C4']);
      expect(chord.tieStop, isTrue);
    });

    test('result round-trips through the JSON codec', () {
      final back = decodeSongScore(encodeSongScore(score));
      expect(back.toJson(), score.toJson());
    });
  });

  group('container handling', () {
    test('fromBytes parses a .gp (zip + GPIF)', () {
      final score = GuitarProImport.fromBytes(_gpZip());
      expect(score?.work.title, 'GP Song');
      expect(score?.parts.single.fretted!.tuning.first, 64);
    });

    test('detectFormat recognises gp7 / legacy / unknown', () {
      expect(GuitarProImport.detectFormat(_gpZip()), GuitarProFormat.gp7);

      // Legacy Pascal-string banner.
      const banner = 'FICHIER GUITAR PRO v5.10';
      final legacy = Uint8List.fromList([banner.length, ...ascii.encode(banner)]);
      expect(GuitarProImport.detectFormat(legacy), GuitarProFormat.legacy);

      // BCFZ (GP6 .gpx).
      final bcfz = Uint8List.fromList(ascii.encode('BCFZsomestuff'));
      expect(GuitarProImport.detectFormat(bcfz), GuitarProFormat.gpx);

      expect(GuitarProImport.detectFormat(Uint8List.fromList([1, 2, 3])),
          GuitarProFormat.unknown);
    });

    test('legacy/gpx bytes parse to null (deferred)', () {
      const banner = 'FICHIER GUITAR PRO v5.10';
      final legacy = Uint8List.fromList([banner.length, ...ascii.encode(banner)]);
      expect(GuitarProImport.fromBytes(legacy), isNull);
    });
  });
}
