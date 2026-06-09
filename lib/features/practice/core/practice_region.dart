/// A repeatable practice region inside a song — the "set a loop" primitive that
/// works the same for any instrument: pick a part and an inclusive measure range
/// to isolate, slow down and loop. Maps to the `region` argument of
/// `buildPlaybackSchedule`.
library;

class PracticeRegion {
  const PracticeRegion({
    this.partId,
    required this.fromMeasure,
    required this.toMeasure,
  });

  /// Restrict to one part (null = the current visible selection).
  final String? partId;

  /// Inclusive measure indices; normalised so [from] <= [to].
  final int fromMeasure;
  final int toMeasure;

  int get from => fromMeasure <= toMeasure ? fromMeasure : toMeasure;
  int get to => toMeasure >= fromMeasure ? toMeasure : fromMeasure;

  bool contains(int measureIndex) =>
      measureIndex >= from && measureIndex <= to;

  /// The record shape `buildPlaybackSchedule` expects.
  ({int fromMeasure, int toMeasure}) get bounds =>
      (fromMeasure: from, toMeasure: to);

  @override
  bool operator ==(Object other) =>
      other is PracticeRegion &&
      other.partId == partId &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(partId, from, to);
}
