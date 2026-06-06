/// Pure metronome scheduling maths (Phase 5): classifies each scheduled beat as
/// a count-in or a musical beat. Kept dependency-free so it stays unit-testable;
/// the SoLoud-backed engine applies the result (which sound to play, which dot
/// to light, the count-in countdown).
library;

/// How a single scheduled beat should be treated.
///
/// - [isCountIn]: a lead-in click, not part of the bar yet.
/// - [beatInBar]: 0-based position within the bar (musical beats only; for a
///   count-in beat it mirrors the lead-in index, for UI symmetry).
/// - [accent]: whether to play the bright accent click (bar downbeat, and every
///   count-in click).
/// - [countInRemaining]: count-in clicks left including this one (0 once the
///   music has started).
typedef BeatPlan = ({
  bool isCountIn,
  int beatInBar,
  bool accent,
  int countInRemaining,
});

/// Total count-in clicks for [bars] bars of [beatsPerBar].
int countInBeats(int bars, int beatsPerBar) =>
    (bars < 0 ? 0 : bars) * (beatsPerBar < 1 ? 1 : beatsPerBar);

/// Classifies the zero-based [scheduledBeat] given a [countInBeats] lead-in and
/// the current [beatsPerBar].
BeatPlan planBeat(
  int scheduledBeat, {
  required int countInBeats,
  required int beatsPerBar,
}) {
  final bpb = beatsPerBar < 1 ? 1 : beatsPerBar;
  final lead = countInBeats < 0 ? 0 : countInBeats;
  if (scheduledBeat < lead) {
    return (
      isCountIn: true,
      beatInBar: scheduledBeat % bpb,
      accent: true,
      countInRemaining: lead - scheduledBeat,
    );
  }
  final beatInBar = (scheduledBeat - lead) % bpb;
  return (
    isCountIn: false,
    beatInBar: beatInBar,
    accent: beatInBar == 0,
    countInRemaining: 0,
  );
}
