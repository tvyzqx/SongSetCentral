import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import 'package:songsetcentral/core/music/text_import.dart';

/// A letter on a page; y grows upwards, as in a PDF.
typedef Glyph = ({
  String text,
  double left,
  double right,
  double top,
  double bottom,

  /// The file has a blank before it.
  bool spaced,
});

/// A longer PDF is a book, not a song.
const int _maxPages = 6;
const int _maxBytes = 8 * 1024 * 1024;

/// Fewer lines of chords, and the pages say more than the text.
const int _minChordLines = 3;

/// The words and chords written in a PDF, chords above the words. Null for
/// scans, for notes, and for whatever else is no sheet with chords. Nothing
/// leaves the device.
Future<String?> pdfSheetText(Uint8List bytes) async {
  if (bytes.length > _maxBytes) return null;
  // Without letters there is nothing to read; objects may be packed.
  final raw = latin1.decode(bytes);
  if (!raw.contains('/Font') && !raw.contains('/ObjStm')) return null;
  pdfrxFlutterInitialize();
  final document = await PdfDocument.openData(bytes,
      sourceName: 'text-${bytes.length}-${identityHashCode(bytes)}');
  try {
    if (document.pages.length > _maxPages) return null;
    final pages = <List<List<Glyph>>>[];
    for (final p in document.pages) {
      final text = await (await p.ensureLoaded()).loadText();
      if (text == null) return null;
      pages.add(_runs(text));
    }
    return sheetText(pages);
  } finally {
    await document.dispose();
  }
}

/// The letters as they follow each other, cut where a line ends.
List<List<Glyph>> _runs(PdfPageRawText text) {
  final runs = <List<Glyph>>[[]];
  final all = text.fullText;
  var spaced = false;
  for (var i = 0; i < all.length && i < text.charRects.length; i++) {
    if (all[i] == '\n' || all[i] == '\r') {
      runs.add([]);
      spaced = false;
      continue;
    }
    if (all[i].trim().isEmpty) {
      spaced = true;
      continue;
    }
    final r = text.charRects[i];
    runs.last.add((
      text: all[i],
      left: r.left,
      right: r.right,
      top: r.top,
      bottom: r.bottom,
      spaced: spaced,
    ));
    spaced = false;
  }
  return [for (final r in runs) if (r.isNotEmpty) r];
}

/// Signs of notes, which programs for notes write as letters.
bool _isNoteSign(String c) {
  final u = c.runes.first;
  return u >= 0xe000 && u <= 0xf8ff || u >= 0x1d100 && u <= 0x1d1ff;
}

class _Line {
  _Line(this.glyphs, {this.starts = const {}})
      : top = glyphs.map((g) => g.top).reduce(math.max),
        bottom = glyphs.map((g) => g.bottom).reduce(math.min);

  final List<Glyph> glyphs;

  /// Where another run begins: the file does not say what is between them.
  final Set<Glyph> starts;
  final double top, bottom;

  double get left => glyphs.first.left;
  double get right => glyphs.last.right;
  double get middle => (top + bottom) / 2;
  double get height => top - bottom;
}

double _median(List<double> of) =>
    of.isEmpty ? 0 : (of..sort())[of.length ~/ 2];

/// The sheet in the letters of [pages], or null when it is none.
String? sheetText(List<List<List<Glyph>>> pages) {
  final out = <String>[];
  var signs = 0;
  for (final runs in pages) {
    for (final r in runs) {
      signs += r.where((g) => _isNoteSign(g.text)).length;
    }
    if (signs > 3) return null;
    if (out.isNotEmpty) out.add('');
    for (final column in _columns(runs)) {
      if (out.isNotEmpty && out.last.isNotEmpty) out.add('');
      out.addAll(_page(_lines(column)));
    }
  }
  final lines = [for (final l in out) if (!_isPageNumber(l)) l];
  final chords = lines.where(isChordLine).length;
  final words = lines
      .where((l) => l.trim().isNotEmpty && !isChordLine(l) && !isTabLine(l))
      .toList();
  // Below notes the words stand in syllables: "Hal - le - lu - jah".
  final split = words
      .where((l) => RegExp(r'\p{L} ?[-–] \p{L}', unicode: true)
          .allMatches(l)
          .length > 1)
      .length;
  final inline = isChordPro(lines.join('\n'))
      ? lines.where((l) => RegExp(r'\[[A-H][^\]]{0,8}\]').hasMatch(l)).length
      : 0;
  if (chords + inline < _minChordLines || split * 4 > words.length) return null;
  return '${lines.join('\n').trim()}\n';
}

bool _isPageNumber(String line) => RegExp(
      r'^\s*(?:(?:page|seite|p[aá]gina|p[aá]g\.?|s\.|p\.)\s*\d{1,2}(?:\s*(?:/|of|von|de|sur|di)\s*\d{1,2})?'
      r'|\d{1,2}\s*(?:/|of|von|de|sur|di)\s*\d{1,2}|[-–]\s*\d{1,2}\s*[-–])\s*$',
      caseSensitive: false,
    ).hasMatch(line);

/// Two columns are read one after the other, what goes across them first.
List<List<List<Glyph>>> _columns(List<List<Glyph>> runs) {
  if (runs.length < 12) return [runs];
  final left = runs.map((r) => r.first.left).reduce(math.min);
  final right = runs.map((r) => r.last.right).reduce(math.max);
  for (var part = 0.35; part <= 0.65; part += 0.02) {
    final x = left + (right - left) * part;
    final across = [
      for (final r in runs) if (r.first.left < x && r.last.right > x) r,
    ];
    if (across.length > 4) continue;
    final a = [for (final r in runs) if (r.last.right <= x) r];
    final b = [for (final r in runs) if (r.first.left >= x) r];
    double top(List<List<Glyph>> of) =>
        of.map((r) => r.first.top).reduce(math.max);
    // Both are full of lines of their own, not of chords far to the right.
    int words(List<List<Glyph>> of) => of.where((r) => r.length > 8).length;
    if (words(a) < 6 || words(b) < 6) continue;
    final below = math.max(top(a), top(b));
    if (across.any((r) => r.first.bottom < below - 1)) continue;
    return [if (across.isNotEmpty) across, a, b];
  }
  return [runs];
}

/// Runs at the same height are one line, from the top down.
List<_Line> _lines(List<List<Glyph>> runs) {
  final sorted = [for (final r in runs) _Line(r)]
    ..sort((a, b) => b.middle.compareTo(a.middle));
  final rows = <List<_Line>>[];
  for (final r in sorted) {
    final row = rows.lastOrNull;
    final first = row?.first;
    if (first != null &&
        math.min(first.top, r.top) - math.max(first.bottom, r.bottom) >
            math.min(first.height, r.height) * 0.5) {
      row!.add(r);
    } else {
      rows.add([r]);
    }
  }
  return [
    for (final row in rows)
      _Line([for (final r in row) ...r.glyphs]
        ..sort((a, b) => a.left.compareTo(b.left)),
          starts: {for (final r in row) r.glyphs.first}),
  ];
}

/// The text of a line, and which column each letter has.
({String text, List<int> at}) _write(_Line line, double cell) {
  final b = StringBuffer();
  final at = <int>[];
  Glyph? last;
  for (final g in line.glyphs) {
    if (last != null) {
      final gap = g.left - last.right;
      // Strings and dashes have wide sides; between them nothing is missing.
      final tight = '-|'.contains(last.text) || '-|'.contains(g.text);
      if (gap > cell * (tight ? 1.4 : 1.8)) {
        b.write(' ' * (gap / cell).round().clamp(1, 40));
      } else if (g.spaced ||
          !tight &&
              line.starts.contains(g) &&
              gap > (g.top - g.bottom) * 0.35 &&
              gap > line.height * 0.3) {
        b.write(' ');
      }
    }
    at.add(b.length);
    b.write(g.text);
    last = g;
  }
  return (text: '$b', at: at);
}

List<String> _page(List<_Line> lines) {
  if (lines.isEmpty) return const [];
  // The usual width of a letter.
  double cellOf(_Line l) => math.max(l.height * 0.5,
      _median([for (final g in l.glyphs) g.right - g.left]));
  final written = [for (final l in lines) _write(l, math.max(1, cellOf(l)))];
  final size = _median([for (final l in lines) l.height]);
  final step = _median([
    for (var i = 1; i < lines.length; i++) lines[i - 1].middle - lines[i].middle,
  ]);
  final out = <String>[];
  for (var i = 0; i < lines.length; i++) {
    if (i > 0) {
      final gap = lines[i - 1].middle - lines[i].middle;
      // Below a large title who plays it stands further away.
      final title = i == 1 && lines[0].height > size * 1.25;
      if (gap > math.max(step * 1.55, title ? lines[0].height * 2.2 : 0)) {
        out.add('');
      }
    }
    final text = written[i].text;
    final below = i + 1 < lines.length &&
            lines[i].middle - lines[i + 1].middle < size * 3
        ? i + 1
        : null;
    if (below == null || !isChordLine(text) || isChordLine(written[below].text)) {
      out.add(text);
      continue;
    }
    out.add(_above(lines[i], written[i], lines[below], written[below]));
  }
  return out;
}

/// The chords of a line, each above the letter it stands over on the page.
String _above(_Line chords, ({String text, List<int> at}) said, _Line words,
    ({String text, List<int> at}) sung) {
  final cell = math.max(
      1.0, (words.right - words.left) / math.max(1, sung.text.length));
  int column(double x) {
    if (x > words.right + cell * 0.3) {
      return sung.text.length + ((x - words.right) / cell).round();
    }
    var best = 0;
    for (var i = 1; i < words.glyphs.length; i++) {
      if ((words.glyphs[i].left - x).abs() <
          (words.glyphs[best].left - x).abs()) {
        best = i;
      }
    }
    return sung.at[best];
  }

  final b = StringBuffer();
  for (final m in RegExp(r'\S+').allMatches(said.text)) {
    final x = chords.glyphs[said.at.indexOf(m.start)].left;
    final at = column(x);
    final gap = at - b.length;
    b
      ..write(' ' * (b.isEmpty ? gap : math.max(1, gap)))
      ..write(m[0]);
  }
  return '$b';
}
