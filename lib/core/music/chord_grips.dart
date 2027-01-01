/// How a chord is played on an instrument: several ways each, found from how
/// the instrument is tuned. Pure, and measured in the tests against the grips
/// that stand in every book.
library;

import 'dart:math' as math;

import 'chord_tones.dart';
import 'guitar_chords.dart' show bookGuitarGrips;

/// How the instrument is played, and so how its chords are drawn.
enum GripKind { fretted, notes, bowed, keys, buttons }

/// An instrument chords can be looked up for. [family] has its name on the
/// page, [variant] how it is tuned, as musicians call it everywhere.
enum ChordInstrument {
  guitar('guitar', [40, 45, 50, 55, 59, 64], program: 25),
  guitarDropD('guitar', [38, 45, 50, 55, 59, 64], variant: 'Drop D', program: 25),
  guitarDadgad('guitar', [38, 45, 50, 55, 57, 62], variant: 'DADGAD', program: 25),
  guitarOpenG('guitar', [38, 43, 50, 55, 59, 62], variant: 'Open G', program: 25),
  guitarOpenD('guitar', [38, 45, 50, 54, 57, 62], variant: 'Open D', program: 25),
  ukulele('ukulele', [67, 60, 64, 69], program: 24),
  ukuleleLowG('ukulele', [55, 60, 64, 69], variant: 'Low G', program: 24),
  ukuleleBaritone('ukulele', [50, 55, 59, 64], variant: 'Baritone', program: 24),
  bass('bass', [28, 33, 38, 43], kind: GripKind.notes, program: 33, capo: false),
  piano('piano', [], kind: GripKind.keys, program: 0, capo: false),
  accordion('accordion', [], kind: GripKind.buttons, program: 21, capo: false),
  mandolin('mandolin', [55, 62, 69, 76], program: 25),
  banjo('banjo', [67, 50, 55, 59, 62], drone: true, program: 105),
  tenorBanjo('tenorBanjo', [48, 55, 62, 69], program: 105),
  bouzouki('bouzouki', [43, 50, 57, 62], variant: 'GDAD', program: 25),
  cavaquinho('cavaquinho', [62, 67, 71, 74], variant: 'DGBD', program: 25),
  charango('charango', [67, 72, 64, 69, 76], program: 25),
  violin('violin', [55, 62, 69, 76], kind: GripKind.bowed, program: 40, capo: false),
  viola('viola', [48, 55, 62, 69], kind: GripKind.bowed, program: 41, capo: false),
  cello('cello', [36, 43, 50, 57], kind: GripKind.bowed, program: 42, capo: false);

  const ChordInstrument(
    this.family,
    this.strings, {
    this.variant = '',
    this.kind = GripKind.fretted,
    required this.program,
    this.drone = false,
    this.capo = true,
  });

  final String family;
  final String variant;

  /// The open strings as they lie, for a guitar from the lowest.
  final List<int> strings;
  final GripKind kind;
  final int program;

  /// The first string is short and only ever open.
  final bool drone;

  /// Whether grips can be meant with a capo.
  final bool capo;

  bool get hasStrings => strings.isNotEmpty;

  /// The lowest string is the lowest note, and carries the root.
  bool get _bassFirst => strings.length == 6;
}

/// One way to play a chord.
sealed class Grip {
  const Grip();

  /// What sounds, as MIDI numbers in the order it is struck.
  List<int> get notes;
}

/// A finger across several strings, from string [from] to [to].
typedef Barre = ({int fret, int from, int to});

/// Fingers on strings; also steps on a violin.
class FretGrip extends Grip {
  const FretGrip({
    required this.strings,
    required this.frets,
    required this.fingers,
    this.barre,
  });

  /// The open strings, as in [ChordInstrument.strings].
  final List<int> strings;

  /// For each string: null = not played, 0 = open.
  final List<int?> frets;

  /// For each string 1 to 4, 0 = none.
  final List<int> fingers;
  final Barre? barre;

  Iterable<int> get _pressed => [for (final f in frets) if (f != null && f > 0) f];
  int get highest => _pressed.fold(0, math.max);
  int get lowest => _pressed.isEmpty ? 0 : _pressed.reduce(math.min);

  /// The fret the drawing begins with; 1 = at the nut.
  int get base => highest <= 5 ? 1 : lowest;

  @override
  List<int> get notes => [
        for (final (i, f) in frets.indexed)
          if (f != null) strings[i] + f,
      ];
}

/// The notes of the chord on the neck within one position, for a bass, which
/// plays them one after the other.
class NeckNotes extends Grip {
  const NeckNotes({required this.strings, required this.places, required this.base});

  final List<int> strings;

  /// Where the notes lie.
  final List<({int string, int fret})> places;
  final int base;

  @override
  List<int> get notes =>
      [for (final p in places) strings[p.string] + p.fret]..sort();
}

/// Keys of a piano.
class KeyGrip extends Grip {
  const KeyGrip(this.notes, {this.left = 0});

  @override
  final List<int> notes;

  /// So many of the lowest are for the left hand.
  final int left;
}

/// The rows of the left hand of an accordion, from the bellows.
enum ButtonRow { counter, bass, major, minor, seventh, diminished }

/// A button: [column] counts fifths from C (G = 1, F = -1).
typedef BassButton = ({int column, ButtonRow row});

class ButtonGrip extends Grip {
  const ButtonGrip(this.buttons);

  final List<BassButton> buttons;

  @override
  List<int> get notes => [
        for (final b in buttons)
          for (final pc in buttonTones(b))
            (b.row.index < 2 ? 36 : 48) + pc,
      ]..sort();
}

/// The pitch classes a button sounds.
List<int> buttonTones(BassButton b) {
  final root = b.column * 7 % 12;
  return [
    for (final s in switch (b.row) {
      ButtonRow.counter => const [4],
      ButtonRow.bass => const [0],
      ButtonRow.major => const [0, 4, 7],
      ButtonRow.minor => const [0, 3, 7],
      // The fifth is not in there.
      ButtonRow.seventh => const [0, 4, 10],
      ButtonRow.diminished => const [0, 3, 9],
    })
      (root + s) % 12,
  ];
}

final Map<(String, ChordInstrument), List<Grip>> _known = {};

/// The ways to play [symbol], the easiest first. Empty when the chord is not
/// known or cannot be played.
List<Grip> gripsOf(String symbol, ChordInstrument instrument) =>
    _known.putIfAbsent((symbol, instrument), () {
      final tones = ChordTones.of(symbol);
      if (tones == null) return const [];
      return switch (instrument.kind) {
        GripKind.fretted => _fretted(tones, instrument),
        GripKind.notes => _onNeck(tones, instrument),
        GripKind.bowed => _bowed(tones, instrument),
        GripKind.keys => _keys(tones),
        GripKind.buttons => _buttons(tones),
      };
    });

const int _mostGrips = 10;
const int _highestFret = 14;

// ---- Frets ----

List<Grip> _fretted(ChordTones chord, ChordInstrument instrument) {
  final open = instrument.strings;
  final all = chord.all;
  final low = chord.bass ?? chord.root;
  final room = open.length - (instrument.drone ? 1 : 0);
  // Chords of many tones lose some on four strings, and keep the rest.
  final needed = {...chord.needed(math.min(room, 5)), if (room > 4) ?chord.bass};
  final found = <String, (double, FretGrip)>{};

  void weigh(List<int?> frets) {
    final key = frets.join(',');
    if (found.containsKey(key)) return;
    final there = {
      for (final (i, f) in frets.indexed) if (f != null) (open[i] + f) % 12,
    };
    if (!there.containsAll(needed)) return;
    final held = fingersFor(frets);
    if (held == null) return;
    final grip = FretGrip(
        strings: open, frets: [...frets], fingers: held.fingers, barre: held.barre);
    found[key] = (_effort(grip, chord, instrument, low), grip);
  }

  for (var hand = 1; hand <= _highestFret - 3; hand++) {
    final frets = List<int?>.filled(open.length, null);
    void look(int s) {
      if (s == open.length) {
        weigh(frets);
        return;
      }
      final begun = frets.take(s).any((f) => f != null);
      // Left out: the lowest strings, sometimes the highest, one in between.
      final left = [for (final f in frets.take(s)) if (f == null) f].length;
      if (left < (open.length > 4 ? 3 : 1)) {
        frets[s] = null;
        look(s + 1);
      }
      for (final f in [0, for (var n = hand; n < hand + 4; n++) n]) {
        if (f > 0 && instrument.drone && s == 0) break;
        final tone = (open[s] + f) % 12;
        if (!all.contains(tone)) continue;
        if (!begun && instrument._bassFirst && tone != low) continue;
        frets[s] = f;
        look(s + 1);
      }
      frets[s] = null;
    }

    look(0);
  }
  final ranked = found.values.toList()..sort((a, b) => a.$1.compareTo(b.$1));
  final out = <FretGrip>[];
  if (chord.bass == null) {
    for (final g in _book(chord, instrument)) {
      if (!out.any((o) => _sameHand(o, g))) out.add(g);
    }
  }
  for (final (_, g) in ranked) {
    if (out.length >= _mostGrips) break;
    // The same once more with a string less is no other grip.
    if (out.any((o) => _sameHand(o, g))) continue;
    out.add(g);
  }
  return out;
}

/// What stands in every book comes first, whatever the search thinks of it.
List<FretGrip> _book(ChordTones chord, ChordInstrument instrument) {
  final root = noteOfPitchClass(chord.root);
  final grips = switch (instrument) {
    // Root and fifth alone: three low strings, the others silent.
    ChordInstrument.guitar when chord.tones.length == 2 && chord.tones.last.semitones == 7 => [
        for (final (lowest, before) in const [(4, 0), (9, 1)])
          if ((chord.root - lowest) % 12 case final f)
            (
              frets: <int?>[
                for (var i = 0; i < before; i++) null,
                f, f + 2, f + 2, //
                for (var i = before; i < 3; i++) null,
              ],
              fingers: const <int>[],
            ),
      ]..sort((a, b) => a.frets.nonNulls.first - b.frets.nonNulls.first),
    ChordInstrument.guitar => bookGuitarGrips(chord.root, chord.chord.quality),
    ChordInstrument.ukulele || ChordInstrument.ukuleleLowG => [
        if (_ukuleleBook['$root${chord.chord.quality}'] case final text?)
          (
            frets: <int?>[for (final c in text.split('')) int.parse(c)],
            fingers: const <int>[],
          ),
      ],
    _ => const <({List<int?> frets, List<int> fingers})>[],
  };
  return [
    for (final g in grips)
      if (fingersFor(g.frets) case final held?)
        FretGrip(
          strings: instrument.strings,
          frets: g.frets,
          fingers: g.fingers.isEmpty ? held.fingers : g.fingers,
          barre: g.fingers.isEmpty ? held.barre : _barreIn(g.frets, g.fingers),
        ),
  ];
}

/// The first finger on several strings.
Barre? _barreIn(List<int?> frets, List<int> fingers) {
  final first = fingers.indexOf(1), last = fingers.lastIndexOf(1);
  return first >= 0 && last > first
      ? (fret: frets[first]!, from: first, to: last)
      : null;
}

const _ukuleleBook = {
  'C': '0003', 'C#': '1114', 'D': '2220', 'Eb': '0331', 'E': '4442', //
  'F': '2010', 'F#': '3121', 'G': '0232', 'Ab': '5343', 'A': '2100',
  'Bb': '3211', 'B': '4322', //
  'Cm': '0333', 'C#m': '1104', 'Dm': '2210', 'Ebm': '3321', 'Em': '0432',
  'Fm': '1013', 'F#m': '2120', 'Gm': '0231', 'Abm': '4342', 'Am': '2000',
  'Bbm': '3111', 'Bm': '4222', //
  'C7': '0001', 'C#7': '1112', 'D7': '2223', 'Eb7': '3334', 'E7': '1202',
  'F7': '2313', 'F#7': '3424', 'G7': '0212', 'Ab7': '1323', 'A7': '0100',
  'Bb7': '1211', 'B7': '2322', //
  'Cmaj7': '0002', 'Dmaj7': '2224', 'Fmaj7': '2413', 'Gmaj7': '0222',
  'Amaj7': '1100', 'Am7': '0000', 'Dm7': '2213', 'Em7': '0202', 'Gm7': '0211',
};

bool _sameHand(FretGrip a, FretGrip b) {
  for (final (i, f) in a.frets.indexed) {
    final g = b.frets[i];
    if (f != null && g != null && f != g) return false;
  }
  return true;
}

double _effort(
    FretGrip g, ChordTones chord, ChordInstrument instrument, int low) {
  final frets = g.frets;
  final played = [for (final f in frets) ?f];
  final fingers = g.fingers.toSet()..remove(0);
  final muted = frets.length - played.length;
  final first = frets.indexWhere((f) => f != null);
  final last = frets.lastIndexWhere((f) => f != null);
  final between = [
    for (var i = first; i <= last; i++) if (frets[i] == null) i,
  ].length;
  final above = frets.length - 1 - last;
  var cost = fingers.length * 0.9 +
      (g.highest - g.lowest) * 0.7 +
      // Near the nut, where beginners play.
      g.lowest * 0.45 +
      (g.barre == null ? 0 : 0.8) +
      (instrument._bassFirst
          ? muted * 0.6 + math.max(0, muted - 2) * 3
          : muted * 2.2) +
      between * 2.5 +
      above * 2.4;
  // An open string between two that are pressed: the fingers must stand up.
  var arched = 0;
  for (final (i, f) in frets.indexed) {
    if (f == 0 &&
        frets.take(i).any((x) => (x ?? 0) > 0) &&
        frets.skip(i + 1).any((x) => (x ?? 0) > 0)) {
      arched++;
    }
  }
  cost += math.min(arched, 2) * 0.6;
  // Open strings below a hand far up the neck: possible, but seldom meant.
  if (g.lowest > 4 && played.contains(0)) cost += 2.5;
  final notes = g.notes;
  // Every tone of the chord, and what is missing.
  final there = {for (final n in notes) n % 12};
  cost += chord.all.difference(there).length * 1.5;
  final deepest = notes.reduce(math.min) % 12;
  if (deepest != low && !instrument._bassFirst) cost += 0.6;
  // The third twice sounds thick.
  final thirds = chord.tones.where((t) => t.degree == 3);
  if (thirds.isNotEmpty) {
    final pc = chord.pitchClass(thirds.first);
    if (notes.where((n) => n % 12 == pc).length > 1) cost += 0.3;
  }
  return cost;
}

/// Which finger goes where, and whether one lies across; null when a hand
/// cannot do it.
({List<int> fingers, Barre? barre})? fingersFor(List<int?> frets) {
  final pressed = [
    for (final (i, f) in frets.indexed)
      if (f != null && f > 0) (string: i, fret: f),
  ]..sort((a, b) => a.fret != b.fret ? a.fret - b.fret : a.string - b.string);
  final fingers = List.filled(frets.length, 0);
  if (pressed.isEmpty) return (fingers: fingers, barre: null);
  final low = pressed.first.fret;
  if (pressed.last.fret - low > 3) return null;
  final flat = [for (final p in pressed) if (p.fret == low) p.string];
  Barre? barre;
  if (flat.length > 1) {
    final free = [
      for (var i = flat.first; i <= flat.last; i++) frets[i],
    ].every((f) => f != null && f >= low);
    final top = frets.lastIndexWhere((f) => f != null) == flat.last;
    if (free &&
        (pressed.length > 4 ||
            pressed.length == 4 && top && !frets.contains(0) ||
            flat.length > 3)) {
      barre = (fret: low, from: flat.first, to: flat.last);
    }
  }
  final single = barre == null ? pressed : [for (final p in pressed) if (p.fret > low) p];
  if (single.length + (barre == null ? 0 : 1) > 4) return null;
  var next = 1;
  if (barre != null) {
    for (final s in flat) {
      fingers[s] = 1;
    }
    next = 2;
  }
  for (final (i, p) in single.indexed) {
    // As far along as the fret, but enough fingers for the rest.
    final far = math.min(p.fret - low + 1, 4 - (single.length - 1 - i));
    final finger = math.max(next, far);
    fingers[p.string] = finger;
    next = finger + 1;
  }
  return (fingers: fingers, barre: barre);
}

// ---- Bass ----

List<Grip> _onNeck(ChordTones chord, ChordInstrument instrument) {
  final low = chord.bass ?? chord.root;
  final out = <NeckNotes>[];
  // The first note is the root on one of the two lowest strings.
  final starts = <int>{
    for (final s in const [0, 1])
      for (var f = (low - instrument.strings[s]) % 12; f <= _highestFret; f += 12) f,
  }.toList()
    ..sort();
  for (final start in starts) {
    // The hand with its first or second finger on the root.
    for (final from in {math.max(0, start - 1), start}) {
      final places = [
        for (final (s, midi) in instrument.strings.indexed)
          for (var f = from; f < from + (from == 0 ? 5 : 4); f++)
            if (chord.all.contains((midi + f) % 12)) (string: s, fret: f),
      ];
      final there = {
        for (final p in places) (instrument.strings[p.string] + p.fret) % 12,
      };
      if (!there.containsAll(chord.needed(4))) continue;
      final grip = NeckNotes(
          strings: instrument.strings, places: places, base: math.max(1, from));
      if (out.any((o) => (o.base - grip.base).abs() < 2)) continue;
      out.add(grip);
      break;
    }
  }
  return out;
}

// ---- Strings with a bow ----

/// The finger of the first position for so many semitones above the string.
int bowFinger(int semitones, {required bool cello}) => cello
    ? const [0, 1, 1, 2, 3, 4][semitones]
    : const [0, 1, 1, 2, 2, 3, 3, 4][semitones];

List<Grip> _bowed(ChordTones chord, ChordInstrument instrument) {
  final cello = instrument == ChordInstrument.cello;
  final open = instrument.strings;
  final low = chord.bass ?? chord.root;
  final reach = cello ? 5 : 7;
  final found = <(double, FretGrip)>[];
  for (var from = 0; from < open.length - 1; from++) {
    for (var to = from + 1; to < open.length; to++) {
      final frets = List<int?>.filled(open.length, null);
      void look(int s) {
        if (s > to) {
          final there = {
            for (final (i, f) in frets.indexed) if (f != null) (open[i] + f) % 12,
          };
          final wide = to - from + 1;
          if (wide > 2 && !there.containsAll(chord.needed(wide))) return;
          if (wide == 2 && there.length < 2) return;
          final fingers = [
            for (final f in frets) f == null ? 0 : bowFinger(f, cello: cello),
          ];
          var cost = (4 - wide) * 3.0;
          for (final (i, f) in frets.indexed) {
            if (f == null) continue;
            cost += f * 0.15;
            // One finger cannot be at two places at once.
            final next = i + 1 < frets.length ? frets[i + 1] : null;
            if (next != null && f > 0 && next > 0 && f != next && fingers[i] == fingers[i + 1]) {
              if (wide == 2) return;
              cost += 2;
            }
            if (next != null && f > 0 && f == next) cost += 0.5;
          }
          if ((open[from] + frets[from]!) % 12 != low) cost += 2;
          final third = chord.tones.where((t) => t.degree == 3).firstOrNull;
          if (third != null && !there.contains(chord.pitchClass(third))) cost += 1.5;
          found.add((
            cost,
            FretGrip(strings: open, frets: [...frets], fingers: fingers),
          ));
          return;
        }
        for (var f = 0; f <= reach; f++) {
          if (!chord.all.contains((open[s] + f) % 12)) continue;
          frets[s] = f;
          look(s + 1);
        }
        frets[s] = null;
      }

      look(from);
    }
  }
  found.sort((a, b) => a.$1.compareTo(b.$1));
  final out = <FretGrip>[];
  // Some of each: over all strings, over three, and two at once.
  for (final (wide, most) in const [(4, 3), (3, 3), (2, 4)]) {
    out.addAll([
      for (final (_, g) in found)
        if (g.notes.length == wide) g,
    ].take(most));
  }
  return out;
}

// ---- Keys ----

List<Grip> _keys(ChordTones chord) {
  final pcs = [for (final t in chord.tones) chord.pitchClass(t)];
  final right = pcs.length > 5
      ? [for (final pc in pcs) if (chord.needed(5).contains(pc)) pc]
      : pcs;
  final left = chord.bass;
  final out = <KeyGrip>[];
  for (var turn = 0; turn < right.length; turn++) {
    // From the tone at the bottom upwards, each the nearest above the last.
    final sorted = turn == 0
        ? right
        : ([...right]..sort((a, b) =>
            (a - right[turn]) % 12 - (b - right[turn]) % 12));
    final notes = <int>[];
    for (final pc in sorted) {
      notes.add(notes.isEmpty
          ? 60 + (pc > 7 ? pc - 12 : pc)
          : notes.last + 1 + (pc - notes.last - 1) % 12);
    }
    out.add(left == null
        ? KeyGrip(notes)
        : KeyGrip([_below(left, notes.first), ...notes], left: 1));
  }
  // The root in the left hand, the rest in the right.
  if (left == null && right.length > 3) {
    final rest = [for (final pc in right.skip(1)) pc]
      ..sort((a, b) => (a - right[1]) % 12 - (b - right[1]) % 12);
    final notes = <int>[];
    for (final pc in rest) {
      notes.add(notes.isEmpty
          ? 60 + (pc > 7 ? pc - 12 : pc)
          : notes.last + 1 + (pc - notes.last - 1) % 12);
    }
    out.add(KeyGrip([_below(right.first, notes.first), ...notes], left: 1));
  }
  return out;
}

int _below(int pc, int note) => note - 5 - (note - 5 - pc) % 12;

// ---- Buttons ----

/// The column of a root, counted in fifths from C and as near to it as it goes.
int columnOf(int pitchClass) {
  final n = pitchClass * 7 % 12;
  return n > 6 ? n - 12 : n;
}

List<Grip> _buttons(ChordTones chord) {
  final low = chord.bass ?? chord.root;
  final home = columnOf(chord.root);
  final tones = chord.all;
  final needed = {...chord.needed(math.max(3, math.min(tones.length - 1, 4)))}..remove(low);
  final around = [for (var c = home - 4; c <= home + 4; c++) c];
  final chords = <BassButton>[
    for (final column in around)
      for (final row in ButtonRow.values.skip(2))
        if (tones.containsAll(buttonTones((column: column, row: row))))
          (column: column, row: row),
  ];
  final singles = <BassButton>[
    for (final column in around)
      for (final row in const [ButtonRow.bass, ButtonRow.counter])
        if (tones.contains(buttonTones((column: column, row: row)).single))
          (column: column, row: row),
  ];
  final found = <(double, ButtonGrip)>[];
  void weigh(List<BassButton> more) {
    final there = {for (final b in more) ...buttonTones(b)};
    if (!there.containsAll(needed)) return;
    for (final bass in singles) {
      if (buttonTones(bass).single != low || more.contains(bass)) continue;
      final all = [bass, ...more];
      final columns = [for (final b in all) b.column];
      final wide = columns.reduce(math.max) - columns.reduce(math.min);
      if (wide > 4) continue;
      final sounding = {low, ...there};
      found.add((
        more.length * 3.0 +
            wide * 0.6 +
            (bass.row == ButtonRow.counter ? 0.8 : 0) +
            (bass.column - home).abs() * 0.1 +
            [for (final b in more) (b.column - home).abs()].fold(0, (a, b) => a + b) * 0.3 +
            // The seventh button goes without the fifth, and nobody minds.
            [
              for (final t in tones.difference(sounding))
                t == (chord.root + 7) % 12 ? 0.2 : 1.5,
            ].fold(0.0, (a, b) => a + b) +
            [for (final b in more) if (b.row.index < 2) b].length * 0.5,
        ButtonGrip(all),
      ));
    }
  }

  for (final (i, a) in chords.indexed) {
    weigh([a]);
    for (final b in chords.skip(i + 1)) {
      weigh([a, b]);
    }
  }
  // Without a button for it, out of single basses: sus4, aug.
  if (found.isEmpty) {
    for (final (i, a) in singles.indexed) {
      weigh([a]);
      for (final (j, b) in singles.skip(i + 1).indexed) {
        weigh([a, b]);
        for (final c in singles.skip(i + j + 2)) {
          weigh([a, b, c]);
        }
      }
      for (final b in chords) {
        weigh([a, b]);
      }
    }
  }
  found.sort((a, b) => a.$1.compareTo(b.$1));
  final out = <ButtonGrip>[];
  final seen = <String>{};
  for (final (_, g) in found) {
    final key = ([for (final b in g.buttons) '${b.column}${b.row.index}']..sort()).join(' ');
    if (seen.add(key)) out.add(g);
    if (out.length == 6) break;
  }
  return out;
}
