import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:songsetcentral/core/music/musicxml.dart';

const _leadSheet = '''
<?xml version="1.0" encoding="UTF-8"?>
<score-partwise version="3.1">
  <work><work-title>Test Song</work-title></work>
  <identification>
    <creator type="composer">Ada Lovelace</creator>
    <creator type="lyricist">Grace Hopper</creator>
  </identification>
  <part-list><score-part id="P1"><part-name>Voice</part-name></score-part></part-list>
  <part id="P1">
    <measure number="1">
      <harmony><root><root-step>G</root-step></root><kind text="">major</kind></harmony>
      <note><pitch><step>G</step><octave>4</octave></pitch><duration>4</duration>
        <lyric><syllabic>single</syllabic><text>A</text></lyric></note>
      <harmony><root><root-step>C</root-step></root><kind>major</kind></harmony>
      <note><pitch><step>C</step><octave>5</octave></pitch><duration>4</duration>
        <lyric><syllabic>single</syllabic><text>maze</text></lyric></note>
    </measure>
    <measure number="2">
      <harmony>
        <root><root-step>D</root-step></root>
        <kind text="7">dominant</kind>
        <bass><bass-step>F</bass-step><bass-alter>1</bass-alter></bass>
      </harmony>
      <note><rest/><duration>4</duration></note>
    </measure>
  </part>
</score-partwise>
''';

const _syllabic = '''
<score-partwise>
  <part id="P1">
    <measure number="1">
      <harmony><root><root-step>C</root-step></root><kind>minor</kind></harmony>
      <note><lyric><syllabic>begin</syllabic><text>A</text></lyric></note>
      <note><lyric><syllabic>middle</syllabic><text>ma</text></lyric></note>
      <note><lyric><syllabic>end</syllabic><text>zing</text></lyric></note>
    </measure>
  </part>
</score-partwise>
''';

void main() {
  group('MusicXmlImport.toChordPro', () {
    test('lifts work metadata into directives', () {
      final cho = MusicXmlImport.toChordPro(_leadSheet)!;
      expect(cho, contains('{title: Test Song}'));
      expect(cho, contains('{artist: Ada Lovelace}'));
      expect(cho, contains('{composer: Ada Lovelace}'));
      expect(cho, contains('{lyricist: Grace Hopper}'));
    });

    test('places harmony chords inline before their lyric', () {
      final cho = MusicXmlImport.toChordPro(_leadSheet)!;
      expect(cho, contains('[G]A [C]maze'));
    });

    test('renders a slash chord and a chord over a rest on its own', () {
      final cho = MusicXmlImport.toChordPro(_leadSheet)!;
      expect(cho, contains('[D7/F#]'));
    });

    test('joins begin/middle/end syllables into a single word', () {
      final cho = MusicXmlImport.toChordPro(_syllabic)!;
      expect(cho, contains('[Cm]Amazing'));
    });

    test('returns null for non-score-partwise XML', () {
      expect(MusicXmlImport.toChordPro('<foo><bar/></foo>'), isNull);
      expect(MusicXmlImport.toChordPro('not xml at all <<<'), isNull);
    });
  });

  group('MusicXmlImport.fromBytes', () {
    test('decodes plain MusicXML text bytes like toChordPro', () {
      final fromBytes =
          MusicXmlImport.fromBytes(utf8.encode(_leadSheet));
      expect(fromBytes, MusicXmlImport.toChordPro(_leadSheet));
    });

    test('returns null for unrelated bytes', () {
      expect(MusicXmlImport.fromBytes(utf8.encode('hello world')), isNull);
    });
  });
}
