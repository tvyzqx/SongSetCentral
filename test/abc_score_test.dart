import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/abc_score.dart';
import 'package:songsetcentral/core/music/harmony_text.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/score_time.dart';
import 'package:songsetcentral/core/music/song_score.dart';

import 'support/abc.dart' as plain;

List<String> _notes(Part p, {int? bar}) => [
      for (final m in p.measures)
        if (bar == null || m.index == bar)
          for (final v in m.voices)
            for (final e in v.events)
              '${e.type == EventType.rest ? 'z' : e.pitches.map((p) => '${p.step}${p.alter == 0 ? '' : p.alter > 0 ? '#' * p.alter : 'b' * -p.alter}${p.octave}').join('+')}'
                  ':${e.duration.quarterLength.toStringAsFixed(2)}',
    ];

List<String> _words(Part p, [int verse = 1]) => [
      for (final m in p.measures)
        for (final v in m.voices)
          for (final e in v.events)
            for (final l in e.lyrics)
              if (l.verse == verse)
                '${l.text}${l.syllabic == 'begin' || l.syllabic == 'middle' ? '-' : ''}',
    ];

AbcSong _read(String body, {String head = 'M:4/4\nL:1/4\nK:C'}) =>
    readAbc('X:1\nT:Test\n$head\n$body')!;

void main() {
  test('reads the public domain songs as the small reader of the tests does', () {
    final path = 'test/support/lieder.abc';
    final right = plain.loadSongs(path);
    final read = [for (final t in abcTunes(File(path).readAsStringSync())) readAbc(t)!];
    expect(read, hasLength(right.length));
    for (final (i, song) in read.indexed) {
      final want = right[i].score.parts.single, got = song.score.parts.single;
      expect(song.score.work.title, right[i].title);
      expect(_notes(got), _notes(want), reason: right[i].title);
      expect(_words(got), _words(want), reason: right[i].title);
      expect([
        for (var b = 0; b < got.measures.length; b++)
          for (final h in barHarmonies(song.score, b)) harmonyLabel(h),
      ], [
        for (var b = 0; b < want.measures.length; b++)
          for (final h in barHarmonies(right[i].score, b)) harmonyLabel(h),
      ]);
      expect(song.problems, isEmpty, reason: right[i].title);
    }
  });

  test('voices with names, clefs and words of their own', () {
    final song = readAbc('''
X:1
T:Scale
C:Somebody
M:3/4
L:1/4
Q:1/4=96
K:G
V:S name="Soprano" snm="S" clef=treble
V:B name="Bass" snm="B" clef=bass
V:S
"G"G A B | "D7"c d e | f2 g |]
w: la le li lo lu la lo la
w: 2.~ba be bi bo bu ba bo ba
V:B
G,, A,, B,, | C, D, E, | F,2 G, |]
w: do do do do do do do do
''')!;
    expect(song.problems, isEmpty);
    final [s, b] = song.score.parts;
    expect((s.name, s.abbreviation, b.name), ('Soprano', 'S', 'Bass'));
    expect((s.clefs.single.sign, b.clefs.single.sign), ('G', 'F'));
    expect(s.kind, PartKind.voice);
    expect(_notes(s, bar: 2), ['F#5:2.00', 'G5:1.00']);
    expect(_notes(b, bar: 0), ['G2:1.00', 'A2:1.00', 'B2:1.00']);
    expect(_words(s, 2).first, 'ba');
    expect(_words(b), everyElement('do'));
    expect(song.score.work.composer, 'Somebody');
    expect(song.score.global.tempoMap.single.bpm, 96);
    expect(song.score.global.keySignatures.single.fifths, 1);
    expect([for (final h in barHarmonies(song.score, 1)) harmonyLabel(h)], ['D7']);
  });

  test('lengths, ties, triplets and dotted rhythm', () {
    final song = _read('C3/2 D/ E2 | (3CDE F2- F | F>G A<B | c//d//e/ z3 |]',
        head: 'M:4/4\nL:1/4\nK:C');
    final p = song.score.parts.single;
    expect(_notes(p, bar: 0), ['C4:1.50', 'D4:0.50', 'E4:2.00']);
    expect(_notes(p, bar: 1).first, 'C4:0.67');
    expect(_notes(p, bar: 2), ['F4:1.50', 'G4:0.50', 'A4:0.50', 'B4:1.50']);
    expect(_notes(p, bar: 3).take(3), ['C5:0.25', 'D5:0.25', 'E5:0.50']);
    final e = p.measures[1].voices.single.events;
    expect((e[3].tieStart, e[4].tieStop), (true, true));
    // 2 + 2 + 1 is one too many.
    expect([for (final x in song.problems) (x.fault, x.bar, x.detail)],
        [(AbcFault.barLength, 2, '5/4')]);
  });

  test('accidentals last until the bar line, and through a tie', () {
    final p = _read('^F F F, =F | F2 ^c2- | c2 c2 |]', head: 'M:4/4\nL:1/4\nK:C')
        .score.parts.single;
    expect(_notes(p, bar: 0), ['F#4:1.00', 'F#4:1.00', 'F3:1.00', 'F4:1.00']);
    expect(_notes(p, bar: 2), ['C#5:2.00', 'C5:2.00']);
    final flat = _read('B E A D |]', head: 'M:4/4\nL:1/4\nK:Ebmaj').score.parts.single;
    expect(_notes(flat), ['Bb4:1.00', 'Eb4:1.00', 'Ab4:1.00', 'D4:1.00']);
    expect(_read('F2 C2 |]', head: 'L:1/4\nK:F#m').score.parts.single.measures.single
        .voices.single.events.map((e) => e.pitches.single.alter), [1, 1]);
  });

  test('repeats, endings, sections and an upbeat', () {
    final song = _read('C | "C"C4 |: D4 |1 E4 :|2 F4 ||\nP:Chorus\nG4 |]');
    expect(song.problems.where((p) => p.fault == AbcFault.barLength), isEmpty);
    final marks = [
      for (final r in song.score.global.repeats) (r.measureIndex, r.kind),
    ];
    expect(marks, containsAll([
      (2, 'forward'), (3, 'endingStart'), (3, 'endingStop'), (3, 'backward'), //
      (4, 'endingStart'), (4, 'endingStop'),
    ]));
    expect(song.score.global.sections.single.measureIndex, 5);
    expect(song.score.parts.single.measures, hasLength(6));
  });

  test('held notes take no syllable, or an underscore', () {
    final a = _read('(C D) E F |]\nw: la lo li');
    expect(a.problems, isEmpty);
    expect(_words(a.score.parts.single), ['la', 'lo', 'li']);
    final b = _read('(C D) E F |]\nw: la_ lo li');
    expect(b.problems, isEmpty);
    expect(b.score.parts.single.measures.single.voices.single.events
        .map((e) => e.lyrics.firstOrNull?.text), ['la', null, 'lo', 'li']);
    final c = _read('C D E F |]\nw: la-la lo');
    expect(c.problems.single.fault, AbcFault.syllables);
    expect(c.problems.single.detail, '3/4');
  });

  test('says what does not add up, with its voice and bar', () {
    final song = readAbc('''
X:1
M:4/4
L:1/4
K:C
V:1 name="High"
C D E F | C D E | C4 | C4 |]
V:2 name="Low"
"Xyz"C4 | C4 | C4 |]
''')!;
    expect([for (final p in song.problems) (p.fault, p.voice, p.bar)], unorderedEquals([
      (AbcFault.barLength, 'High', 2),
      (AbcFault.chord, 'Low', 1),
      (AbcFault.barCount, 'Low', 0),
    ]));
    // Filled up, so that the voices stay together.
    expect(song.score.parts.last.measures, hasLength(4));
  });

  test('the notes survive being written as MusicXML', () {
    final song = _read('"C"C2 (3DEF | [CEG]2 z2 |: "G7"G>A B2 :|]\nw: la la li lo la lu le ly');
    final back = MusicXmlScoreImport.parse(songScoreToMusicXml(song.score, visibleParts: {'P1'}))!;
    expect(_notes(back.parts.single), _notes(song.score.parts.single));
    expect(_words(back.parts.single), _words(song.score.parts.single));
  });

  test('what is no ABC is none', () {
    expect(isAbc('{title: Song}\n[C]la la'), isFalse);
    expect(isAbc('Key: C\nla la'), isFalse);
    expect(abcTunes('hello'), isEmpty);
    expect(readAbc('X:1\nK:C\n'), isNull);
  });

  test('odd input never throws', () {
    const pieces = ['"', '[', ']', '|', ':', '(3', '{', '}', '>', '-', 'V:', 'K:', 'w:', //
      'M:', 'L:1/0', '\n', 'C', 'z9999', '^', '/', '!', '[K:', 'Q:0', 'P:', '(', ')', ' '];
    var seed = 7;
    for (var n = 0; n < 2000; n++) {
      final b = StringBuffer('X:1\nK:C\nC');
      for (var i = 0; i < 12; i++) {
        seed = (seed * 1103515245 + 12345) & 0x7fffffff;
        b.write(pieces[(seed >> 8) % pieces.length]);
      }
      readAbc(b.toString());
    }
  });

  test('every bar is as long as its time', () {
    final song = _read('C D E F | G2 G2 |]');
    for (var b = 0; b < 2; b++) {
      expect(barLength(song.score, b), 4);
    }
  });
}
