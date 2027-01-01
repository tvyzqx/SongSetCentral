/// Lightweight chord model with transposition. Handles root, quality/extension
/// and optional slash bass (e.g. `G`, `Am7`, `Cmaj7`, `D/F#`).
class Chord {
  const Chord({
    required this.root,
    this.quality = '',
    this.bass,
  });

  final String root; // e.g. "C#", "Bb"
  final String quality; // e.g. "m7", "sus4", "maj7"
  final String? bass; // slash bass root, e.g. "F#"

  static const _sharpScale = [
    'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B',
  ];
  static const _flatScale = [
    'C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B',
  ];

  static final _chordPattern = RegExp(
    r'^([A-G][#b]?)([^/]*)(?:/([A-G][#b]?))?$',
  );

  /// Parses [raw], or returns null if it is not a recognizable chord token.
  static Chord? tryParse(String raw) {
    final match = _chordPattern.firstMatch(raw.trim());
    if (match == null) return null;
    return Chord(
      root: match.group(1)!,
      quality: match.group(2) ?? '',
      bass: match.group(3),
    );
  }

  static int _indexOf(String note) {
    final sharp = _sharpScale.indexOf(note);
    if (sharp != -1) return sharp;
    return _flatScale.indexOf(note);
  }

  static String _transposeNote(String note, int semitones, {required bool preferFlats}) {
    final index = _indexOf(note);
    if (index == -1) return note;
    final next = (index + semitones) % 12;
    final wrapped = next < 0 ? next + 12 : next;
    return (preferFlats ? _flatScale : _sharpScale)[wrapped];
  }

  /// Returns a new chord shifted by [semitones]. Keys with flats keep flats.
  Chord transpose(int semitones, {bool preferFlats = false}) {
    return Chord(
      root: _transposeNote(root, semitones, preferFlats: preferFlats),
      quality: quality,
      bass: bass == null
          ? null
          : _transposeNote(bass!, semitones, preferFlats: preferFlats),
    );
  }

  static const _simplifiedQualities = <String, String>{
    '': '', 'maj': '', 'M': '',
    '6': '', '7': '', '9': '', '11': '', '13': '', 'maj7': '', 'maj9': '',
    'M7': '', 'add9': '', 'add11': '', '7b9': '', '7#9': '', '7b5': '',
    '7#5': '',
    'm': 'm', 'min': 'm', '-': 'm',
    'm6': 'm', 'm7': 'm', 'm9': 'm', 'm11': 'm', 'm13': 'm', 'min7': 'm',
    'madd9': 'm', 'mmaj7': 'm', 'mM7': 'm',
    'm7b5': 'dim', 'dim': 'dim', 'dim7': 'dim',
    'aug': 'aug', '+': 'aug',
    'sus2': 'sus2', 'sus4': 'sus4',
    'sus': 'sus4', '7sus4': 'sus4', '9sus4': 'sus4', '13sus4': 'sus4',
  };

  /// Returns a simplified chord (basic triad / sus, no extensions, no slash
  /// bass). Chords with an unknown quality are returned unchanged.
  Chord simplified() {
    final simple = _simplifiedQualities[quality];
    if (simple == null) return this;
    return Chord(root: root, quality: simple);
  }

  // Nashville scale degrees for each chromatic step above the tonic, using the
  // major scale as the reference and flats for the non-diatonic steps.
  static const _degrees = [
    '1', 'b2', '2', 'b3', '3', '4', '#4', '5', 'b6', '6', 'b7', '7',
  ];

  static String _degreeOf(int keyRoot, int noteIdx) {
    final interval = ((noteIdx - keyRoot) % 12 + 12) % 12;
    return _degrees[interval];
  }

  /// Renders this chord in the Nashville Number System relative to [key]
  /// (e.g. in the key of G: `G` -> `1`, `Em` -> `6m`, `D/F#` -> `5/7`).
  /// Returns null if [key] or this chord's root can't be parsed.
  String? toNashville(String key) {
    final keyChord = Chord.tryParse(key);
    if (keyChord == null) return null;
    final keyRoot = _indexOf(keyChord.root);
    final rootIdx = _indexOf(root);
    if (keyRoot == -1 || rootIdx == -1) return null;
    final number = _degreeOf(keyRoot, rootIdx);
    if (bass == null) return '$number$quality';
    final bassIdx = _indexOf(bass!);
    final bassPart = bassIdx == -1 ? bass! : _degreeOf(keyRoot, bassIdx);
    return '$number$quality/$bassPart';
  }

  /// The chord a Nashville number stands for in [key]: `6m` in G is `Em`. Null
  /// when [number] is none.
  static Chord? fromNashville(String number, String key) {
    final m = RegExp(r'^([b#]?[1-7])([^/]*)(?:/([b#]?[1-7]))?$').firstMatch(number);
    final keyRoot = _indexOf(Chord.tryParse(key)?.root ?? '');
    if (m == null || keyRoot == -1) return null;
    final flats = key.contains('b') || key.startsWith('F') && !key.startsWith('F#');
    String? note(String? degree) {
      if (degree == null) return null;
      final at = _degrees.indexOf(degree);
      return at == -1
          ? null
          : (flats || degree.startsWith('b') ? _flatScale : _sharpScale)[(keyRoot + at) % 12];
    }

    final root = note(m.group(1));
    if (root == null) return null;
    return Chord(root: root, quality: m.group(2)!, bass: note(m.group(3)));
  }

  @override
  String toString() => bass == null ? '$root$quality' : '$root$quality/$bass';
}

/// A capo recommendation: clamp at [fret] and play in the open-chord [shape].
class CapoSuggestion {
  const CapoSuggestion({required this.fret, required this.shape});

  final int fret;
  final String shape;
}

/// Suggests a capo position so a song in [key] can be played with common open
/// chord shapes (C, G, D, A, E or Am, Em, Dm), picking the lowest workable fret. Returns null
/// when [key] is unparseable or already an open-shape key (no capo needed).
CapoSuggestion? capoSuggestion(String key) {
  final k = Chord.tryParse(key);
  if (k == null) return null;
  final keyIdx = Chord._indexOf(k.root);
  if (keyIdx == -1) return null;
  final minor = RegExp('^m(?!aj)').hasMatch(k.quality);
  final shapes = minor
      ? const {9: 'Am', 4: 'Em', 2: 'Dm'}
      : const {0: 'C', 7: 'G', 2: 'D', 9: 'A', 4: 'E'};
  if (shapes.containsKey(keyIdx)) return null;
  for (var fret = 1; fret <= 11; fret++) {
    final shape = shapes[(keyIdx - fret) % 12];
    if (shape != null) return CapoSuggestion(fret: fret, shape: shape);
  }
  return null;
}

/// Number of semitones between two key roots (e.g. "G" -> "A" = 2).
int semitonesBetween(String fromKey, String toKey) {
  final from = Chord.tryParse(fromKey);
  final to = Chord.tryParse(toKey);
  if (from == null || to == null) return 0;
  final a = Chord._indexOf(from.root);
  final b = Chord._indexOf(to.root);
  if (a == -1 || b == -1) return 0;
  return (b - a) % 12;
}
