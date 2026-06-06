/// Pure smart-setlist analysis (Phase 7): key flow on the circle of fifths,
/// awkward-key-jump flags, a tempo/energy curve and total duration with
/// changeover buffers. Dependency-free so it stays unit-testable ahead of the
/// setlist-builder UI that will surface it.
library;

import 'chord.dart';

/// The minimal per-song info the analysis needs. Drift songs map onto this.
typedef SetlistSong = ({
  String title,
  String? key,
  int? bpm,
  int? durationSeconds,
});

const _pitchClasses = <String, int>{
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

bool _isMinor(String quality) {
  final q = quality.toLowerCase();
  return (q.startsWith('m') && !q.startsWith('maj')) || q.startsWith('min');
}

/// Position of [key] on the circle of fifths as "fifths from C" (0..11), where
/// adjacent values are a perfect fifth apart. Minor keys are mapped to their
/// relative major so closely-related keys share a position. Returns null if the
/// key can't be parsed.
int? circleOfFifthsPosition(String key) {
  final chord = Chord.tryParse(key);
  if (chord == null) return null;
  var pc = _pitchClasses[chord.root];
  if (pc == null) return null;
  if (_isMinor(chord.quality)) pc = (pc + 3) % 12; // relative major
  return (pc * 7) % 12;
}

/// Shortest distance between two keys on the circle of fifths (0..6). 0 = same
/// key area, 1–2 = closely related, 6 = a tritone away. Null if either key is
/// unparseable.
int? keyFifthsDistance(String a, String b) {
  final pa = circleOfFifthsPosition(a);
  final pb = circleOfFifthsPosition(b);
  if (pa == null || pb == null) return null;
  final d = (pa - pb).abs() % 12;
  return d > 6 ? 12 - d : d;
}

/// A transition between two consecutive songs in the setlist.
class KeyJump {
  const KeyJump({
    required this.index,
    required this.fromTitle,
    required this.toTitle,
    required this.distance,
    required this.awkward,
  });

  /// Index of the *first* song of the pair in the setlist.
  final int index;
  final String fromTitle;
  final String toTitle;

  /// Circle-of-fifths distance, or null when a key is missing/unparseable.
  final int? distance;
  final bool awkward;
}

/// The full analysis result.
class SetlistAnalysis {
  const SetlistAnalysis({
    required this.songCount,
    required this.playSeconds,
    required this.changeoverSeconds,
    required this.totalSeconds,
    required this.tempoCurve,
    required this.keyJumps,
  });

  final int songCount;

  /// Sum of song durations (known durations only).
  final int playSeconds;

  /// Total changeover buffer added between songs.
  final int changeoverSeconds;

  /// [playSeconds] + [changeoverSeconds].
  final int totalSeconds;

  /// BPM per song in order (null where unknown) — the energy/tempo curve.
  final List<int?> tempoCurve;

  final List<KeyJump> keyJumps;

  Iterable<KeyJump> get awkwardJumps => keyJumps.where((j) => j.awkward);
}

/// Analyzes [songs]. [changeoverSeconds] is the buffer added between each pair
/// of songs; a jump is flagged awkward when its circle-of-fifths distance is at
/// or above [awkwardThreshold].
SetlistAnalysis analyzeSetlist(
  List<SetlistSong> songs, {
  int changeoverSeconds = 60,
  int awkwardThreshold = 4,
}) {
  final play = songs.fold<int>(0, (a, s) => a + (s.durationSeconds ?? 0));
  final changeover =
      songs.length > 1 ? changeoverSeconds * (songs.length - 1) : 0;

  final jumps = <KeyJump>[];
  for (var i = 0; i < songs.length - 1; i++) {
    final from = songs[i];
    final to = songs[i + 1];
    final dist = (from.key != null && to.key != null)
        ? keyFifthsDistance(from.key!, to.key!)
        : null;
    jumps.add(KeyJump(
      index: i,
      fromTitle: from.title,
      toTitle: to.title,
      distance: dist,
      awkward: dist != null && dist >= awkwardThreshold,
    ));
  }

  return SetlistAnalysis(
    songCount: songs.length,
    playSeconds: play,
    changeoverSeconds: changeover,
    totalSeconds: play + changeover,
    tempoCurve: songs.map((s) => s.bpm).toList(),
    keyJumps: jumps,
  );
}
