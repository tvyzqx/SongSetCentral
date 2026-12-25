/// Time in a [SongScore]: how long bars and notes last, in quarter notes, and
/// in which order the bars are played.
library;

import 'dart:math' as math;

import 'song_score.dart';

/// Length of bar [measureIndex] by its time signature.
double barLength(SongScore score, int measureIndex) {
  TimeSignatureChange? found;
  for (final t in score.global.timeSignatures) {
    if (t.measureIndex <= measureIndex) found = t;
  }
  if (found == null || found.beatType <= 0) return 4;
  return found.beats * 4 / found.beatType;
}

/// Length of each event of [voice]. Grace notes take no time, and a whole rest
/// that is alone in its bar lasts the bar, whatever the time signature.
List<double> eventLengths(Voice voice, double bar) {
  final events = voice.events;
  if (events.length == 1 &&
      events.first.isRest &&
      !events.first.hidden &&
      events.first.duration.base == 'whole' &&
      events.first.duration.dots == 0) {
    return [bar];
  }
  return [for (final e in events) e.grace ? 0 : e.duration.quarterLength];
}

double voiceLength(Voice voice, double bar) =>
    eventLengths(voice, bar).fold(0, (a, b) => a + b);

/// How long bar [measureIndex] really is: its notes, else its signature.
/// Upbeats and split bars are shorter than the signature says.
double playedLength(SongScore score, int measureIndex) {
  final bar = barLength(score, measureIndex);
  var longest = 0.0;
  for (final p in score.parts) {
    final m = measureAt(p, measureIndex);
    if (m == null) continue;
    for (final v in m.voices) {
      if (v.events.every((e) => e.isRest)) continue;
      longest = math.max(longest, voiceLength(v, bar));
    }
  }
  return longest > 0 ? longest : bar;
}

Measure? measureAt(Part part, int index) {
  // Bars are numbered from 0 without gaps, as a rule.
  if (index >= 0 &&
      index < part.measures.length &&
      part.measures[index].index == index) {
    return part.measures[index];
  }
  for (final m in part.measures) {
    if (m.index == index) return m;
  }
  return null;
}

int barCount(SongScore score) {
  var last = 0;
  for (final p in score.parts) {
    for (final m in p.measures) {
      last = math.max(last, m.index + 1);
    }
  }
  return last;
}

const _values = [
  ('breve', 8.0), ('whole', 4.0), ('half', 2.0), ('quarter', 1.0),
  ('eighth', 0.5), ('16th', 0.25), ('32nd', 0.125), ('64th', 0.0625), //
];

/// Note values that together last [quarters], the longest first.
List<NoteDuration> durationsFor(double quarters) {
  final out = <NoteDuration>[];
  var left = quarters;
  while (left > 0.03 && out.length < 12) {
    NoteDuration? next;
    for (final (base, length) in _values) {
      if (length * 1.5 <= left + 1e-6) {
        next = NoteDuration(base: base, dots: 1);
      } else if (length <= left + 1e-6) {
        next = NoteDuration(base: base);
      }
      if (next != null) break;
    }
    // A triplet value.
    if (next == null || out.isEmpty && !_plain(left)) {
      for (final (base, length) in _values) {
        if ((length * 2 / 3 - left).abs() < 0.01) {
          next = NoteDuration(
              base: base, tuplet: const Tuplet(actual: 3, normal: 2));
        }
      }
    }
    if (next == null) break;
    out.add(next);
    left -= next.quarterLength;
  }
  return out;
}

bool _plain(double q) => (q * 16 - (q * 16).round()).abs() < 1e-6;

/// The kind of section a mark such as "Refrain" or "Verse 2" stands for; null
/// for anything else.
String? sectionKindOf(String label) {
  final m = RegExp(
    r'^(intro|vorspiel|einleitung|verse|vers|strophe|pre-?chorus|chorus|refrain|'
    r'kehrvers|bridge|solo|interlude|zwischenspiel|outro|nachspiel|schluss|coda)'
    r'\s*\d*\s*[:.]?$',
    caseSensitive: false,
  ).firstMatch(label.trim());
  return switch (m?.group(1)?.toLowerCase()) {
    null => null,
    'intro' || 'vorspiel' || 'einleitung' => 'intro',
    'verse' || 'vers' || 'strophe' => 'verse',
    'chorus' || 'refrain' || 'kehrvers' => 'chorus',
    'bridge' => 'bridge',
    'solo' => 'solo',
    'interlude' || 'zwischenspiel' => 'interlude',
    'outro' || 'nachspiel' || 'schluss' || 'coda' => 'outro',
    _ => 'prechorus',
  };
}

/// Bars [start]–[end] (without [end]) played for the [pass]th time (from 0).
typedef PlayedRange = ({int start, int end, int pass});

/// The bars in the order they are played: repeats with their endings, D.C. and
/// D.S. up to Fine or over the Coda. Always comes to an end.
List<PlayedRange> playingOrder(SongScore score) {
  final count = barCount(score);
  if (count == 0) return const [];
  final by = <int, List<RepeatMarker>>{};
  for (final r in score.global.repeats) {
    by.putIfAbsent(r.measureIndex, () => []).add(r);
  }
  bool has(int bar, String kind) =>
      by[bar]?.any((r) => r.kind == kind) ?? false;

  // Which passes each bar under a bracket is for.
  final endings = <int, Set<int>>{};
  Set<int>? open;
  for (var b = 0; b < count; b++) {
    for (final r in by[b] ?? const <RepeatMarker>[]) {
      if (r.kind == 'endingStart') open = _numbers(r.text);
    }
    if (open != null) endings[b] = open;
    if (has(b, 'endingStop') || has(b, 'endingOpen')) open = null;
  }

  final order = <(int, int)>[];
  var from = 0; // where the present repeat begins
  var pass = 0;
  var jumped = false;
  var b = 0;
  while (b < count && order.length < 4000) {
    if (has(b, 'forward') && b != from) {
      from = b;
      pass = 0;
    }
    final only = endings[b];
    // After a jump the last ending is played.
    if (only != null &&
        !only.contains(pass + 1) &&
        !(jumped && pass == 0 && !_later(endings, b, only))) {
      b++;
      continue;
    }
    order.add((b, pass));
    if (jumped && has(b, 'fine')) break;
    if (jumped && has(b, 'tocoda')) {
      final coda = [
        for (var c = b + 1; c < count; c++)
          if (has(c, 'coda')) c,
      ].firstOrNull;
      if (coda != null) {
        b = coda;
        from = coda;
        pass = 0;
        continue;
      }
    }
    if (!jumped && has(b, 'backward')) {
      final mark = by[b]!.firstWhere((r) => r.kind == 'backward');
      final times = math.max(
          mark.times ?? 2, only == null ? 2 : only.reduce(math.max) + 1);
      if (pass + 1 < times) {
        pass++;
        b = from;
        continue;
      }
    }
    if (has(b, 'backward')) {
      from = b + 1;
      pass = 0;
    }
    if (!jumped && (has(b, 'dacapo') || has(b, 'dalsegno'))) {
      jumped = true;
      final to = has(b, 'dacapo')
          ? 0
          : [
              for (var c = b; c >= 0; c--)
                if (has(c, 'segno')) c,
            ].firstOrNull ??
              0;
      b = to;
      from = to;
      pass = 0;
      continue;
    }
    b++;
  }

  final ranges = <PlayedRange>[];
  for (final (bar, p) in order) {
    if (ranges.isNotEmpty &&
        ranges.last.end == bar &&
        ranges.last.pass == p) {
      ranges.last = (start: ranges.last.start, end: bar + 1, pass: p);
    } else {
      ranges.add((start: bar, end: bar + 1, pass: p));
    }
  }
  return ranges;
}

Set<int> _numbers(String? text) {
  final found = {
    for (final m in RegExp(r'\d+').allMatches(text ?? '')) int.parse(m[0]!),
  };
  return found.isEmpty ? {1} : found;
}

/// Whether another ending follows directly on the one [only] at [bar].
bool _later(Map<int, Set<int>> endings, int bar, Set<int> only) {
  var b = bar;
  while (identical(endings[b], only)) {
    b++;
  }
  return endings[b] != null;
}
