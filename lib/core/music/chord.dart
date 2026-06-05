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

  @override
  String toString() => bass == null ? '$root$quality' : '$root$quality/$bass';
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
