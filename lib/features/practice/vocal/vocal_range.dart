/// The singer's vocal range — the lowest and highest comfortable notes — that
/// vocal exercises orient to. Pure model + helpers (no Flutter), JSON-persisted
/// as a user preference.
library;

/// MIDI note numbers (C4 = 60). [lowMidi] <= [highMidi] is enforced.
class VocalRange {
  VocalRange({required int lowMidi, required int highMidi})
      : lowMidi = lowMidi <= highMidi ? lowMidi : highMidi,
        highMidi = highMidi >= lowMidi ? highMidi : lowMidi;

  /// A safe default until the singer sets their own (C3–C5, ~2 octaves).
  static final VocalRange defaultRange = VocalRange(lowMidi: 48, highMidi: 72);

  /// Picker bounds (C2–C6) — generous around typical voices.
  static const int minPickMidi = 36;
  static const int maxPickMidi = 84;

  final int lowMidi;
  final int highMidi;

  /// Span in semitones (0 = a single note).
  int get semitones => highMidi - lowMidi;

  VocalRange copyWith({int? lowMidi, int? highMidi}) => VocalRange(
        lowMidi: lowMidi ?? this.lowMidi,
        highMidi: highMidi ?? this.highMidi,
      );

  Map<String, Object?> toJson() => {'low': lowMidi, 'high': highMidi};

  factory VocalRange.fromJson(Map<String, Object?> json) => VocalRange(
        lowMidi: (json['low'] as num?)?.toInt() ?? 48,
        highMidi: (json['high'] as num?)?.toInt() ?? 72,
      );

  @override
  bool operator ==(Object other) =>
      other is VocalRange &&
      other.lowMidi == lowMidi &&
      other.highMidi == highMidi;

  @override
  int get hashCode => Object.hash(lowMidi, highMidi);

  @override
  String toString() => 'VocalRange(${noteName(lowMidi)}–${noteName(highMidi)})';
}

const List<String> _names = [
  'C', 'C♯', 'D', 'D♯', 'E', 'F', 'F♯', 'G', 'G♯', 'A', 'A♯', 'B' //
];

/// Human-readable note name with octave (e.g. 60 → "C4", 61 → "C♯4").
String noteName(int midi) {
  final m = midi.clamp(0, 127);
  return '${_names[m % 12]}${(m ~/ 12) - 1}';
}
