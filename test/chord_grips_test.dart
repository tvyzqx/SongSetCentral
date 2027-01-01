import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/chord_grips.dart';
import 'package:songsetcentral/core/music/chord_tones.dart';

const _all = [
  'C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B', //
  'Cm', 'Dm', 'Em', 'Fm', 'F#m', 'Gm', 'Am', 'Bbm', 'Bm', //
  'C7', 'D7', 'E7', 'F7', 'G7', 'A7', 'Bb7', 'B7', 'Cmaj7', 'Fmaj7', 'Am7', 'Dm7',
  'Gsus4', 'Asus2', 'Cadd9', 'Bdim', 'Cdim7', 'Caug', 'F#m7b5', 'C6', 'Am6',
  'C9', 'Em9', 'G13', 'A7sus4', 'E5', 'G/B', 'D/F#', 'Am/G', 'C/E',
];

String _text(Grip g) => [for (final f in (g as FretGrip).frets) f ?? 'x'].join();

void main() {
  test('the guitar begins with the grips of every book', () {
    const book = {
      'C': 'x32010', 'D': 'xx0232', 'E': '022100', 'F': '133211', 'G': '320003', //
      'A': 'x02220', 'B': 'x24442', 'Bb': 'x13331', 'Am': 'x02210', 'Dm': 'xx0231',
      'Em': '022000', 'Bm': 'x24432', 'F#m': '244222', 'C7': 'x32310', 'D7': 'xx0212',
      'G7': '320001', 'B7': 'x21202', 'D/F#': '200232', 'G/B': 'x20003',
      'E5': '022xxx', 'G5': '355xxx', 'C5': 'x355xx', 'Dsus4': 'xx0233', 'Asus2': 'x02200',
    };
    for (final MapEntry(:key, :value) in book.entries) {
      expect(_text(gripsOf(key, ChordInstrument.guitar).first), value, reason: key);
    }
  });

  test('so does the ukulele', () {
    const book = {
      'C': '0003', 'D': '2220', 'E': '4442', 'F': '2010', 'G': '0232', 'A': '2100', //
      'Am': '2000', 'Dm': '2210', 'Em': '0432', 'C7': '0001', 'G7': '0212', 'B': '4322',
    };
    for (final MapEntry(:key, :value) in book.entries) {
      expect(_text(gripsOf(key, ChordInstrument.ukulele).first), value, reason: key);
    }
  });

  test('every chord has a grip on every instrument, out of its own tones', () {
    for (final i in ChordInstrument.values) {
      for (final c in _all) {
        final chord = ChordTones.of(c)!;
        final grips = gripsOf(c, i);
        expect(grips, isNotEmpty, reason: '$c ${i.name}');
        for (final g in grips) {
          expect(chord.all, containsAll({for (final n in g.notes) n % 12}),
              reason: '$c ${i.name} ${g.notes}');
          expect({for (final n in g.notes) n % 12}.length, greaterThan(1));
        }
      }
    }
  });

  test('a hand can hold it, and no grip comes twice', () {
    for (final i in ChordInstrument.values.where((i) => i.kind == GripKind.fretted)) {
      for (final c in _all) {
        final seen = <String>{};
        for (final g in gripsOf(c, i).cast<FretGrip>()) {
          final reason = '$c ${i.name} ${g.frets} ${g.fingers}';
          expect(g.highest - g.lowest, lessThan(4), reason: reason);
          expect(g.fingers.every((f) => f >= 0 && f <= 4), isTrue, reason: reason);
          for (final (s, f) in g.frets.indexed) {
            expect(g.fingers[s] > 0, (f ?? 0) > 0, reason: reason);
          }
          // One finger is at one fret.
          for (var finger = 1; finger <= 4; finger++) {
            expect({
              for (final (s, f) in g.fingers.indexed) if (f == finger) g.frets[s],
            }.length, lessThan(2), reason: reason);
          }
          expect(seen.add(g.frets.join(',')), isTrue, reason: reason);
        }
      }
    }
  });

  test('the lowest string of a guitar plays the bass', () {
    for (final c in const ['C', 'G7', 'D/F#', 'C/E', 'Am/G']) {
      final chord = ChordTones.of(c)!;
      for (final g in gripsOf(c, ChordInstrument.guitar)) {
        expect(g.notes.first % 12, chord.bass ?? chord.root, reason: '$c ${g.notes}');
      }
    }
  });

  test('the piano goes through the inversions', () {
    final c = [for (final g in gripsOf('C', ChordInstrument.piano)) g.notes];
    expect(c, containsAllInOrder([[60, 64, 67], [64, 67, 72]]));
    expect(c, hasLength(3));
    final slash = gripsOf('D/F#', ChordInstrument.piano).first as KeyGrip;
    expect(slash.left, 1);
    expect(slash.notes.first % 12, 6);
  });

  test('the accordion has the two buttons everybody takes', () {
    List<(int, ButtonRow)> of(String c) => [
          for (final b in (gripsOf(c, ChordInstrument.accordion).first as ButtonGrip).buttons)
            (b.column, b.row),
        ];
    expect(of('C'), [(0, ButtonRow.bass), (0, ButtonRow.major)]);
    expect(of('Am'), [(3, ButtonRow.bass), (3, ButtonRow.minor)]);
    expect(of('G7'), [(1, ButtonRow.bass), (1, ButtonRow.seventh)]);
    // The third is right beside the root, in the row of the counter basses.
    expect(of('D/F#'), [(2, ButtonRow.counter), (2, ButtonRow.major)]);
  });

  test('from the notes to the chord and back', () {
    const names = {
      'C': [48, 52, 55], 'Am7': [57, 60, 64, 67], 'C6': [48, 52, 55, 57], //
      'G7': [43, 47, 50, 53], 'D/F#': [42, 45, 50], 'A9': [45, 49, 52, 55, 59],
    };
    for (final MapEntry(:key, :value) in names.entries) {
      expect(chordsOf(value).first, key);
    }
    expect(chordsOf(const []), isEmpty);
    // What the app shows it also knows again.
    for (final i in const [ChordInstrument.guitar, ChordInstrument.piano]) {
      for (final c in _all) {
        final pcs = ChordTones.of(c)!.all;
        final full = gripsOf(c, i).where((g) => {for (final n in g.notes) n % 12}.length == pcs.length);
        for (final g in full) {
          expect(
              chordsOf(g.notes, most: 12).any((n) {
                final t = ChordTones.of(n)!;
                return t.all.length == pcs.length && t.all.containsAll(pcs);
              }),
              isTrue,
              reason: '$c ${g.notes} ${chordsOf(g.notes)}');
        }
      }
    }
  });
}
