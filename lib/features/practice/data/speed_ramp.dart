/// Pure speed-trainer ramp math (Phase 5): given a start/target tempo, a
/// per-step increment and how many bars to hold each step, compute the BPM at a
/// given step and when the ramp is finished. Supports ramping up or down.
library;

/// Number of increment steps needed to get from [start] to [target].
/// Step 0 is the start tempo; the final step lands exactly on [target].
int speedRampTotalSteps({
  required int start,
  required int target,
  required int increment,
}) {
  if (increment <= 0 || start == target) return 0;
  return ((target - start).abs() / increment).ceil();
}

/// The BPM at completed-step [step], clamped so it never overshoots [target].
int speedRampBpm({
  required int start,
  required int target,
  required int increment,
  required int step,
}) {
  if (step <= 0 || increment <= 0) return start;
  final dir = target >= start ? 1 : -1;
  final raw = start + dir * increment * step;
  return target >= start ? raw.clamp(start, target) : raw.clamp(target, start);
}

/// Whether the ramp has reached its target by [step].
bool speedRampComplete({
  required int start,
  required int target,
  required int increment,
  required int step,
}) =>
    step >= speedRampTotalSteps(start: start, target: target, increment: increment);
