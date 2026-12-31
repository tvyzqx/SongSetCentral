/// Derived projections of a [SongScore] (§5A): turn the one canonical model into
/// the views the UI shows. Pure and dependency-free so the projections are
/// unit-testable; the widgets render the resulting ChordPro with the existing
/// engine.
///
/// `songScoreToChordPro` is the **chord/lyric view**: header directives, chords
/// over lyrics in lines as the text is sung, every verse, sections and repeats —
/// and an instrumental section (a solo: notes but no lyrics) as a real
/// `{start_of_tab}` block at that spot instead of an empty chord line.
///
/// `songScorePartToTab` renders a single fretted part as a tab block.
library;

import 'harmony_text.dart';
import 'score_time.dart';
import 'song_score.dart';
import 'tab.dart';

/// Projects [score] to a ChordPro chord/lyric sheet.
///
/// [visibleParts] (part ids) optionally restricts whose text is shown; null =
/// all. With [textFromAnyPart] the text of another part is used when the
/// visible ones have none, so a guitarist reads the words the choir sings.
/// Chords come from the whole score. When [includeTab] is set, instrumental
/// sections of fretted parts render as tab blocks.
String songScoreToChordPro(
  SongScore score, {
  Set<String>? visibleParts,
  bool includeTab = true,
  bool textFromAnyPart = false,
}) {
  final parts = [
    for (final p in score.parts)
      if (visibleParts == null || visibleParts.contains(p.id)) p,
  ];
  final out = StringBuffer();
  _writeHeader(out, score);

  final count = barCount(score);
  if (count == 0) return out.toString().trim();
  final lyricPart = _firstWithLyrics(parts) ??
      (textFromAnyPart ? _firstWithLyrics(score.parts) : null);
  final tabPart = includeTab ? _firstFretted(parts) : null;
  final sheet = _Sheet(score, lyricPart);
  final sections = _sectionRanges(score.global.sections, count);

  final blocks = <(String, int)>[];
  for (final block in sheet.blocks(sections)) {
    final text = _blockText(sheet, block, tabPart, sung: lyricPart != null);
    if (text.isEmpty) continue;
    if (blocks.isNotEmpty && blocks.last.$1 == text) {
      blocks.last = (text, blocks.last.$2 + 1);
    } else {
      blocks.add((text, 1));
    }
  }
  for (final (block, n) in blocks) {
    if (out.isNotEmpty) out.writeln();
    out.writeln(block);
    // The same again: said once, not printed twice.
    if (n > 1) out.writeln('{repeat: ${n}x}');
  }
  return out.toString().trim();
}

/// One stretch with its heading: "Refrain", "Strophe 2" or just "2.".
String _blockText(_Sheet sheet, _Block block, Part? tabPart,
    {required bool sung}) {
  final label = block.section.label;
  final verse = block.verse;
  final name = [
    ?label,
    if (verse != null)
      label == null || RegExp(r'\d').hasMatch(label) ? '$verse.' : '$verse',
  ].join(' ');
  if (tabPart != null &&
      !(sung && block.sung) &&
      block.bars.any((b) => _hasNotes(tabPart, b, b + 1))) {
    return _tabForBars(tabPart, block.bars,
        label: name.isEmpty ? null : name);
  }
  final lines = sheet.lines(block);
  if (lines.isEmpty) return '';
  final kind = switch (block.section.kind) {
    'chorus' => 'chorus',
    'bridge' => 'bridge',
    // The part everyone sings the same words to, between the verses.
    null when block.refrain => 'chorus',
    _ => 'verse',
  };
  if (name.isEmpty && kind == 'verse') return lines.join('\n');
  return '{start_of_$kind${name.isEmpty ? '' : ': $name'}}\n'
      '${lines.join('\n')}\n{end_of_$kind}';
}

/// Renders a single fretted [partId] as a labelled ChordPro tab block, or null
/// if the part isn't fretted / has no fret data.
String? songScorePartToTab(SongScore score, String partId) {
  final part = score.partById(partId);
  if (part == null || !part.isFretted) return null;
  if (!_hasNotes(part, 0, part.measures.length)) return null;
  return _tabForBars(part, [for (final m in part.measures) m.index],
      label: part.name);
}

// ── header ────────────────────────────────────────────────────────────────────

void _writeHeader(StringBuffer out, SongScore score) {
  final w = score.work;
  void add(String key, String? value) {
    if (value != null && value.trim().isNotEmpty) out.writeln('{$key: ${value.trim()}}');
  }

  add('title', w.title);
  add('artist', w.composer);
  add('composer', w.composer);
  add('lyricist', w.lyricist);

  final key = score.global.keySignatures.isEmpty
      ? null
      : _keyName(score.global.keySignatures.first);
  add('key', key);

  final tempo = score.global.tempoMap.isEmpty
      ? null
      : score.global.tempoMap.first.bpm.round().toString();
  add('tempo', tempo);
}

// ── chords and text in lines ──────────────────────────────────────────────────

/// A stretch of bars with the verse that is sung to it.
typedef _Block = ({
  List<int> bars,
  _Range section,
  /// Printed before the text when the bars have several verses.
  int? verse,
  /// The verse to read.
  int text,
  bool sung,
  bool refrain,
});

class _Syllable {
  _Syllable(this.at, this.length, this.text, this.wordEnds);
  final double at;
  double length;
  final String text;
  final bool wordEnds;
}

/// Reads the text of one part and the chords of the score along the bars.
class _Sheet {
  _Sheet(this.score, this.part) {
    if (part case final p?) {
      for (final m in p.measures) {
        _verses[m.index] = {
          for (final v in m.voices)
            for (final e in v.events)
              for (final l in e.lyrics)
                if (l.text.trim().isNotEmpty) l.verse,
        };
      }
    }
  }

  final SongScore score;
  final Part? part;
  final Map<int, Set<int>> _verses = {};

  Set<int> _versesIn(int start, int end) => {
        for (var b = start; b < end; b++) ...?_verses[b],
      };

  /// The stretches in the order they are sung. Verses printed under each other
  /// follow one after the other: by the repeats of the score, and where there
  /// are more verses than repeats the whole song starts again.
  List<_Block> blocks(List<_Range> sections) {
    final order = playingOrder(score);
    // Cut at sections, and where a text under several verses turns into one
    // with a single verse: there the refrain begins.
    final cuts = {for (final s in sections) s.start};
    for (var b = 1; b < barCount(score); b++) {
      final before = _verses[b - 1] ?? const {};
      final now = _verses[b] ?? const {};
      if (now.isEmpty || before.isEmpty) continue;
      if ((before.length > 1) != (now.length > 1)) cuts.add(b);
    }
    final pieces = <PlayedRange>[
      for (final r in order)
        for (final p in _cut(r, cuts)) p,
    ];
    if (pieces.isEmpty) return const [];
    _Range sectionOf(int bar) =>
        sections.lastWhere((s) => s.start <= bar, orElse: () => sections.first);

    final passes = pieces.fold(0, (m, p) => p.pass > m ? p.pass : m) + 1;
    final written = {for (final v in _verses.values) ...v};
    final last = written.isEmpty ? 1 : written.reduce((a, b) => a > b ? a : b);

    final several = _verses.values.any((v) => v.length > 1);
    final out = <_Block>[];
    final done = <int>{};
    for (var round = 0; round * passes < last || round == 0; round++) {
      final these = <_Block>[];
      var fresh = round == 0;
      for (final p in pieces) {
        final there = _versesIn(p.start, p.end);
        final wanted = round * passes + p.pass + 1;
        // Verses are only counted by passes where the bars are repeated.
        final verse = there.contains(wanted)
            ? wanted
            : there.isEmpty
                ? 1
                : there.length == 1
                    ? there.first
                    : there.contains(round + 1)
                        ? round + 1
                        : null;
        if (verse == null) continue;
        if (there.length > 1 && done.add(verse)) fresh = true;
        final section = sectionOf(p.start);
        final numbered = there.length > 1;
        final bars = [for (var b = p.start; b < p.end; b++) b];
        // Brackets do not tear a verse apart: it goes on in the next bars.
        if (these.lastOrNull case final last?
            when last.section == section &&
                last.sung &&
                there.isNotEmpty &&
                last.text == verse &&
                (last.verse != null) == numbered &&
                last.bars.last < p.start) {
          last.bars.addAll(bars);
          continue;
        }
        these.add((
          bars: bars,
          section: section,
          verse: numbered ? verse : null,
          text: verse,
          sung: there.isNotEmpty,
          refrain: !numbered && there.isNotEmpty && several,
        ));
      }
      if (!fresh) break;
      out.addAll(these);
    }
    return out;
  }

  static List<PlayedRange> _cut(PlayedRange r, Set<int> cuts) {
    final at = [
      r.start,
      for (final c in cuts.toList()..sort())
        if (c > r.start && c < r.end) c,
      r.end,
    ];
    return [
      for (var i = 0; i + 1 < at.length; i++)
        (start: at[i], end: at[i + 1], pass: r.pass),
    ];
  }

  /// The lines of [block] with chords in brackets.
  List<String> lines(_Block block) {
    final chords = <(double, String)>[];
    final sung = <_Syllable>[];
    final bars = <double>[];
    var at = 0.0;
    for (final b in block.bars) {
      bars.add(at);
      for (final h in barHarmonies(score, b)) {
        final label = harmonyLabel(h);
        chords.add((at + h.beat, label));
      }
      final m = part == null ? null : measureAt(part!, b);
      if (m != null) _read(m, block.text, at, barLength(score, b), sung);
      at += playedLength(score, b);
    }
    bars.add(at);
    if (sung.isEmpty) {
      // Chords alone: four bars to a line.
      final out = <String>[];
      final line = <String>[];
      var n = 0;
      for (var i = 0; i + 1 < bars.length; i++) {
        line.addAll([
          for (final c in chords)
            if (c.$1 >= bars[i] - 1e-6 && c.$1 < bars[i + 1] - 1e-6)
              '[${c.$2}]',
        ]);
        if (++n == 4 || i + 2 == bars.length) {
          if (line.isNotEmpty) out.add(line.join(' '));
          line.clear();
          n = 0;
        }
      }
      return out;
    }

    final ends = _breaks(sung, at);
    final out = <String>[];
    final buf = StringBuffer();
    var next = 0;
    for (final (i, s) in sung.indexed) {
      // Chords before the first word, or in bars without text.
      while (next < chords.length && chords[next].$1 < s.at - 1e-6) {
        buf.write('[${chords[next++].$2}] ');
      }
      while (next < chords.length && chords[next].$1 <= s.at + 1e-6) {
        buf.write('[${chords[next++].$2}]');
      }
      buf.write(s.text);
      // Chords while the syllable is held.
      final last = i + 1 == sung.length;
      final until = last ? double.infinity : sung[i + 1].at;
      var held = false;
      while (next < chords.length &&
          chords[next].$1 < until - 1e-6 &&
          (last || ends.contains(i) || !s.wordEnds ||
              chords[next].$1 < s.at + s.length + 1e-6)) {
        if (s.wordEnds) buf.write(' ');
        buf.write('[${chords[next++].$2}]');
        if (!s.wordEnds) buf.write('-');
        held = true;
      }
      if (s.wordEnds || held && last) buf.write(' ');
      if (ends.contains(i)) {
        out.add(buf.toString().trimRight());
        buf.clear();
      }
    }
    return out;
  }

  /// After which syllables a line ends: where people breathe (rests, long
  /// notes, punctuation), so that lines are neither short nor long.
  static Set<int> _breaks(List<_Syllable> sung, double end) {
    final usual = _median([for (final s in sung) s.length]);
    final width = [0];
    for (final s in sung) {
      width.add(width.last + s.text.length + (s.wordEnds ? 1 : 0));
    }
    double stop(int i) {
      final s = sung[i];
      if (i + 1 == sung.length) return 0;
      final gap = sung[i + 1].at - s.at - s.length;
      final after = sung[i + 1].text;
      return 5 -
          (RegExp('[.!?;:]["\u201c\u201d\u00bb\u00ab)]*\$').hasMatch(s.text) ? 4 : 0) -
          (RegExp('[,\u2013\u2014]["\u201c\u201d\u00bb\u00ab)]*\$').hasMatch(s.text) ? 3 : 0) -
          (gap >= 0.99 ? 4 : gap >= 0.24 ? 2 : 0) -
          (s.length >= usual * 1.9 ? 1.5 : 0) -
          (after != after.toLowerCase() ? 0.5 : 0);
    }

    final cost = List<double>.filled(sung.length + 1, double.infinity)..[0] = 0;
    final from = List<int>.filled(sung.length + 1, 0);
    for (var to = 1; to <= sung.length; to++) {
      if (!sung[to - 1].wordEnds && to != sung.length) continue;
      final quality = stop(to - 1);
      for (var i = to - 1; i >= 0; i--) {
        final chars = width[to] - width[i];
        if (chars > 60 && i < to - 1) break;
        if (cost[i].isInfinite) continue;
        final off = (chars - 32) / 9;
        final c = cost[i] + off * off + quality;
        if (c < cost[to]) {
          cost[to] = c;
          from[to] = i;
        }
      }
    }
    final ends = <int>{};
    for (var i = sung.length; i > 0; i = from[i]) {
      ends.add(i - 1);
    }
    return ends;
  }

  /// The syllables of [verse] in one bar; held notes make the last longer.
  void _read(Measure m, int verse, double at, double bar, List<_Syllable> out) {
    Voice? voice;
    for (final v in m.voices) {
      if (v.events.any((e) => e.lyrics.any((l) => l.verse == verse))) {
        voice = v;
        break;
      }
    }
    voice ??= m.voices.firstOrNull;
    if (voice == null) return;
    final lengths = eventLengths(voice, bar);
    var now = at;
    for (final (i, e) in voice.events.indexed) {
      final l = e.lyrics.where((l) => l.verse == verse).firstOrNull;
      if (l != null && l.text.trim().isNotEmpty) {
        out.add(_Syllable(now, lengths[i],
            l.text.trim().replaceAll('\u203f', ' '),
            l.syllabic != 'begin' && l.syllabic != 'middle'));
      } else if (!e.isRest &&
          out.isNotEmpty &&
          (out.last.at + out.last.length - now).abs() < 1e-6) {
        out.last.length += lengths[i];
      }
      now += lengths[i];
    }
  }

  static double _median(List<double> values) {
    final sorted = [...values]..sort();
    return sorted[sorted.length ~/ 2];
  }
}

// ── tab rendering ─────────────────────────────────────────────────────────────

/// Renders the [bars] of [part] as a ChordPro tab block.
String _tabForBars(Part part, List<int> bars, {String? label}) {
  final stringCount =
      part.fretted?.stringCount ?? _maxString(part);
  if (stringCount <= 0) return '';

  // One column per fret-bearing event, in order across the range.
  final columns = <List<int?>>[];
  for (final m in bars) {
    final measure = measureAt(part, m);
    if (measure == null) continue;
    for (final voice in measure.voices) {
      for (final e in voice.events) {
        if (e.fretting.isEmpty) continue;
        final col = List<int?>.filled(stringCount, null);
        for (final f in e.fretting) {
          final idx = f.string - 1; // string 1 = top row (highest)
          if (idx >= 0 && idx < stringCount) col[idx] = f.fret;
        }
        columns.add(col);
      }
    }
  }
  if (columns.isEmpty) return '';

  final labels = _stringLabels(part, stringCount);
  final rows = [
    for (var s = 0; s < stringCount; s++)
      [for (final col in columns) col[s]],
  ];
  return wrapTabChordPro(renderTab(stringLabels: labels, rows: rows), label: label);
}

/// String-name labels (top→bottom = highest→lowest) from the tuning, e.g.
/// `["E","B","G","D","A","E"]`; falls back to numbers without a tuning.
List<String> _stringLabels(Part part, int stringCount) {
  final tuning = part.fretted?.tuning ?? const [];
  if (tuning.length == stringCount) {
    return [for (final midi in tuning) _noteName(midi)];
  }
  return [for (var s = 1; s <= stringCount; s++) '$s'];
}

const _sharpNames = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
String _noteName(int midi) => _sharpNames[((midi % 12) + 12) % 12];

// ── selection helpers ─────────────────────────────────────────────────────────

Part? _firstWithLyrics(List<Part> parts) {
  for (final p in parts) {
    if (_hasLyrics(p, 0, p.measures.length)) return p;
  }
  return null;
}

Part? _firstFretted(List<Part> parts) {
  for (final p in parts) {
    if (p.isFretted) return p;
  }
  return null;
}

bool _hasLyrics(Part part, int start, int end) {
  for (var i = start; i < end; i++) {
    final m = measureAt(part, i);
    if (m == null) continue;
    for (final v in m.voices) {
      for (final e in v.events) {
        if (e.lyrics.any((l) => l.text.trim().isNotEmpty)) return true;
      }
    }
  }
  return false;
}

bool _hasNotes(Part part, int start, int end) {
  for (var i = start; i < end; i++) {
    final m = measureAt(part, i);
    if (m == null) continue;
    for (final v in m.voices) {
      if (v.events.any((e) => e.fretting.isNotEmpty || e.pitches.isNotEmpty)) {
        return true;
      }
    }
  }
  return false;
}

int _maxString(Part part) => part.measures
    .expand((m) => m.voices)
    .expand((v) => v.events)
    .expand((e) => e.fretting)
    .fold(0, (most, f) => f.string > most ? f.string : most);

/// A half-open measure range with the section label that opened it.
class _Range {
  _Range(this.start, this.end, this.label, this.kind);
  final int start;
  final int end;
  final String? label;

  /// Null where the score has no mark.
  final String? kind;
}

List<_Range> _sectionRanges(List<ScoreSection> sections, int measureCount) {
  if (measureCount == 0) return const [];
  if (sections.isEmpty) return [_Range(0, measureCount, null, null)];

  final sorted = [...sections]..sort((a, b) => a.measureIndex.compareTo(b.measureIndex));
  final ranges = <_Range>[];
  // Content before the first section (if any).
  if (sorted.first.measureIndex > 0) {
    ranges.add(_Range(0, sorted.first.measureIndex, null, null));
  }
  for (var i = 0; i < sorted.length; i++) {
    final start = sorted[i].measureIndex;
    final end = i + 1 < sorted.length ? sorted[i + 1].measureIndex : measureCount;
    if (end > start) {
      ranges.add(_Range(start, end, sorted[i].label ?? sorted[i].kind,
          sorted[i].kind));
    }
  }
  return ranges;
}

// ── key / chord-kind naming ────────────────────────────────────────────────────

const _fifthsMajor = {
  -7: 'Cb', -6: 'Gb', -5: 'Db', -4: 'Ab', -3: 'Eb', -2: 'Bb', -1: 'F',
  0: 'C', 1: 'G', 2: 'D', 3: 'A', 4: 'E', 5: 'B', 6: 'F#', 7: 'C#',
};
const _fifthsMinor = {
  -7: 'Abm', -6: 'Ebm', -5: 'Bbm', -4: 'Fm', -3: 'Cm', -2: 'Gm', -1: 'Dm',
  0: 'Am', 1: 'Em', 2: 'Bm', 3: 'F#m', 4: 'C#m', 5: 'G#m', 6: 'D#m', 7: 'A#m',
};

/// The key with [fifths] sharps, or flats below zero.
String? keyOfSignature(int fifths, {bool minor = false}) =>
    (minor ? _fifthsMinor : _fifthsMajor)[fifths];

String? _keyName(KeySignatureChange k) {
  final minor = k.mode?.toLowerCase() == 'minor';
  return keyOfSignature(k.fifths, minor: minor);
}
