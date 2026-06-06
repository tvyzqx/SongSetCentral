/// Pure A/B loop maths (Phase 5): region normalization and the seek-back
/// decision that drives the looping player. Dependency-free so it stays
/// unit-testable; the player widget feeds it positions and applies the result.
library;

/// A normalized A/B loop region in milliseconds.
typedef LoopRegion = ({int startMs, int endMs});

/// Shortest allowed loop so a region can't collapse to a point.
const minLoopMs = 200;

/// Clamps [ms] into `0..durationMs`.
int clampMs(int ms, int durationMs) {
  if (durationMs < 0) durationMs = 0;
  if (ms < 0) return 0;
  if (ms > durationMs) return durationMs;
  return ms;
}

/// Normalizes a candidate region: clamps both ends to the track, orders them so
/// start < end, and enforces [minLoopMs] (extending the end out, then pulling
/// the start in if the track is too short to grow the end).
LoopRegion normalizeRegion(int aMs, int bMs, int durationMs) {
  if (durationMs < 0) durationMs = 0;
  var start = clampMs(aMs, durationMs);
  var end = clampMs(bMs, durationMs);
  if (end < start) {
    final tmp = start;
    start = end;
    end = tmp;
  }
  if (end - start < minLoopMs) {
    end = clampMs(start + minLoopMs, durationMs);
    if (end - start < minLoopMs) {
      start = clampMs(end - minLoopMs, durationMs);
    }
  }
  return (startMs: start, endMs: end);
}

/// The position to seek back to when the loop end is reached, or null to keep
/// playing. Returns the region start once [positionMs] has hit or passed the
/// region end.
int? loopSeekTarget(int positionMs, LoopRegion region) =>
    positionMs >= region.endMs ? region.startMs : null;

/// `m:ss.t` clock for a marker position (tenths of a second).
String formatLoopClock(int ms) {
  if (ms < 0) ms = 0;
  final totalSeconds = ms ~/ 1000;
  final m = totalSeconds ~/ 60;
  final s = totalSeconds % 60;
  final tenths = (ms % 1000) ~/ 100;
  return '$m:${s.toString().padLeft(2, '0')}.$tenths';
}
