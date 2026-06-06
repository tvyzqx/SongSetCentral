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

  /// 1-based running order.
  final int position;
  final String title;
  final String? artist;
  final String? key;
  final int? bpm;

  /// This song's own length (null when unknown).
  final int? durationSeconds;

  /// Seconds from the start of the set to this song's downbeat — the running
  /// stage clock. Includes prior song lengths plus a changeover buffer before
  /// each song after the first.
  final int startOffsetSeconds;
}

/// Builds the run-sheet rows. [changeoverSeconds] is the buffer inserted before
/// every song after the first; unknown durations count as 0 toward the clock.
List<RunSheetRow> buildRunSheet(
  List<RunSheetEntry> entries, {
  int changeoverSeconds = 60,
}) {
  final rows = <RunSheetRow>[];
  var offset = 0;
  for (var i = 0; i < entries.length; i++) {
    final e = entries[i];
    if (i > 0) offset += changeoverSeconds;
    rows.add(RunSheetRow(
      position: i + 1,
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
