/// In which order the bars of a [SongScore] are sung, and with which verse.
/// Both the text and the notes that are written out follow it.
library;

import 'score_time.dart';
import 'song_score.dart';

/// Bars [start]–[end] (without [end]) with the section mark they begin with.
class SectionRange {
  const SectionRange(this.start, this.end, this.label, this.kind);

  final int start;
  final int end;
  final String? label;

  /// Null where the score has no mark.
  final String? kind;
}

List<SectionRange> sectionRanges(List<ScoreSection> sections, int bars) {
  if (bars == 0) return const [];
  if (sections.isEmpty) return [SectionRange(0, bars, null, null)];

  final sorted = [...sections]
    ..sort((a, b) => a.measureIndex.compareTo(b.measureIndex));
  final ranges = <SectionRange>[];
  // Content before the first section (if any).
  if (sorted.first.measureIndex > 0) {
    ranges.add(SectionRange(0, sorted.first.measureIndex, null, null));
  }
  for (var i = 0; i < sorted.length; i++) {
    final start = sorted[i].measureIndex;
    final end = i + 1 < sorted.length ? sorted[i + 1].measureIndex : bars;
    if (end > start) {
      ranges.add(SectionRange(start, end, sorted[i].label ?? sorted[i].kind,
          sorted[i].kind));
    }
  }
  return ranges;
}

/// A stretch of bars with the verse that is sung to it.
typedef SungBlock = ({
  List<int> bars,
  SectionRange section,

  /// Said before it when the bars have several verses.
  int? verse,

  /// The verse to read.
  int text,
  bool sung,
  bool refrain,
});

/// The verses printed under [m].
Set<int> versesOfBar(Measure m) => {
      for (final v in m.voices)
        for (final e in v.events)
          for (final l in e.lyrics)
            if (l.text.trim().isNotEmpty) l.verse,
    };

/// The verses printed under each bar of [parts].
Map<int, Set<int>> versesByBar(Iterable<Part> parts) {
  final found = <int, Set<int>>{};
  for (final p in parts) {
    for (final m in p.measures) {
      (found[m.index] ??= {}).addAll(versesOfBar(m));
    }
  }
  return found;
}

/// The stretches in the order they are sung. Verses printed under each other
/// follow one after the other: by the repeats of the score, and where there
/// are more verses than repeats the whole song starts again.
List<SungBlock> sungOrder(SongScore score, Map<int, Set<int>> verses) {
  final count = barCount(score);
  final sections = sectionRanges(score.global.sections, count);
  final order = playingOrder(score);
  // Cut at sections, where a text under several verses turns into one with a
  // single verse (there the refrain begins), and where the score jumps to.
  final cuts = {
    for (final s in sections) s.start,
    for (final r in order) r.start,
  };
  for (var b = 1; b < count; b++) {
    final before = verses[b - 1] ?? const {};
    final now = verses[b] ?? const {};
    if (now.isEmpty || before.isEmpty) continue;
    if ((before.length > 1) != (now.length > 1)) cuts.add(b);
  }
  // Each stretch with how often its bars came before, and how often they come
  // in all each time the song is played.
  final times = <int, int>{};
  final pieces = <({int start, int end, int nth})>[];
  for (final r in order) {
    for (final p in _cut(r, cuts)) {
      final nth = times[p.start] ?? 0;
      times[p.start] = nth + 1;
      pieces.add((start: p.start, end: p.end, nth: nth));
    }
  }
  if (pieces.isEmpty) return const [];
  SectionRange sectionOf(int bar) =>
      sections.lastWhere((s) => s.start <= bar, orElse: () => sections.first);

  final several = verses.values.any((v) => v.length > 1);
  final last = verses.values
      .expand((v) => v)
      .fold(1, (most, v) => v > most ? v : most)
      .clamp(1, 50);
  final out = <SungBlock>[];
  final done = <int>{};
  for (var round = 0; round < last; round++) {
    final these = <SungBlock>[];
    var fresh = round == 0;
    for (final p in pieces) {
      final there = {for (var b = p.start; b < p.end; b++) ...?verses[b]};
      final wanted = round * times[p.start]! + p.nth + 1;
      final int verse;
      if (there.contains(wanted)) {
        verse = wanted;
      } else if (there.isEmpty) {
        verse = 1;
      } else if (there.length == 1) {
        verse = there.first;
      } else {
        // Bars that begin with a later verse, as the first one has its own.
        final sorted = there.toList()..sort();
        if (sorted.first > 1 && wanted <= sorted.length) {
          verse = sorted[wanted - 1];
        } else if (round == 0) {
          verse = sorted.first;
        } else {
          continue; // no more verses here
        }
      }
      if (there.length > 1 && done.add(verse)) fresh = true;
      final section = sectionOf(p.start);
      final numbered = there.length > 1;
      final bars = [for (var b = p.start; b < p.end; b++) b];
      // Brackets do not tear a verse apart: it goes on in the next bars.
      if (these.lastOrNull case final open?
          when open.section == section &&
              open.sung &&
              there.isNotEmpty &&
              open.text == verse &&
              (open.verse != null) == numbered &&
              open.bars.last < p.start) {
        open.bars.addAll(bars);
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
    if (fresh) out.addAll(these);
  }
  return out;
}

List<PlayedRange> _cut(PlayedRange r, Set<int> cuts) {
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
