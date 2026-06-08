/// Derived projections of a [SongScore] (§5A): turn the one canonical model into
/// the views the UI shows. Pure and dependency-free so the projections are
/// unit-testable; the widgets render the resulting ChordPro with the existing
/// engine.
///
/// `songScoreToChordPro` is the **chord/lyric view**: header directives, chords
/// over lyrics, section labels — and, per the §5A "inline tab passages" goal, an
/// instrumental section (a solo: notes but no lyrics) is rendered as a real
/// `{start_of_tab}` block at that spot instead of an empty chord line.
///
/// `songScorePartToTab` renders a single fretted part as a tab block (the basis
/// of the dedicated tab / Guitar-Pro view).
///
/// Scope: chord+syllable alignment is at beat granularity within a measure.
/// Full engraving lives in the notation (Verovio) view, not here.
library;

import 'chord.dart';
import 'song_score.dart';
import 'tab.dart';

/// Projects [score] to a ChordPro chord/lyric sheet.
///
/// [visibleParts] (part ids) optionally restricts which parts contribute; null =
/// all. When [includeTab] is set, instrumental sections of fretted parts render
/// as tab blocks.
String songScoreToChordPro(
  SongScore score, {
  Set<String>? visibleParts,
  bool includeTab = true,
}) {
  bool visible(Part p) => visibleParts == null || visibleParts.contains(p.id);
  final parts = score.parts.where(visible).toList();

  final out = StringBuffer();
  _writeHeader(out, score);

  final lyricPart = _firstWithLyrics(parts);
  final harmonyPart = _firstWithHarmony(parts);
  final tabPart = includeTab ? _firstFretted(parts) : null;
  final measureCount = parts.fold<int>(
      0, (m, p) => p.measures.length > m ? p.measures.length : m);

  // Slice the song into [start, end) ranges by global section (or one range).
  for (final range in _sectionRanges(score.global.sections, measureCount)) {
    if (out.isNotEmpty) out.writeln();
    if (range.label != null) out.writeln('{comment: ${range.label}}');

    final instrumental = lyricPart == null ||
        !_hasLyrics(lyricPart, range.start, range.end);

    if (instrumental && tabPart != null && _hasNotes(tabPart, range.start, range.end)) {
      out.writeln(_tabForRange(tabPart, range.start, range.end));
      continue;
    }

    for (var m = range.start; m < range.end; m++) {
      final line = _chordLyricLine(
        lyrics: lyricPart == null ? null : _measureAt(lyricPart, m),
        harmonyMeasure: harmonyPart == null ? null : _measureAt(harmonyPart, m),
      );
      if (line.isNotEmpty) out.writeln(line);
    }
  }

  return out.toString().trim();
}

/// Renders a single fretted [partId] as a labelled ChordPro tab block, or null
/// if the part isn't fretted / has no fret data.
String? songScorePartToTab(SongScore score, String partId) {
  final part = score.partById(partId);
  if (part == null || !part.isFretted) return null;
  if (!_hasNotes(part, 0, part.measures.length)) return null;
  return _tabForRange(part, 0, part.measures.length, label: part.name);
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

// ── chord + lyric line ──────────────────────────────────────────────────────────

/// Builds one ChordPro line for a measure: chords (from [harmonyMeasure]) placed
/// over syllables (from [lyrics]) by beat position.
String _chordLyricLine({Measure? lyrics, Measure? harmonyMeasure}) {
  final harmonies = [...?harmonyMeasure?.harmonies]..sort((a, b) => a.beat.compareTo(b.beat));
  final events = lyrics == null ? const <MusicEvent>[] : _primaryVoice(lyrics);

  final buf = StringBuffer();
  var nextChord = 0;

  void flushChordsUpTo(double beat) {
    while (nextChord < harmonies.length && harmonies[nextChord].beat <= beat + 1e-9) {
      buf.write('[${_chordLabel(harmonies[nextChord])}]');
      nextChord++;
    }
  }

  if (events.isEmpty) {
    // No lyrics: emit a bare chord line (chords separated by spaces).
    return harmonies.map((h) => '[${_chordLabel(h)}]').join(' ');
  }

  var beat = 0.0;
  for (final e in events) {
    flushChordsUpTo(beat);
    final text = e.lyrics.isEmpty ? '' : e.lyrics.first.text;
    if (text.isNotEmpty) {
      buf.write(text);
      final syl = e.lyrics.first.syllabic;
      if (syl != 'begin' && syl != 'middle') buf.write(' ');
    }
    beat += e.duration.quarterLength;
  }
  flushChordsUpTo(double.infinity);

  return buf.toString().trimRight();
}

String _chordLabel(Harmony h) {
  final suffix = h.text ?? _kindSuffix(h.kind);
  final slash = h.bass == null ? '' : '/${h.bass}';
  return '${h.root}$suffix$slash';
}

// ── tab rendering ─────────────────────────────────────────────────────────────

/// Renders [part]'s measures `[start, end)` as a ChordPro tab block.
String _tabForRange(Part part, int start, int end, {String? label}) {
  final stringCount =
      part.fretted?.stringCount ?? _maxString(part, start, end);
  if (stringCount <= 0) return '';

  // One column per fret-bearing event, in order across the range.
  final columns = <List<int?>>[];
  for (var m = start; m < end; m++) {
    final measure = _measureAt(part, m);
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

Part? _firstWithHarmony(List<Part> parts) {
  for (final p in parts) {
    if (p.measures.any((m) => m.harmonies.isNotEmpty)) return p;
  }
  return null;
}

Part? _firstFretted(List<Part> parts) {
  for (final p in parts) {
    if (p.isFretted) return p;
  }
  return null;
}

Measure? _measureAt(Part part, int index) {
  for (final m in part.measures) {
    if (m.index == index) return m;
  }
  return null;
}

List<MusicEvent> _primaryVoice(Measure m) =>
    m.voices.isEmpty ? const [] : m.voices.first.events;

bool _hasLyrics(Part part, int start, int end) {
  for (var i = start; i < end; i++) {
    final m = _measureAt(part, i);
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
    final m = _measureAt(part, i);
    if (m == null) continue;
    for (final v in m.voices) {
      if (v.events.any((e) => e.fretting.isNotEmpty || e.pitches.isNotEmpty)) {
        return true;
      }
    }
  }
  return false;
}

int _maxString(Part part, int start, int end) {
  var max = 0;
  for (var i = start; i < end; i++) {
    final m = _measureAt(part, i);
    if (m == null) continue;
    for (final v in m.voices) {
      for (final e in v.events) {
        for (final f in e.fretting) {
          if (f.string > max) max = f.string;
        }
      }
    }
  }
  return max;
}

/// A half-open measure range with the section label that opened it.
class _Range {
  _Range(this.start, this.end, this.label);
  final int start;
  final int end;
  final String? label;
}

List<_Range> _sectionRanges(List<ScoreSection> sections, int measureCount) {
  if (measureCount == 0) return const [];
  if (sections.isEmpty) return [_Range(0, measureCount, null)];

  final sorted = [...sections]..sort((a, b) => a.measureIndex.compareTo(b.measureIndex));
  final ranges = <_Range>[];
  // Content before the first section (if any).
  if (sorted.first.measureIndex > 0) {
    ranges.add(_Range(0, sorted.first.measureIndex, null));
  }
  for (var i = 0; i < sorted.length; i++) {
    final start = sorted[i].measureIndex;
    final end = i + 1 < sorted.length ? sorted[i + 1].measureIndex : measureCount;
    if (end > start) {
      ranges.add(_Range(start, end, sorted[i].label ?? sorted[i].kind));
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

String? _keyName(KeySignatureChange k) {
  final minor = k.mode?.toLowerCase() == 'minor';
  return (minor ? _fifthsMinor : _fifthsMajor)[k.fifths];
}

/// Maps a MusicXML/GP harmony `kind` to a chord-symbol suffix.
String _kindSuffix(String kind) {
  switch (kind) {
    case '':
    case 'major':
      return '';
    case 'minor':
      return 'm';
    case 'augmented':
      return 'aug';
    case 'diminished':
      return 'dim';
    case 'dominant':
      return '7';
    case 'major-seventh':
      return 'maj7';
    case 'minor-seventh':
      return 'm7';
    case 'diminished-seventh':
      return 'dim7';
    case 'half-diminished':
      return 'm7b5';
    case 'major-sixth':
      return '6';
    case 'minor-sixth':
      return 'm6';
    case 'dominant-ninth':
      return '9';
    case 'major-ninth':
      return 'maj9';
    case 'minor-ninth':
      return 'm9';
    case 'suspended-second':
      return 'sus2';
    case 'suspended-fourth':
      return 'sus4';
    case 'power':
      return '5';
    default:
      // Already a suffix (e.g. from another projection) or unknown — pass through
      // if it parses as a chord quality, else drop.
      return Chord.tryParse('C$kind') != null ? kind : '';
  }
}
