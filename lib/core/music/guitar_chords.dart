import 'package:songsetcentral/core/music/chord.dart';

/// A guitar voicing as text, string by string from the lowest.
///
/// [frets] / [fingers] are six space-separated values (low-E → high-E) **within
/// the [baseFret] window**: `-1` = muted, `0` = open, otherwise the fret offset
/// (1 = the first row of the diagram, which is labelled [baseFret]).
class GuitarChordShape {
  const GuitarChordShape({
    required this.baseFret,
    required this.frets,
    required this.fingers,
  });

  final int baseFret;
  final String frets;
  final String fingers;
}

/// Resolves a chord symbol (e.g. `C`, `Am7`, `F#m`, `Bb`) to a playable guitar
/// voicing. Open shapes come from a small curated table; everything else is
/// generated as a movable E- or A-shape barre (whichever sits lower on the
/// neck), giving full coverage for major / minor / dominant-7 / minor-7 / major-7.
///
/// Returns `null` for chords we can't sensibly diagram (exotic qualities), so
/// the UI can simply skip them.
GuitarChordShape? guitarChordShape(String symbol) {
  final chord = Chord.tryParse(symbol);
  if (chord == null) return null;

  final rootIdx = _noteIndex(chord.root);
  if (rootIdx < 0) return null;

  final quality = _normalizeQuality(chord.quality);
  if (quality == null) return null;

  // 1) Curated open voicing keyed by canonical name.
  final canonical = '${_sharpNames[rootIdx]}${_qualitySuffix[quality]}';
  final open = _openShapes[canonical];
  if (open != null) return open;

  // 2) Movable barre: pick whichever of the E-shape (root on the 6th string)
  //    or A-shape (root on the 5th string) lands lower on the neck.
  final eBase = (rootIdx - _eIndex) % 12; // E open = 4
  final aBase = (rootIdx - _aIndex) % 12; // A open = 9

  final options = <({int base, String shape})>[
    if (eBase != 0) (base: eBase, shape: 'E'),
    if (aBase != 0) (base: aBase, shape: 'A'),
  ]..sort((x, y) => x.base.compareTo(y.base));
  if (options.isEmpty) return null;

  final chosen = options.first;
  final pattern =
      (chosen.shape == 'E' ? _eBarre : _aBarre)[quality];
  if (pattern == null) return null;
  return GuitarChordShape(
    baseFret: chosen.base,
    frets: pattern.frets,
    fingers: pattern.fingers,
  );
}

/// The distinct, ordered chord symbols actually used by a song body so the UI
/// can show one diagram per chord. Order of first appearance is preserved.
List<String> uniqueChordSymbols(Iterable<String?> rawChords) {
  final seen = <String>{};
  final result = <String>[];
  for (final raw in rawChords) {
    final c = raw?.trim();
    if (c == null || c.isEmpty) continue;
    if (Chord.tryParse(c) == null) continue;
    if (seen.add(c)) result.add(c);
  }
  return result;
}

/// The grips that stand in every book, for a root with a sharp or none ("C",
/// "A#m7"): the open one, then the two that can be moved, the lower first.
/// String by string from the lowest; null = not played.
List<({List<int?> frets, List<int> fingers})> bookGuitarGrips(
    int root, String quality) {
  final q = _normalizeQuality(quality);
  if (q == null) return const [];
  ({List<int?> frets, List<int> fingers}) read(
          String frets, String fingers, int base) =>
      (
        frets: [
          for (final f in frets.split(' '))
            switch (int.parse(f)) { -1 => null, 0 => 0, final n => n + base - 1 },
        ],
        fingers: [for (final f in fingers.split(' ')) int.parse(f)],
      );
  final open = _openShapes['${_sharpNames[root]}${_qualitySuffix[q]}'];
  final moved = [
    (base: (root - _eIndex) % 12, pattern: _eBarre[q]),
    (base: (root - _aIndex) % 12, pattern: _aBarre[q]),
  ]..sort((a, b) => a.base - b.base);
  return [
    if (open != null) read(open.frets, open.fingers, open.baseFret),
    for (final m in moved)
      if (m.base > 0 && m.base < 11)
        if (m.pattern case final p?) read(p.frets, p.fingers, m.base),
  ];
}

// ── internals ──────────────────────────────────────────────────────────────

const _sharpNames = [
  'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B',
];
const _eIndex = 4;
const _aIndex = 9;

int _noteIndex(String note) {
  const map = {
    'C': 0, 'B#': 0,
    'C#': 1, 'Db': 1,
    'D': 2,
    'D#': 3, 'Eb': 3,
    'E': 4, 'Fb': 4,
    'F': 5, 'E#': 5,
    'F#': 6, 'Gb': 6,
    'G': 7,
    'G#': 8, 'Ab': 8,
    'A': 9,
    'A#': 10, 'Bb': 10,
    'B': 11, 'Cb': 11,
  };
  return map[note] ?? -1;
}

/// Internal quality buckets we can diagram.
enum _Quality { major, minor, dom7, min7, maj7 }

const _qualitySuffix = {
  _Quality.major: '',
  _Quality.minor: 'm',
  _Quality.dom7: '7',
  _Quality.min7: 'm7',
  _Quality.maj7: 'maj7',
};

_Quality? _normalizeQuality(String q) {
  final t = q.trim();
  // A capital M is major: CM7 is no Cm7.
  final s = t.startsWith('M') ? t.replaceFirst(RegExp('^M(aj)?'), 'maj') : t.toLowerCase();
  return switch (s) {
    'maj' => _Quality.major,
    '' => _Quality.major,
    'm' || 'min' || '-' => _Quality.minor,
    '7' || 'dom7' => _Quality.dom7,
    'm7' || 'min7' || '-7' => _Quality.min7,
    'maj7' || 'ma7' => _Quality.maj7,
    _ => null,
  };
}

typedef _Pattern = ({String frets, String fingers});

// Movable barre patterns (relative to baseFret window).
const Map<_Quality, _Pattern> _eBarre = {
  _Quality.major: (frets: '1 3 3 2 1 1', fingers: '1 3 4 2 1 1'),
  _Quality.minor: (frets: '1 3 3 1 1 1', fingers: '1 3 4 1 1 1'),
  _Quality.dom7: (frets: '1 3 1 2 1 1', fingers: '1 3 1 2 1 1'),
  _Quality.min7: (frets: '1 3 1 1 1 1', fingers: '1 3 1 1 1 1'),
  _Quality.maj7: (frets: '1 -1 2 2 1 -1', fingers: '1 0 3 4 2 0'),
};
const Map<_Quality, _Pattern> _aBarre = {
  _Quality.major: (frets: '-1 1 3 3 3 1', fingers: '0 1 3 4 4 1'),
  _Quality.minor: (frets: '-1 1 3 3 2 1', fingers: '0 1 3 4 2 1'),
  _Quality.dom7: (frets: '-1 1 3 1 3 1', fingers: '0 1 3 1 4 1'),
  _Quality.min7: (frets: '-1 1 3 1 2 1', fingers: '0 1 3 1 2 1'),
  _Quality.maj7: (frets: '-1 1 3 2 3 1', fingers: '0 1 3 2 4 1'),
};

// Curated open voicings (absolute frets, baseFret 1).
const Map<String, GuitarChordShape> _openShapes = {
  'C': GuitarChordShape(baseFret: 1, frets: '-1 3 2 0 1 0', fingers: '0 3 2 0 1 0'),
  'C7': GuitarChordShape(baseFret: 1, frets: '-1 3 2 3 1 0', fingers: '0 3 2 4 1 0'),
  'Cmaj7': GuitarChordShape(baseFret: 1, frets: '-1 3 2 0 0 0', fingers: '0 3 2 0 0 0'),
  'D': GuitarChordShape(baseFret: 1, frets: '-1 -1 0 2 3 2', fingers: '0 0 0 1 3 2'),
  'Dm': GuitarChordShape(baseFret: 1, frets: '-1 -1 0 2 3 1', fingers: '0 0 0 2 3 1'),
  'D7': GuitarChordShape(baseFret: 1, frets: '-1 -1 0 2 1 2', fingers: '0 0 0 2 1 3'),
  'Dm7': GuitarChordShape(baseFret: 1, frets: '-1 -1 0 2 1 1', fingers: '0 0 0 2 1 1'),
  'Dmaj7': GuitarChordShape(baseFret: 1, frets: '-1 -1 0 2 2 2', fingers: '0 0 0 1 1 1'),
  'E': GuitarChordShape(baseFret: 1, frets: '0 2 2 1 0 0', fingers: '0 2 3 1 0 0'),
  'Em': GuitarChordShape(baseFret: 1, frets: '0 2 2 0 0 0', fingers: '0 2 3 0 0 0'),
  'E7': GuitarChordShape(baseFret: 1, frets: '0 2 0 1 0 0', fingers: '0 2 0 1 0 0'),
  'Em7': GuitarChordShape(baseFret: 1, frets: '0 2 0 0 0 0', fingers: '0 2 0 0 0 0'),
  'Emaj7': GuitarChordShape(baseFret: 1, frets: '0 2 1 1 0 0', fingers: '0 3 1 2 0 0'),
  'F': GuitarChordShape(baseFret: 1, frets: '1 3 3 2 1 1', fingers: '1 3 4 2 1 1'),
  'Fmaj7': GuitarChordShape(baseFret: 1, frets: '-1 -1 3 2 1 0', fingers: '0 0 3 2 1 0'),
  'G': GuitarChordShape(baseFret: 1, frets: '3 2 0 0 0 3', fingers: '2 1 0 0 0 3'),
  'G7': GuitarChordShape(baseFret: 1, frets: '3 2 0 0 0 1', fingers: '3 2 0 0 0 1'),
  'Gmaj7': GuitarChordShape(baseFret: 1, frets: '3 2 0 0 0 2', fingers: '3 1 0 0 0 2'),
  'A': GuitarChordShape(baseFret: 1, frets: '-1 0 2 2 2 0', fingers: '0 0 1 2 3 0'),
  'Am': GuitarChordShape(baseFret: 1, frets: '-1 0 2 2 1 0', fingers: '0 0 2 3 1 0'),
  'A7': GuitarChordShape(baseFret: 1, frets: '-1 0 2 0 2 0', fingers: '0 0 2 0 3 0'),
  'Am7': GuitarChordShape(baseFret: 1, frets: '-1 0 2 0 1 0', fingers: '0 0 2 0 1 0'),
  'Amaj7': GuitarChordShape(baseFret: 1, frets: '-1 0 2 1 2 0', fingers: '0 0 2 1 3 0'),
  'B7': GuitarChordShape(baseFret: 1, frets: '-1 2 1 2 0 2', fingers: '0 2 1 3 0 4'),
};
