/// Two parts on one staff: soprano and alto as they stand in a hymn book. What
/// both sing stands there once.
///
/// Where both have the same rhythm they become chords; elsewhere each keeps a
/// voice of its own, the higher one first. Bars joined by a tie are written the
/// same way, or the tie would lead into another voice.
library;

import 'dart:convert';

import 'auto_clef.dart';
import 'part_edit.dart';
import 'score_time.dart';
import 'song_score.dart';

/// Whether [part] can share a staff: one staff of plain notes.
bool canMerge(Part part) =>
    part.staffCount < 2 &&
    !part.isFretted &&
    part.clefs.every((c) => const {'G', 'F', 'C'}.contains(c.sign));

/// The parts that [part] can be put together with. Parts of instruments that
/// are written in different keys cannot share a staff.
List<Part> mergePartners(SongScore score, Part part) => !canMerge(part)
    ? const []
    : [
        for (final p in score.parts)
          if (p.id != part.id &&
              canMerge(p) &&
              p.transposeSemitones == part.transposeSemitones)
            p,
      ];

/// [score] with one part more, [name], that has the notes of [first] and
/// [second]; those stay as they are. It is shown only when it is chosen, as it
/// has nothing that is not there already.
SongScore mergeParts(SongScore score, String first, String second, String name) {
  final one = score.partById(first)!, two = score.partById(second)!;
  final (a, b) = _height(two) > _height(one) ? (two, one) : (one, two);
  final bars = [
    for (var i = 0; i < barCount(score); i++)
      _Bar(measureAt(a, i), measureAt(b, i), i, barLength(score, i)),
  ];
  _unmatchTies(bars);

  // Chords only where the bars tied to this one can be chords, too.
  final chords = [for (final bar in bars) bar.fits];
  for (var changed = true; changed;) {
    changed = false;
    for (var i = 1; i < bars.length; i++) {
      if (chords[i - 1] == chords[i] || !bars[i].tied) continue;
      chords[i - 1] = chords[i] = false;
      changed = true;
    }
  }

  final ids = {for (final p in score.parts) p.id};
  var n = score.parts.length + 1;
  while (ids.contains('P$n')) {
    n++;
  }
  final sameClefs = _clefs(a) == _clefs(b);
  var part = a.copyWith(
    id: 'P$n',
    name: freePartName(score, name),
    abbreviation: '',
    kind: one.kind == PartKind.voice || two.kind == PartKind.voice
        ? PartKind.voice
        : one.kind,
    defaultVisible: false,
    measures: [
      for (final (i, bar) in bars.indexed) bar.merged(chords: chords[i]),
    ],
  );
  if (!sameClefs) {
    part = autoClefs(score.copyWith(parts: [part])).parts.single;
  }
  final out = <Part>[];
  var left = 2;
  for (final p in score.parts) {
    out.add(p);
    if ((p.id == first || p.id == second) && --left == 0) out.add(part);
  }
  return score.copyWith(parts: [
    for (final (i, p) in out.indexed) p.copyWith(position: i),
  ]);
}

double _height(Part p) {
  var sum = 0, n = 0;
  for (final m in p.measures) {
    for (final v in m.voices) {
      for (final e in v.events) {
        for (final x in e.pitches) {
          sum += x.midiNote ?? 60;
          n++;
        }
      }
    }
  }
  return n == 0 ? 0 : sum / n;
}

String _clefs(Part p) => jsonEncode([
      for (final c in p.clefs) c.toJson(),
      for (final m in p.measures)
        if (m.attributes?.clef case final c?) [m.index, c.toJson()],
    ]);

/// One note, chord or rest, and when it begins.
class _At {
  _At(this.event, this.start, this.length);

  final MusicEvent event;
  final double start;
  final double length;

  /// The same as this one in the other part.
  _At? twin;

  late final Set<int?> notes = {for (final p in event.pitches) p.midiNote};

  bool sameAs(_At o) =>
      (start - o.start).abs() < 0.01 &&
      (length - o.length).abs() < 0.01 &&
      event.type == o.event.type &&
      event.grace == o.event.grace &&
      event.tieStart == o.event.tieStart &&
      event.tieStop == o.event.tieStop &&
      notes.length == o.notes.length &&
      notes.containsAll(o.notes);
}

class _Bar {
  _Bar(this.a, this.b, this.index, double length)
      : upper = _read(a, length),
        lower = _read(b, length) {
    final free = [for (final v in upper) ...v];
    for (final v in lower) {
      for (final e in v) {
        final i = free.indexWhere(e.sameAs);
        if (i < 0) continue;
        e.twin = free.removeAt(i)..twin = e;
      }
    }
  }

  final Measure? a;
  final Measure? b;
  final int index;
  final List<List<_At>> upper;
  final List<List<_At>> lower;

  static List<List<_At>> _read(Measure? m, double bar) => [
        for (final v in m?.voices ?? const <Voice>[])
          if (v.events.isNotEmpty)
            () {
              var at = 0.0;
              return [
                for (final (i, length) in eventLengths(v, bar).indexed)
                  () {
                    final e = _At(v.events[i], at, length);
                    at += length;
                    return e;
                  }(),
              ];
            }(),
      ];

  /// A note is held into this bar.
  bool get tied => [...upper, ...lower]
      .any((v) => v.any((e) => e.event.tieStop && e.start < 0.01));

  /// Both parts have the same rhythm, or only one has anything.
  bool get fits {
    if (upper.isEmpty || lower.isEmpty) return true;
    if (upper.length > 1 || lower.length > 1) return false;
    final x = upper.single, y = lower.single;
    if (x.length != y.length) return false;
    for (final (i, e) in x.indexed) {
      final o = y[i];
      if (e.event.type != o.event.type ||
          e.event.hidden != o.event.hidden ||
          e.event.grace != o.event.grace ||
          e.event.tieStart != o.event.tieStart ||
          e.event.tieStop != o.event.tieStop ||
          (e.length - o.length).abs() > 0.01) {
        return false;
      }
    }
    return true;
  }

  Measure merged({required bool chords}) {
    final from = a ?? b ?? Measure(index: index);
    String of(Direction d) => jsonEncode(d.toJson());
    final said = {for (final d in from.directions) of(d)};
    final beats = {for (final h in from.harmonies) h.beat};
    return from.copyWith(
      voices: _voices(chords),
      directions: [
        ...from.directions,
        if (a != null)
          for (final d in b?.directions ?? const <Direction>[])
            if (!said.contains(of(d))) d,
      ],
      harmonies: [
        ...from.harmonies,
        if (a != null)
          for (final h in b?.harmonies ?? const <Harmony>[])
            if (!beats.contains(h.beat)) h,
      ]..sort((x, y) => x.beat.compareTo(y.beat)),
    );
  }

  List<Voice> _voices(bool chords) {
    if (upper.isEmpty && lower.isEmpty) return const [Voice(events: [])];
    if (upper.isEmpty || lower.isEmpty) {
      return [
        for (final (i, v) in (upper.isEmpty ? lower : upper).indexed)
          Voice(id: '${i + 1}', events: [for (final e in v) e.event]),
      ];
    }
    if (chords) {
      return [
        Voice(id: '1', events: [
          for (final (i, e) in upper.single.indexed)
            _chord(e.event, lower.single[i].event),
        ]),
      ];
    }
    final sung = {
      for (final v in upper)
        for (final e in v)
          for (final l in e.event.lyrics) (l.verse, (e.start * 48).round()),
    };
    final below = [
      for (final v in lower)
        // All of it is there already.
        if (v.any((e) => e.twin == null))
          [
            for (final e in v)
              if (e.twin == null)
                // One text between the staves; where only this part sings, it
                // has its own.
                e.event.copyWith(lyrics: [
                  for (final l in e.event.lyrics)
                    if (!sung.contains((l.verse, (e.start * 48).round()))) l,
                ])
              else if (!e.event.grace)
                MusicEvent(
                    type: EventType.rest,
                    duration: e.event.duration,
                    hidden: true),
          ],
    ];
    return [
      for (final (i, events) in [
        for (final v in upper)
          [
            for (final e in v)
              e.twin == null ? e.event : _chord(e.event, e.twin!.event),
          ],
        ...below,
      ].indexed)
        Voice(id: '${i + 1}', events: events),
    ];
  }

  static MusicEvent _chord(MusicEvent x, MusicEvent y) {
    final there = {for (final p in x.pitches) p.midiNote};
    return x.copyWith(
      pitches: [
        ...x.pitches,
        for (final p in y.pitches)
          if (!there.contains(p.midiNote)) p,
      ]..sort((p, q) => (p.midiNote ?? 0).compareTo(q.midiNote ?? 0)),
      slurStart: x.slurStart || y.slurStart,
      slurStop: x.slurStop || y.slurStop,
      dynamics: x.dynamics ?? y.dynamics,
      articulations: {...x.articulations, ...y.articulations}.toList(),
      lyrics: [
        ...x.lyrics,
        for (final l in y.lyrics)
          if (x.lyrics.every((o) => o.verse != l.verse)) l,
      ],
    );
  }
}

/// A held note is the same only as a whole: else its tie would begin or end in
/// nothing.
void _unmatchTies(List<_Bar> bars) {
  final all = [
    for (final bar in bars)
      for (final v in bar.lower) ...v,
  ];
  void part(_At e) {
    e.twin?.twin = null;
    e.twin = null;
  }

  for (var changed = true; changed;) {
    changed = false;
    for (var i = 1; i < all.length; i++) {
      final x = all[i - 1], y = all[i];
      if (!x.event.tieStart || !y.event.tieStop) continue;
      if ((x.twin == null) == (y.twin == null)) continue;
      part(x);
      part(y);
      changed = true;
    }
  }
}
