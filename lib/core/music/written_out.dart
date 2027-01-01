/// Notes without repeats: every verse with notes of its own, in the order they
/// are sung, for people who lose the line when several stand under the notes.
library;

import 'score_time.dart';
import 'song_score.dart';
import 'sung_order.dart';

/// [score] written out, and which bar of the original each of its bars is.
class WrittenOut {
  WrittenOut._(this.score, this.source);

  final SongScore score;

  /// Bar here → bar of the original, both from 0.
  final List<int> source;

  static final _made = Expando<WrittenOut>();

  /// Made once for each score.
  factory WrittenOut.of(SongScore score) => _made[score] ??= _write(score);

  /// Whether writing [score] out changes anything.
  static bool useful(SongScore score) =>
      score.global.repeats.any((r) => const {
            'backward', 'dacapo', 'dalsegno', //
          }.contains(r.kind)) ||
      versesByBar(score.parts).values.any((v) => v.length > 1);

  /// Where bar [original] is played: of several places the one nearest to bar
  /// [near] of these.
  int? nearest(int original, {int near = 0}) =>
      nearestBar(source, original, near: near);
}

/// The place in [source] where bar [original] stands, nearest to [near].
int? nearestBar(List<int> source, int original, {int near = 0}) {
  int? best;
  for (final (i, b) in source.indexed) {
    if (b != original) continue;
    // Of two that are as near, the later: music goes on.
    if (best == null || (i - near).abs() <= (best - near).abs()) best = i;
  }
  return best;
}

typedef _Bar = ({int source, int verse, String? label, bool begins});

WrittenOut _write(SongScore score) {
  final bars = <_Bar>[];
  final blocks = sungOrder(score, versesByBar(score.parts));
  // Which verses each part has in each stretch: a part may have its own text
  // once, where others have several.
  final own = <List<Set<int>>>[];
  for (final block in blocks) {
    final its = [
      for (final p in score.parts)
        {
          for (final b in block.bars)
            if (measureAt(p, b) case final m?) ...versesOfBar(m),
        },
    ];
    for (final (i, b) in block.bars.indexed) {
      bars.add((
        source: b,
        verse: block.text,
        label: i == 0 ? _label(block) : null,
        begins: i == 0,
      ));
      own.add(its);
    }
  }
  final source = [for (final b in bars) b.source];
  bool jumpTo(int k) => k > 0 && source[k] != source[k - 1] + 1;

  final parts = [
    for (final (pi, part) in score.parts.indexed)
      part.copyWith(
        measures: _joined([
          for (final (k, b) in bars.indexed)
            _bar(score, part, k, b, k == 0 ? null : source[k - 1], own[k][pi]),
        ], jumpTo),
      ),
  ];
  return WrittenOut._(
    score.copyWith(global: _global(score, bars, jumpTo), parts: parts),
    source,
  );
}

/// "Refrain", "Strophe 2" or just "2."; null where nothing begins.
String? _label(SungBlock block) {
  final begins = block.bars.first == block.section.start;
  final label = begins ? block.section.label : null;
  final verse = block.verse;
  if (verse == null) return label;
  if (label == null) return '$verse.';
  // "Verse 1" with three texts below it is verse 1, 2 and 3.
  final plain = block.section.kind == 'verse'
      ? label.replaceFirst(RegExp(r'\s*\d+\s*[.:]?$'), '').trim()
      : label;
  return plain.isEmpty || RegExp(r'\d').hasMatch(plain)
      ? '$plain $verse.'.trim()
      : '$plain $verse';
}

final _jumpWords = RegExp(
    r'^\W*(d\.?\s*[cs]\b|da capo|dal segno|(al\s+)?fine\b|(to|al)\s+coda|coda\b|segno\b)',
    caseSensitive: false);

/// Signs that lead somewhere else; written out there is nowhere to go.
bool _leads(Direction d) => switch (d.type) {
      'words' => _jumpWords.hasMatch(d.text ?? ''),
      'xml' => RegExp(r'^\s*<(segno|coda)\b')
          .hasMatch(d.params['xml']?.toString() ?? ''),
      _ => false,
    };

Measure _bar(SongScore score, Part part, int k, _Bar b, int? before,
    Set<int> verses) {
  final m = measureAt(part, b.source);
  if (m == null) return Measure(index: k);
  final verse = verses.contains(b.verse)
      ? b.verse
      : verses.length == 1
          ? verses.first
          : null;
  // What the label says now.
  final said = {
    for (final s in score.global.sections)
      if (s.measureIndex == b.source) s.label ?? s.kind,
  };
  return Measure(
    index: k,
    attributes: _attributes(part, m, before),
    voices: [
      for (final v in m.voices)
        v.copyWith(events: [
          for (final e in v.events)
            e.lyrics.isEmpty
                ? e
                : e.copyWith(lyrics: [
                    for (final l in e.lyrics)
                      if (l.verse == verse)
                        Lyric(
                            text: l.text,
                            syllabic: l.syllabic,
                            extend: l.extend),
                  ]),
        ]),
    ],
    directions: [
      for (final d in m.directions)
        if (!_leads(d) && !(d.type == 'words' && said.contains(d.text))) d,
    ],
    harmonies: m.harmonies,
    nativeExt: m.nativeExt,
  );
}

/// Clef and own key of [m] where they are others than in the bar [before] it;
/// that bar may now be one from elsewhere.
MeasureAttributes? _attributes(Part part, Measure m, int? before) {
  Clef? clefAt(int bar) {
    var found = part.clefs.firstOrNull;
    for (final o in part.measures) {
      if (o.index > bar) break;
      found = o.attributes?.clef ?? found;
    }
    return found;
  }

  MeasureAttributes? keyAt(int bar) {
    MeasureAttributes? found;
    for (final o in part.measures) {
      if (o.index > bar) break;
      if (o.attributes?.keyFifths != null) found = o.attributes;
    }
    return found;
  }

  if (before == m.index - 1) return m.attributes;
  final a = m.attributes;
  final clef = clefAt(m.index);
  final key = keyAt(m.index);
  final sameClef = before != null &&
      _sameClef(clef, clefAt(before));
  final sameKey =
      before != null && keyAt(before)?.keyFifths == key?.keyFifths;
  final next = MeasureAttributes(
    clef: sameClef ? null : clef,
    keyFifths: sameKey ? null : key?.keyFifths,
    keyMode: sameKey ? null : key?.keyMode,
    timeBeats: a?.timeBeats,
    timeBeatType: a?.timeBeatType,
    tempoBpm: a?.tempoBpm,
  );
  return next.isEmpty ? null : next;
}

bool _sameClef(Clef? a, Clef? b) =>
    a?.sign == b?.sign &&
    a?.line == b?.line &&
    (a?.octaveChange ?? 0) == (b?.octaveChange ?? 0);

/// Ties and slurs that led into another bar than the one that follows now are
/// taken off, others stay.
List<Measure> _joined(List<Measure> bars, bool Function(int) jumpTo) {
  final events = [
    for (final m in bars) [for (final v in m.voices) [...v.events]],
  ];
  // Voices belong together by their name.
  int? voiceIn(int k, String id) {
    final i = bars[k].voices.indexWhere((v) => v.id == id);
    return i < 0 || events[k][i].isEmpty ? null : i;
  }

  for (var k = 0; k < bars.length; k++) {
    final first = k == 0;
    if (!first && !jumpTo(k)) continue;
    final ids = {
      if (!first) for (final v in bars[k - 1].voices) v.id,
      for (final v in bars[k].voices) v.id,
    };
    for (final id in ids) {
      final at = voiceIn(k, id);
      final from = first ? null : voiceIn(k - 1, id);
      final last = from == null ? null : events[k - 1][from].last;
      final next = at == null ? null : events[k][at].first;
      final tied = last != null &&
          next != null &&
          last.tieStart &&
          next.tieStop &&
          last.pitches.any((p) => next.pitches
              .any((q) => p.midiNote != null && p.midiNote == q.midiNote));
      if (tied) continue;
      if (last != null && last.tieStart) {
        events[k - 1][from!].last = last.copyWith(tieStart: false);
      }
      if (next != null && next.tieStop) {
        events[k][at!].first = next.copyWith(tieStop: false);
      }
    }
  }

  final ids = {for (final m in bars) for (final v in m.voices) v.id};
  for (final id in ids) {
    // The slur that is open: where it begins, and whether a jump came since.
    (int, int, int)? open;
    var jumped = false;
    void drop() {
      final (k, v, i) = open!;
      events[k][v][i] = events[k][v][i].copyWith(slurStart: false);
      open = null;
    }

    for (var k = 0; k < bars.length; k++) {
      if (jumpTo(k)) {
        // Two jumps under one slur: it ends nowhere.
        if (open != null && jumped) drop();
        jumped = true;
      }
      final v = bars[k].voices.indexWhere((v) => v.id == id);
      if (v < 0) continue;
      for (var i = 0; i < events[k][v].length; i++) {
        final e = events[k][v][i];
        if (e.slurStop) {
          if (open == null && jumped) {
            events[k][v][i] = e.copyWith(slurStop: false);
          }
          open = null;
        }
        if (e.slurStart) {
          if (open != null && jumped) drop();
          open = (k, v, i);
          jumped = false;
        }
      }
    }
    if (open != null && jumped) drop();
  }

  return [
    for (final (k, m) in bars.indexed)
      m.copyWith(voices: [
        for (final (v, voice) in m.voices.indexed)
          voice.copyWith(events: events[k][v]),
      ]),
  ];
}

GlobalTimeline _global(
    SongScore score, List<_Bar> bars, bool Function(int) jumpTo) {
  final g = score.global;
  TimeSignatureChange? timeAt(int bar) =>
      g.timeSignatures.where((t) => t.measureIndex <= bar).lastOrNull;
  KeySignatureChange? keyAt(int bar) =>
      g.keySignatures.where((t) => t.measureIndex <= bar).lastOrNull;
  TempoChange? tempoBy(int bar, {required bool start}) => g.tempoMap
      .where((t) =>
          t.measureIndex < bar ||
          t.measureIndex == bar && (!start || t.beat <= 0))
      .lastOrNull;

  final tempo = <TempoChange>[];
  final times = <TimeSignatureChange>[];
  final keys = <KeySignatureChange>[];
  final sections = <ScoreSection>[];
  final repeats = <RepeatMarker>[];
  double? bpm;
  for (final (k, b) in bars.indexed) {
    final time = timeAt(b.source);
    if (time != null &&
        (times.lastOrNull?.beats != time.beats ||
            times.lastOrNull?.beatType != time.beatType)) {
      times.add(TimeSignatureChange(
          measureIndex: k, beats: time.beats, beatType: time.beatType));
    }
    final key = keyAt(b.source);
    if (key != null && keys.lastOrNull?.fifths != key.fifths) {
      keys.add(KeySignatureChange(
          measureIndex: k, fifths: key.fifths, mode: key.mode));
    }
    final now = tempoBy(b.source, start: true)?.bpm;
    if (now != null && now != bpm) {
      tempo.add(TempoChange(measureIndex: k, bpm: now));
      bpm = now;
    }
    for (final t in g.tempoMap) {
      if (t.measureIndex != b.source || t.beat <= 0) continue;
      tempo.add(TempoChange(measureIndex: k, beat: t.beat, bpm: t.bpm));
      bpm = t.bpm;
    }

    if (b.begins) {
      if (b.label case final label?) {
        final kind = g.sections
            .where((s) => s.measureIndex == b.source)
            .firstOrNull
            ?.kind;
        sections.add(ScoreSection(
            measureIndex: k, kind: kind ?? 'verse', label: label));
      }
    }
    // Where it goes on elsewhere a double line shows it; only the end is final.
    final style = g.repeats
        .where((r) => r.measureIndex == b.source && r.kind == 'barline')
        .firstOrNull
        ?.text;
    final end = k == bars.length - 1;
    final line = end
        ? 'light-heavy'
        : jumpTo(k + 1) || bars[k + 1].begins && style == 'light-heavy'
            ? 'light-light'
            : style == 'light-heavy' || style == 'heavy-light'
                ? null
                : style;
    if (line != null) {
      repeats.add(RepeatMarker(measureIndex: k, kind: 'barline', text: line));
    }
  }
  return GlobalTimeline(
    tempoMap: tempo,
    timeSignatures: times,
    keySignatures: keys,
    sections: sections,
    repeats: repeats,
    nativeExt: g.nativeExt,
  );
}
