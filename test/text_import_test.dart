// Texts from other programs become ChordPro; what is not certain is said.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/text_import.dart';

void main() {
  String body(String s, {bool onSong = false}) =>
      readSongText(s, onSong: onSong).body;
  List<TextDoubt> doubts(String s) =>
      [for (final d in readSongText(s).doubts) d.doubt];

  test('ChordPro and plain words stay byte for byte', () {
    for (final s in [
      '{title: X}\r\n[G]Hallo [D]Welt\r\n',
      '[G]Hallo [D]Welt',
      'Am Brunnen vor dem Tore\nda steht ein Lindenbaum\n',
      'Alle meine Entchen\nA B C, die Katze lief im Schnee',
    ]) {
      final r = readSongText(s);
      expect((r.body, r.changed, r.doubts.length), (s, false, 0));
    }
  });

  test('chords above the words go to their letter', () {
    const s = 'Verse 1:\n'
        'G              C        G\n'
        'Amazing grace! How sweet the sound\n'
        '       Em        D7\n'
        'That saved a wretch like me';
    expect(
        body(s),
        'Verse 1:\n'
        '[G]Amazing grace! [C]How sweet[G] the sound\n'
        'That sa[Em]ved a wret[D7]ch like me');
    expect(doubts(s), isEmpty);
  });

  test('all kinds of chords, lines without words, chords behind the words', () {
    expect(body('Intro:\nG  D/F#  Em7  Cmaj7 | Asus4 x2\n\nC   Dm\nLa'),
        'Intro:\n[G] [D/F#] [Em7] [Cmaj7] | [Asus4] x2\n\n[C]La [Dm]');
    expect(body('  Bbm7b5   F#dim\n  Hey       you'), '  [Bbm7b5]Hey      [F#dim] you');
  });

  test('headings in brackets are no chords', () {
    final doc = ChordProDocument.parse(
        body('[Verse 1]\nG    C\nHallo Welt\n\n[Chorus]\nD  G\nLa la\n[Capo 2]\nG D\nla la'));
    expect([for (final s in doc.sections) s.label ?? s.kind].take(2),
        ['Verse 1', 'Chorus']);
    expect(body('[Capo 2]\nG D\nla la'), contains('{comment: Capo 2}'));
  });

  test('what could be both is asked, and the answer counts', () {
    const s = 'A\nHallo du';
    final r = readSongText(s);
    expect(r.doubts.single, (line: 0, doubt: TextDoubt.chordsOrWords));
    expect(r.body, '[A]Hallo du');
    final t = readSongText(s, kinds: {0: LineKind.text});
    expect((t.body, t.doubts.length, t.kinds[0]), (s, 0, LineKind.text));
    expect(doubts('G  C  Refrain  D\nla la la la la la'), [TextDoubt.someAreNone]);
    expect(doubts('a  e  d\nEs war einmal'), [TextDoubt.smallLetters]);
    expect(body('a  e  d\nEs war einmal'), '[Am]Es [Em]war[Dm] einmal');
    expect(doubts('G\tC\nHallo Welt'), [TextDoubt.tabs]);
  });

  test('German names are turned into the ones the app uses, and said', () {
    const s = 'Em   H7   B\nLa   la   la\nHm  C\nla  la';
    final r = readSongText(s);
    expect(r.body, '[Em]La   [B7]la   [Bb]la\n[Bm]la  [C]la');
    expect([for (final d in r.doubts) d.doubt], [TextDoubt.germanNames]);
    // Without an H nobody can know: B stays.
    expect(body('G  B\nla la'), '[G]la [B]la');
    expect(chordName('Fis', german: true), 'F#');
    expect(chordName('Es7'), 'Eb7');
    expect(chordName('D/H'), 'D/B');
  });

  test('OpenSong', () {
    const s = '''<?xml version="1.0" encoding="UTF-8"?>
<song><title>Abendlied</title><author>Claudius</author><key>G</key>
<lyrics>[V1]
.G      C
 Der Mond ist
;leise
[C]
.D
 Ref_rain
[V]
.G   D
1Eins zwei
2Drei vier
</lyrics></song>''';
    final r = readSongText(s);
    expect(r.body, startsWith('{title: Abendlied}\n{artist: Claudius}\n{key: G}\n'));
    expect(r.body, contains('Verse 1:\n[G]Der Mon[C]d ist\n{comment: leise}'));
    expect(r.body, contains('Chorus:\n[D]Refrain'));
    expect(r.body, contains('Verse 1:\n[G]Eins[D] zwei'));
    expect(r.body, contains('Verse 2:\n[G]Drei[D] vier'));
    expect(r.doubts, isEmpty);
    // MusicXML is none.
    expect(readSongText('<score-partwise><song/></score-partwise>').changed, isFalse);
  });

  test('OnSong, with chords in brackets or above', () {
    const head = 'Amazing Grace\nJohn Newton\nKey: G\nTempo: 80\n\n';
    expect(body('${head}Verse 1:\n[G]Amazing [C]grace', onSong: true),
        '{title: Amazing Grace}\n{artist: John Newton}\n{key: G}\n{tempo: 80}\n\nVerse 1:\n[G]Amazing [C]grace\n');
    final r = readSongText('${head}Verse 1:\nG       C\nAmazing grace', onSong: true);
    expect(r.body, endsWith('Verse 1:\n[G]Amazing [C]grace\n'));
    // Decisions are for lines of the file.
    final q = readSongText('T\n\nA\nHallo', onSong: true);
    expect(q.doubts.single.line, 2);
    expect(readSongText('T\n\nA\nHallo', onSong: true, kinds: {2: LineKind.text}).body,
        '{title: T}\n\nA\nHallo\n');
  });

  test('letters of older programs', () {
    expect(decodeSongText(Uint8List.fromList([0x46, 0xfc, 0x72, 0x20, 0x93, 0x94])), 'Für “”');
    expect(decodeSongText(Uint8List.fromList(utf8.encode('﻿Für'))), 'Für');
    expect(decodeSongText(Uint8List.fromList([0xff, 0xfe, 0x46, 0, 0xfc, 0])), 'Fü');
  });
}
