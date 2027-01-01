/// What a chord symbol consists of, and the other way round: what chord some
/// notes are. Pure, so that it can be measured against a table in the tests.
library;

import 'chord.dart';
import 'midi_export.dart' show pitchClassOf;

/// A tone of a chord: so many semitones above the root (below 12), and which
/// step of the scale it is (1, 3, 5, 7, 9 …), which decides its name.
typedef ChordTone = ({int semitones, int degree});

class ChordTones {
  const ChordTones({
    required this.chord,
    required this.root,
    required this.tones,
    this.bass,
  });

  final Chord chord;

  /// As pitch classes, C = 0.
  final int root;
  final int? bass;

  /// The root first, then upwards as the chord is built.
  final List<ChordTone> tones;

  int pitchClass(ChordTone t) => (root + t.semitones) % 12;

  /// Every pitch class that belongs to it, with the bass.
  Set<int> get all => {for (final t in tones) pitchClass(t), ?bass};

  /// What [pitchClass] is called in this chord: in Cm it is Eb and not D#.
  String nameOf(int pitchClass) {
    for (final t in tones) {
      if (this.pitchClass(t) == pitchClass) {
        return _named(chord.root, root, t);
      }
    }
    return pitchClass == bass ? chord.bass! : noteOfPitchClass(pitchClass);
  }

  /// The tones that have to sound when there are not enough strings: the fifth
  /// goes first, then what lies between the seventh and the highest one.
  Set<int> needed(int room) {
    final must = [...tones];
    void drop(bool Function(ChordTone) which) {
      if (must.length > room) {
        final i = must.indexWhere(which);
        if (i >= 0) must.removeAt(i);
      }
    }

    drop((t) => t.degree == 5 && t.semitones == 7);
    if (must.any((t) => t.degree == 13)) {
      drop((t) => t.degree == 11);
      drop((t) => t.degree == 9);
    }
    if (must.any((t) => t.degree == 11)) {
      drop((t) => t.degree == 3);
      drop((t) => t.degree == 9);
    }
    drop((t) => t.degree == 1);
    drop((t) => t.degree == 5);
    return {for (final t in must) pitchClass(t)};
  }

  /// The tones of [symbol] ("F#m7/A"); null when it is no chord this knows.
  static ChordTones? of(String symbol) {
    // "C6/9" is no C6 over a 9.
    final chord = Chord.tryParse(symbol.replaceFirst('6/9', '69'));
    final root = chord == null ? null : pitchClassOf(chord.root);
    if (chord == null || root == null) return null;
    final tones = _tonesOf(chord.quality);
    if (tones == null) return null;
    return ChordTones(
      chord: chord,
      root: root,
      tones: tones,
      bass: chord.bass == null ? null : pitchClassOf(chord.bass!),
    );
  }
}

const _letters = ['C', 'D', 'E', 'F', 'G', 'A', 'B'];
const _natural = [0, 2, 4, 5, 7, 9, 11];

String _named(String rootName, int root, ChordTone t) {
  final at = (_letters.indexOf(rootName[0]) + t.degree - 1) % 7;
  var alter = (root + t.semitones - _natural[at]) % 12;
  if (alter > 6) alter -= 12;
  return switch (alter) {
    0 => _letters[at],
    1 => '${_letters[at]}#',
    -1 => '${_letters[at]}b',
    // "Ebb" helps nobody to find the key.
    _ => noteOfPitchClass(root + t.semitones),
  };
}

const _usual = ['C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B'];

/// The name most people would use for a note alone.
String noteOfPitchClass(int pitchClass) => _usual[pitchClass % 12];

final _tokens = RegExp(
  r'(maj|ma|M|j|Δ)|(sus)(24|2|4)?|(add|no|omit)(#|b)?(\d+)|(alt)|'
  r'(#|b|\+|-)(5|9|11|13)|(69|13|11|9|7|6|5|4|2)|(dim|°|o)|(ø)|(aug|\+)',
);

List<ChordTone>? _tonesOf(String quality) {
  var s = quality
      .replaceAll(RegExp(r'[\s(),]'), '')
      .replaceAll('♯', '#')
      .replaceAll('♭', 'b')
      .replaceAll('Maj', 'maj')
      .replaceFirst(RegExp('^dom'), '');
  int? third = 4, fifth = 7, seventh;
  var thirdDegree = 3;
  var major = false, flat = false;
  // By degree; the number is how many semitones above the root.
  final more = <int, int>{};
  final changed = <int, List<int>>{};
  final minor = RegExp(r'^(min|mi|m(?!aj|a\d)|-)').firstMatch(s);
  if (minor != null) {
    third = 3;
    s = s.substring(minor.end);
  }
  var at = 0;
  while (at < s.length) {
    final m = _tokens.matchAsPrefix(s, at);
    if (m == null || m.end == at) return null;
    at = m.end;
    if (m[1] != null) {
      major = true;
      if (m[1] == 'Δ') seventh = 11;
      // "C7M", as it is written in Brazil and France.
      if (seventh == 10) seventh = 11;
    } else if (m[2] != null) {
      (third, thirdDegree) = m[3] == '2' ? (2, 2) : (5, 4);
      if (m[3] == '24') more[2] = 2;
    } else if (m[4] == 'add') {
      final by = m[5] == '#' ? 1 : m[5] == 'b' ? -1 : 0;
      final n = int.parse(m[6]!);
      final plain = const {2: 2, 4: 5, 6: 9, 9: 2, 11: 5, 13: 9, 7: 10}[n];
      if (plain == null) return null;
      more[n] = plain + by;
    } else if (m[4] != null) {
      if (m[6] == '3') {
        third = null;
      } else if (m[6] == '5') {
        fifth = null;
      } else {
        return null;
      }
    } else if (m[7] != null) {
      seventh = 10;
      fifth = 8;
      changed[9] = [1];
    } else if (m[8] != null) {
      final up = m[8] == '#' || m[8] == '+';
      switch (m[9]) {
        case '5':
          fifth = up ? 8 : 6;
        case '9':
          (changed[9] ??= []).add(up ? 3 : 1);
        case '11':
          (changed[11] ??= []).add(up ? 6 : 4);
        case '13':
          (changed[13] ??= []).add(up ? 10 : 8);
      }
    } else if (m[10] case final n?) {
      switch (n) {
        case '5':
          third = null;
        case '2' || '4':
          more[int.parse(n)] = n == '2' ? 2 : 5;
        case '6':
          more[6] = 9;
        case '69':
          more[6] = 9;
          more[9] = 2;
        default:
          seventh = flat ? 9 : major ? 11 : 10;
          final high = int.parse(n);
          if (high >= 9) more[9] = 2;
          // The eleventh grates against a major third: a 13 goes without it.
          if (high == 11 || high == 13 && third == 3) more[11] = 5;
          if (high == 13) more[13] = 9;
      }
    } else if (m[11] != null) {
      (third, fifth, flat) = (3, 6, true);
    } else if (m[12] != null) {
      (third, fifth, seventh) = (3, 6, 10);
    } else {
      fifth = 8;
    }
  }
  final out = <ChordTone>[
    (semitones: 0, degree: 1),
    if (third != null) (semitones: third, degree: thirdDegree),
    if (fifth != null) (semitones: fifth, degree: 5),
    if (seventh != null) (semitones: seventh, degree: 7),
  ];
  for (final d in {...more.keys, ...changed.keys}.toList()..sort()) {
    for (final n in changed[d] ?? [more[d]!]) {
      if (out.every((t) => t.semitones != n)) {
        out.add((semitones: n, degree: d));
      }
    }
  }
  return out;
}

/// The kinds of chords that are looked for, the more usual first.
const List<String> chordQualities = [
  '', 'm', '7', 'm7', 'maj7', 'sus4', 'sus2', 'add9', '6', 'm6', 'dim', //
  '9', 'm9', 'maj9', '7sus4', 'm7b5', 'dim7', 'aug', '5', 'madd9', '69', //
  'mmaj7', '11', 'm11', '13', '7b9', '7#9', '7b5', '7#5', 'maj7#11', 'm13',
];

final _shapes = {
  for (final q in chordQualities)
    q: {for (final t in _tonesOf(q)!) t.semitones: t.degree},
};

/// What chords the [notes] can be, given as MIDI numbers: the likeliest first,
/// at most [most]. Empty when nothing fits.
List<String> chordsOf(Iterable<int> notes, {int most = 6}) {
  if (notes.isEmpty) return const [];
  final low = notes.reduce((a, b) => a < b ? a : b) % 12;
  final there = {for (final n in notes) n % 12};
  if (there.length < 2) return const [];
  final found = <String, double>{};
  void look(Set<int> set, double extra) {
    for (final root in set) {
      for (final (i, q) in chordQualities.indexed) {
        final shape = _shapes[q]!;
        final own = {for (final s in shape.keys) (root + s) % 12};
        if (!own.containsAll(set)) continue;
        final missing = [for (final s in shape.keys) if (!set.contains((root + s) % 12)) s];
        // Only a plain fifth may be left out, and only of a larger chord.
        if (missing.isNotEmpty && (shape.length < 4 || missing.length > 1 || missing.single != 7)) {
          continue;
        }
        final name = '${chordRoot(root, minor: shape[3] == 3)}$q';
        final over = low == root ? '' : '/${noteOfPitchClass(low)}';
        final cost = i * 0.25 + extra + (over.isEmpty ? 0 : 4) + missing.length * 2;
        found.update('$name$over', (c) => c < cost ? c : cost, ifAbsent: () => cost);
      }
    }
  }

  look(there, 0);
  // A strange bass below a chord that is clear without it.
  if (there.length > 3 && found.keys.every((n) => n.contains('/'))) {
    look({...there}..remove(low), 3);
  }
  final names = found.keys.toList()
    ..sort((a, b) => found[a]!.compareTo(found[b]!));
  return names.take(most).toList();
}

/// The usual name of a root: C#m, but Eb.
String chordRoot(int pitchClass, {bool minor = false}) => switch (pitchClass % 12) {
      1 => minor ? 'C#' : 'Db',
      8 => minor ? 'G#' : 'Ab',
      final n => noteOfPitchClass(n),
    };
