/// Pure planning helpers for a rehearsal (Phase 7), free of Flutter/drift deps
/// so they stay unit-testable.
///
/// A rehearsal's "song selection" and its assignable to-dos are both stored as
/// workspace tasks (a task that carries a `songId` is a song to rehearse; a task
/// without one is a general to-do). These helpers summarise completion for
/// either group.
library;

const _doneStatus = 'done';
const _openStatus = 'open';

/// Completion summary for a group of rehearsal tasks.
class RehearsalProgress {
  const RehearsalProgress({required this.total, required this.done});

  final int total;
  final int done;

  int get remaining => total - done;
  bool get isEmpty => total == 0;
  bool get isComplete => total > 0 && done == total;

  /// Completion as 0..1 (0 when there are no tasks).
  double get fraction => total == 0 ? 0 : done / total;

  /// Whole-percent completion (0..100).
  int get percent => (fraction * 100).round();
}

/// Aggregates task [statuses] into a [RehearsalProgress]. A task counts as done
/// only when its status is exactly `done`.
RehearsalProgress rehearsalProgress(Iterable<String> statuses) {
  var total = 0;
  var done = 0;
  for (final s in statuses) {
    total++;
    if (s == _doneStatus) done++;
  }
  return RehearsalProgress(total: total, done: done);
}

/// True when [status] should be treated as completed.
bool isTaskDone(String status) => status == _doneStatus;

/// Flips a task between `open` and `done` (used by the check-off controls).
String toggledTaskStatus(String status) =>
    status == _doneStatus ? _openStatus : _doneStatus;
