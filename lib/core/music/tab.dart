/// Pure guitar/bass tablature rendering (Phase 2): turns a structured grid of
/// fret cells into aligned ASCII tab and wraps it in a ChordPro `{start_of_tab}`
/// environment (which the renderer already shows verbatim in monospace). No
/// Flutter/drift deps so the column-alignment maths is unit-testable.
library;

/// Renders a structured tab into aligned ASCII lines, one per string.
///
/// [stringLabels] are the per-row labels in display order (top row first, e.g.
/// high-E down to low-E). [rows] holds one fret list per string — same length
/// and order as [stringLabels] — where each entry is the fret for that column
/// or `null` for no note. All rows must share the same column count.
///
/// Columns are width-aligned so multi-digit frets (e.g. 12) keep every string
/// vertically lined up.
String renderTab({
  required List<String> stringLabels,
  required List<List<int?>> rows,
}) {
  assert(stringLabels.length == rows.length, 'one label per string row');
  if (stringLabels.isEmpty) return '';

  final labelWidth =
      stringLabels.fold<int>(0, (m, l) => l.length > m ? l.length : m);
  final columnCount = rows.isEmpty ? 0 : rows.first.length;

  // Per-column display width = widest fret string in that column (min 1).
  final widths = <int>[];
  for (var c = 0; c < columnCount; c++) {
    var w = 1;
    for (final row in rows) {
      final f = row[c];
      if (f != null && f.toString().length > w) w = f.toString().length;
    }
    widths.add(w);
  }

  final lines = <String>[];
  for (var i = 0; i < stringLabels.length; i++) {
    final buf = StringBuffer()
      ..write(stringLabels[i].padRight(labelWidth))
      ..write('|');
    for (var c = 0; c < columnCount; c++) {
      final f = rows[i][c];
      final cell = (f == null ? '' : f.toString()).padLeft(widths[c], '-');
      buf
        ..write('-')
        ..write(cell);
    }
    buf.write('-|');
    lines.add(buf.toString());
  }
  return lines.join('\n');
}

/// Wraps already-rendered tab [ascii] in a ChordPro tab environment, optionally
/// labelled (e.g. "Intro riff"), ready to splice into a song body.
String wrapTabChordPro(String ascii, {String? label}) {
  final open = (label != null && label.trim().isNotEmpty)
      ? '{start_of_tab: ${label.trim()}}'
      : '{start_of_tab}';
  return '$open\n$ascii\n{end_of_tab}';
}
