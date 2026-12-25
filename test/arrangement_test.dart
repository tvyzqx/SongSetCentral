import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/music/song_score.dart';

const _text = '''
{title: Lied}
{key: G}

{start_of_verse: Strophe 1}
[G]Eins [D/F#]zwei
{end_of_verse}

{start_of_chorus}
[C]Refrain
{comment: laut}
{end_of_chorus}

Ohne [Em]Name

{start_of_tab}
e|--0--|
{end_of_tab}

Solo
[G] [C]
''';

List<List<String>> _lines(ChordProDocument d) => [
      for (final s in d.sections)
        ['${s.kind}/${s.label ?? ''}', for (final l in s.lines) l.rawText],
    ];

void main() {
  group('order of parts', () {
    final doc = ChordProDocument.parse(_text);

    test('lists every part with a name', () {
      final steps = sequenceOfText(doc);
      expect([for (final s in steps) s.label],
          ['Strophe 1', 'Chorus 1', 'Verse 2', 'Tab 1', 'Solo']);
      expect([for (final s in steps) s.section], [0, 1, 2, 3, 4]);
    });

    test('repeats, moves and leaves out parts', () {
      final r = applySequence(doc, const [
        SequenceStep(label: 'C', section: 1),
        SequenceStep(label: 'V', section: 0, repeat: 2),
        SequenceStep(label: 'C', section: 1),
      ]);
      expect([for (final s in r.document.sections) s.kind],
          ['chorus', 'verse', 'verse', 'chorus']);
      expect(r.missing, 0);
    });

    test('counts steps whose part is gone, keeps the text without any', () {
      final r = applySequence(doc, const [SequenceStep(label: 'X', section: 9)]);
      expect(r.missing, 1);
      expect(r.document, same(doc));
    });

    test('survives storing, with fields of newer apps', () {
      final json = encodeSequence(decodeSequence(
          '[{"label":"A","from":3,"to":8,"repeat":2,"neu":{"x":1}}]'));
      expect(json, contains('"neu":{"x":1}'));
      final s = decodeSequence(json)!.single;
      expect((s.from, s.to, s.repeat), (3, 8, 2));
      expect(decodeSequence('kaputt'), isNull);
      expect(decodeSequence('[]'), isNull);
    });

    test('text written back parses to the same document', () {
      final again = ChordProDocument.parse(chordProSource(doc));
      expect(_lines(again), _lines(doc));
      expect(again.directives, doc.directives);
    });
  });

  group('keys', () {
    test('are spelled as musicians write them', () {
      expect(transposeKey('G', 3), 'Bb');
      expect(transposeKey('C', -1), 'B');
      expect(transposeKey('Am', 1), 'Bbm');
      expect(transposeKey('Em', 2), 'F#m');
      expect(transposeKey('D', 4), 'F#');
      expect(shortestTransposition('G', 'F'), -2);
      expect(shortestTransposition('C', 'F#'), 6);
    });

    test('chords follow the target key', () {
      final d = transposeText(ChordProDocument.parse('[C]a [F/A]b'), -2,
          targetKey: 'Bb');
      expect(d.sections.single.lines.single.rawText, '[Bb]a [Eb/G]b');
    });
  });

  group('transposing a score', () {
    final score = MusicXmlScoreImport.fromBytes(
        File('test/data/choral.musicxml').readAsBytesSync())!;
    List<int?> midi(SongScore s) => [
          for (final p in s.parts)
            for (final m in p.measures)
              for (final v in m.voices)
                for (final e in v.events)
                  for (final x in e.pitches) x.midiNote,
        ];

    test('moves every note by the interval, there and back', () {
      final notes = midi(score);
      expect(notes, isNotEmpty);
      for (var n = -6; n <= 6; n++) {
        final up = transposeScore(score, n);
        expect(midi(up), [for (final x in notes) x! + n], reason: '$n');
        expect(midi(transposeScore(up, -n)), notes, reason: '$n');
        for (final k in up.global.keySignatures) {
          expect(k.fifths.abs(), lessThanOrEqualTo(7));
        }
      }
    });

    test('spells notes for the new key', () {
      const c = SongScore(
        global: GlobalTimeline(
            keySignatures: [KeySignatureChange(measureIndex: 0, fifths: 0)]),
        parts: [
          Part(id: 'P1', name: 'x', measures: [
            Measure(index: 0, harmonies: [
              Harmony(root: 'E', bass: 'B')
            ], voices: [
              Voice(events: [
                MusicEvent(pitches: [Pitch(step: 'E', octave: 4)]),
                MusicEvent(pitches: [Pitch(step: 'B', octave: 4)]),
              ]),
            ]),
          ]),
        ],
      );
      final d = transposeScore(c, 2);
      expect(d.global.keySignatures.single.fifths, 2);
      final e = d.parts.single.measures.single;
      expect((e.voices.single.events[0].pitches.single.step,
          e.voices.single.events[0].pitches.single.alter), ('F', 1));
      expect((e.voices.single.events[1].pitches.single.step,
          e.voices.single.events[1].pitches.single.octave), ('C', 5));
      expect((e.harmonies.single.root, e.harmonies.single.bass), ('F#', 'C#'));
      final flat = transposeScore(c, -2);
      expect(flat.global.keySignatures.single.fifths, -2);
      expect(flat.parts.single.measures.single.harmonies.single.root, 'D');
    });
  });
}
