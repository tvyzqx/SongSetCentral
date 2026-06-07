/// Pure helpers for composing screen-reader labels (Phase 10 accessibility).
///
/// Keeping the string/number assembly here (dependency-free) lets widgets feed
/// already-localized fragments in and stay declarative, and lets us unit-test
/// the joining/summary logic. See `core/widgets/empty_state.dart` and the
/// per-feature widgets for where these are applied.
library;

/// Joins [parts] into a single comma-separated phrase, dropping nulls, empties
/// and whitespace-only fragments. Used to turn a card's scattered text/pills
/// into one coherent announcement (e.g. "Wonderwall, Oasis, F#m, 120 BPM").
String joinSemantics(Iterable<String?> parts) => parts
    .whereType<String>()
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .join(', ');

/// Aggregate stats for a bar chart, so a widget can compose a spoken summary
/// of an otherwise canvas-only (screen-reader-invisible) chart.
typedef BarChartSummary = ({double total, double peak, int activeBars});

BarChartSummary barChartSummary(List<double> values) {
  var total = 0.0;
  var peak = 0.0;
  var active = 0;
  for (final v in values) {
    if (v <= 0) continue;
    total += v;
    if (v > peak) peak = v;
    active++;
  }
  return (total: total, peak: peak, activeBars: active);
}
