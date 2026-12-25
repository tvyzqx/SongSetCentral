/// Pure, dependency-free run-sheet model for a setlist (Phase 7). Turns an
/// ordered list of songs into numbered rows with a cumulative stage clock so the
/// PDF/run-sheet layer (and tests) stay trivial. Mirrors the inputs of
/// `core/music/setlist_analysis.dart`.
library;

/// Minimal per-song info a run sheet needs. Drift songs map onto this.
typedef RunSheetEntry = ({
  String title,
  String? artist,
  String? key,
  int? bpm,
  int? durationSeconds,
});

/// One printed line of the run sheet.
class RunSheetRow {
  const RunSheetRow({
    required this.position,
    required this.title,
    required this.artist,
    required this.key,
    required this.bpm,
    required this.durationSeconds,
    required this.startOffsetSeconds,
  });

  /// Number of the song, from 1; null for a break or an announcement.
  final int? position;
  final String title;
  final String? artist;
  final String? key;
  final int? bpm;

  /// This song's own length (null when unknown).
  final int? durationSeconds;

  bool get isBreak => position == null;

  /// Seconds from the start of the set to this song's downbeat — the running
  /// stage clock. Includes prior song lengths plus a changeover buffer before
  /// each song after the first.
  final int startOffsetSeconds;
}

/// Builds the run-sheet rows. [changeoverSeconds] is the buffer inserted before
/// every song after the first; unknown durations count as 0 toward the clock.
/// [breaks] are the indexes of entries that are no songs; one with a known
/// length takes the place of the buffer.
List<RunSheetRow> buildRunSheet(
  List<RunSheetEntry> entries, {
  int changeoverSeconds = 60,
  Set<int> breaks = const {},
}) {
  final rows = <RunSheetRow>[];
  var offset = 0;
  var songs = 0;
  var buffer = false;
  for (var i = 0; i < entries.length; i++) {
    final e = entries[i];
    final isSong = !breaks.contains(i);
    if (isSong) {
      if (buffer) offset += changeoverSeconds;
      songs++;
      buffer = true;
    } else if (e.durationSeconds != null) {
      buffer = false;
    }
    rows.add(RunSheetRow(
      position: isSong ? songs : null,
      title: e.title,
      artist: e.artist,
      key: e.key,
      bpm: e.bpm,
      durationSeconds: e.durationSeconds,
      startOffsetSeconds: offset,
    ));
    offset += e.durationSeconds ?? 0;
  }
  return rows;
}
