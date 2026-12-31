// A capo of the original: grips from elsewhere become what sounds, and are
// shown as grips again.
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/capo.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/text_import.dart';

const page = '''Der kleine Kahn Chords by Die Testband

1,234 views, added to favorites 56 times
Difficulty: novice
Tuning: E A D G B E
Key: Bb
Capo: 3rd fret

[Intro]
G  C  G  D

[Verse 1]
G              C
Ein kleiner Kahn fährt still
G              D
hinaus auf den See

[Solo]
   G        C
e|-----0-----3---|
B|---1---1-------|
G|-0-------0-----|
D|---------------|
A|-3-------------|
E|---------------|

e|-3-------------|
B|---1---1-------|
G|-----0---0-----|
D|---------------|
A|---------------|
E|---------------|
''';

void main() {
  test('what a fret can be called', () {
    for (final (s, f) in [
      ('3', 3), ('3rd fret', 3), ('Bund 5', 5), ('no capo', 0), ('ohne', 0), //
      ('?', null), ('99', null), (null, null),
    ]) {
      expect(capoFret(s), f, reason: '$s');
    }
  });

  test('a page for guitarists: names, key, capo and tablature', () {
    final r = readSongText(page);
    final doc = ChordProDocument.parse(r.body);
    expect(doc.directives, {
      'title': 'Der kleine Kahn',
      'artist': 'Die Testband',
      'key': 'Bb',
      'capo': '3',
    });
    expect(r.doubts, isEmpty);
    expect(r.body, isNot(contains('views')));
    expect(r.body, isNot(contains('Tuning')));
    final tab = doc.sections.singleWhere((s) => s.kind == 'tab');
    expect(tab.lines.length, 14);
    expect(tab.lines.first.rawText, '   G        C');
    expect(tab.lines[1].rawText, 'e|-----0-----3---|');
  });

  test('grips become what sounds; tablature stays', () {
    final body = settleCapo(readSongText(page).body);
    expect(capoOf(body), 3);
    expect(gripsCapoOf(body), 0);
    expect(body, contains('{key: Bb}'));
    expect(body, contains('[Bb] [Eb] [Bb] [F]'));
    expect(body, contains('   G        C\ne|-----0'));
    // Once is enough.
    expect(settleCapo(body), body);
  });

  test('the key may be the one that is gripped', () {
    const s = '{key: G}\n{capo: 3}\n[G]La [C]la [D]la [G]la';
    expect(settleCapo(s), '{key: Bb}\n{x_capo: 3}\n[Bb]La [Eb]la [F]la [Bb]la');
    // Without a key the chords move all the same.
    expect(settleCapo('{capo: 2}\n[Em]La'), '{x_capo: 2}\n[F#m]La');
    expect(settleCapo('{capo: no}\n[Em]La'), '[Em]La');
    // OnSong writes what sounds.
    expect(settleCapo('{key: Bb}\n{capo: 3}\n[Bb]La', sounding: true),
        '{key: Bb}\n{x_capo: 3}\n[Bb]La');
  });

  test('a minor key', () {
    const s = '{key: F#m}\n{capo: 2}\n[Em]La [G]la [D]la [A]la';
    expect(settleCapo(s), '{key: F#m}\n{x_capo: 2}\n[F#m]La [A]la [E]la [B]la');
  });

  test('there and back is the same text', () {
    const s = '{title: T}\n{key: G}\n{capo: 3}\n\n[G]La [D/F#]la\n'
        '{comment: [G] stays}\n{start_of_tab}\n[G]--1--\n{end_of_tab}\n[Em7]la';
    final kept = settleCapo(s);
    expect(kept, contains('{comment: [G] stays}'));
    expect(kept, contains('[G]--1--'));
    final out = soundingToGrips(kept);
    expect(out.key, 'G');
    expect(out.body.split('\n').toSet(), s.split('\n').toSet());
    expect(settleCapo(out.body).split('\n').toSet(), kept.split('\n').toSet());
  });

  test('the capo can be changed and taken out', () {
    const s = '{title: T}\n{key: G}\n[G]La';
    expect(withCapo(s, 2), '{title: T}\n{key: G}\n{x_capo: 2}\n[G]La');
    expect(withCapo(withCapo(s, 2), 4), withCapo(s, 4));
    expect(withCapo(withCapo(s, 2), 0), s);
    expect(withCapo('[G]La', 1), '{x_capo: 1}\n[G]La');
    expect(withCapo('{start_of_chorus}\n[G]La\n{end_of_chorus}', 1),
        startsWith('{x_capo: 1}\n{start'));
  });

  group('names above the song', () {
    Map<String, String> head(String s) =>
        ChordProDocument.parse(readSongText(s).body).directives;
    const song = '\nG              C\nEin kleiner Kahn fährt still\n';

    test('are found', () {
      expect(head('Kahn\nDie Band\nCapo 3\nKey: Bb\n$song'),
          {'title': 'Kahn', 'artist': 'Die Band', 'key': 'Bb', 'capo': '3'});
      expect(head('Kahn\nDie Band\n$song'),
          {'title': 'Kahn', 'artist': 'Die Band'});
      expect(head('Titel: Kahn\nInterpret: Die Band\nKapo: 3. Bund\nTonart: Hm\n$song'),
          {'title': 'Kahn', 'artist': 'Die Band', 'capo': '3', 'key': 'Bm'});
      expect(head('Kahn Akkorde von Die Band\n$song'),
          {'title': 'Kahn', 'artist': 'Die Band'});
      expect(head('Kahn Ukulele Chords (ver 2) by Die Band @ Ultimate-Guitar.Com\n$song'),
          {'title': 'Kahn', 'artist': 'Die Band'});
    });

    test('and words are none', () {
      expect(head('Eine Zeile\nG   C\nund noch eine'), isEmpty);
      expect(head('Eins\nzwei\ndrei\n$song'), isEmpty);
      expect(head('Verse 1:\nG   C\nLa la la'), isEmpty);
      const words = 'Eine Zeile\nund noch eine\n\nohne Akkorde\nam Ende';
      expect(readSongText(words).body, words);
    });
  });

  test('another tuning is worth a line', () {
    expect(readSongText('Kahn Tab by X\nTuning: D A D G A D\n\nG  C\nLa la').body,
        contains('{comment: Tuning: D A D G A D}'));
  });

  test('chords and tabs in brackets of a web page', () {
    expect(readSongText('[ch]G[/ch]    [ch]C[/ch]\nHallo Welt').body,
        '[G]Hallo[C] Welt');
  });

  test('what is a string of a guitar', () {
    for (final s in ['e|--0--3--|', 'E|-----------', '|--3h5p3--|x2', 'A --2--2--0--', '-0--2--3-']) {
      expect(isTabLine(s), isTrue, reason: s);
    }
    for (final s in ['La – la -- la', 'G - C - D - G', '----------- Refrain -----------', 'A B C', '| G | C | D |']) {
      expect(isTabLine(s), isFalse, reason: s);
    }
  });
}
