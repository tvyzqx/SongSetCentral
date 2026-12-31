/// Tablature for notes that have none: where the melody lies on the strings,
/// and how the chords are gripped. Made for the view only; the notes of the
/// song, what is played and what is exported stay as they are.
library;

import 'dart:math' as math;

import 'chord.dart';
import 'guitar_chords.dart';
import 'harmony_text.dart';
import 'instrument_tuning.dart';
import 'midi_export.dart' show chordIntervals, pitchClassOf;
import 'musicxml_writer.dart' show hasFrets;
import 'score_time.dart';
import 'song_score.dart';

/// Whose strings the tablature shows.
enum TabInstrument {
  guitar(tuningGuitarStandard, Clef(sign: 'G', line: 2, octaveChange: -1)),
  bass(tuningBass, Clef(sign: 'F', line: 4, octaveChange: -1)),
  ukulele(tuningUkulele, Clef(sign: 'G', line: 2));

  const TabInstrument(this.tuning, this.clef);

  final InstrumentTuning tuning;
  final Clef clef;

  /// The open strings from the highest, as MusicXML counts them.
  List<int> get open => [for (final s in tuning.strings.reversed) s.midi];
}

/// What the person wants under the notes.
class TabLook {
  const TabLook({
    this.instrument = TabInstrument.guitar,
    this.melody = true,
    this.grips = true,
  });

  final TabInstrument instrument;
  final bool melody;
  final bool grips;

  TabLook copyWith({TabInstrument? instrument, bool? melody, bool? grips}) =>
      TabLook(
        instrument: instrument ?? this.instrument,
        melody: melody ?? this.melody,
        grips: grips ?? this.grips,
      );

  String encode() => [
        instrument.name,
        if (melody) 'melody',
        if (grips) 'grips',
      ].join(',');

  static TabLook decode(String? text) {
    final parts = text?.split(',');
    if (parts == null) return const TabLook();
    return TabLook(
      instrument: TabInstrument.values.asNameMap()[parts.first] ??
          TabInstrument.guitar,
      melody: parts.contains('melody'),
      grips: parts.contains('grips'),
    );
  }
}

/// The staves of tablature for one view.
class TabSheet {
  const TabSheet({this.parts = const {}, this.grips, this.octaves = 0});

  /// By the index of the part: the same bars and events with frets.
  final Map<int, Part> parts;

  /// The chords as gripped, a part of its own.
  final Part? grips;

  /// So many octaves the melody lies higher (or lower) than the notes, because
  /// the instrument does not reach it.
  final int octaves;
}

/// Whether tablature can be shown for [score] at all.
bool canTab(SongScore score) => score.parts.any((p) => hasFrets(p) || _tuneful(p));

bool _tuneful(Part p) => p.measures.any((m) => m.voices.any((v) => v.events
    .any((e) => e.pitches.isNotEmpty && e.nativeExt['unpitched'] != true)));

TabSheet tabSheet(
  SongScore score, {
  Set<String>? visible,
  TabLook look = const TabLook(),
  int capo = 0,
  String gripsName = '',
}) {
  final shown = [
    for (final (i, p) in score.parts.indexed)
      if (visible == null || visible.contains(p.id)) i,
  ];
  // What the file says is what the person who made it plays.
  final own = [for (final i in shown) if (hasFrets(score.parts[i])) i];
  if (own.isNotEmpty) {
    return TabSheet(parts: {for (final i in own) i: score.parts[i]});
  }
  // Nobody puts a capo on a bass.
  final at = look.instrument == TabInstrument.bass ? 0 : capo;
  final open = [for (final s in look.instrument.open) s + at];
  final info = FrettedInfo(
      tuning: open, stringCount: open.length, capo: at == 0 ? null : at);
  final tuneful = [for (final i in shown) if (_tuneful(score.parts[i])) i];
  final low = look.instrument == TabInstrument.bass;
  int? melody;
  if (look.melody && tuneful.isNotEmpty) {
    melody = low
        ? tuneful.reduce((a, b) =>
            _height(score.parts[b]) < _height(score.parts[a]) ? b : a)
        : tuneful.where((i) => _sung(score.parts[i])).firstOrNull ??
            tuneful.first;
  }
  final (:part, :octaves) = melody == null
      ? (part: null, octaves: 0)
      : _onStrings(score, score.parts[melody], open, info, low: low);
  return TabSheet(
    parts: {?melody: ?part},
    octaves: octaves,
    grips: look.grips && hasHarmonies(score)
        ? _grips(score, look.instrument, open, info, capo, gripsName)
        : null,
  );
}

bool _sung(Part p) => p.measures.any(
    (m) => m.voices.any((v) => v.events.any((e) => e.lyrics.isNotEmpty)));

double _height(Part p) {
  var sum = 0.0;
  var n = 0;
  for (final m in p.measures) {
    for (final v in m.voices) {
      for (final e in v.events) {
        for (final x in e.pitches) {
          sum += (x.midiNote ?? 60) + p.transposeSemitones;
          n++;
        }
      }
    }
  }
  return n == 0 ? double.infinity : sum / n;
}

// ---- The melody ----

typedef _Hold = List<({int pitch, FretPosition at})>;

const int _lastFret = 17;

({Part part, int octaves}) _onStrings(
    SongScore score, Part part, List<int> open, FrettedInfo info,
    {required bool low}) {
  // One voice: the upper one, or for a bass the lowest.
  int voiceOf(Measure m) {
    final there = [
      for (final (i, v) in m.voices.indexed)
        if (v.events.any((e) => e.pitches.isNotEmpty)) i,
    ];
    return there.isEmpty ? -1 : low ? there.last : there.first;
  }

  final notes = <(int, int), List<int>>{};
  final order = <(int, int)>[];
  final tied = <(int, int)>{};
  for (final (mi, m) in part.measures.indexed) {
    final vi = voiceOf(m);
    if (vi < 0) continue;
    for (final (ei, e) in m.voices[vi].events.indexed) {
      if (e.isRest || e.pitches.isEmpty) continue;
      notes[(mi, ei)] = [
        for (final p in e.pitches) (p.midiNote ?? 60) + part.transposeSemitones,
      ];
      order.add((mi, ei));
      if (e.tieStop) tied.add((mi, ei));
    }
  }
  final shift = _octave([for (final n in notes.values) ...n], open);

  // The way over the strings with the least work for the hand.
  final ways = <List<_Hold>>[];
  final costs = <List<double>>[];
  final from = <List<int>>[];
  for (final (i, at) in order.indexed) {
    final holds = _holds([for (final n in notes[at]!) n + shift * 12], open);
    if (holds.isEmpty) holds.add(const []);
    final cost = <double>[], back = <int>[];
    for (final h in holds) {
      final own = _effort(h) +
          // A string that is out of its order, as on a ukulele, is for chords.
          (h.length == 1 && _outOfOrder(open, h.single.at.string) ? 1.5 : 0);
      if (i == 0) {
        cost.add(own);
        back.add(0);
        continue;
      }
      var best = double.infinity, by = 0;
      for (final (k, before) in ways[i - 1].indexed) {
        final c = costs[i - 1][k] +
            // A held note stays where it is.
            (tied.contains(at) && !_same(before, h) ? 50 : 0) +
            _move(before, h);
        if (c < best) (best, by) = (c, k);
      }
      cost.add(best + own);
      back.add(by);
    }
    ways.add(holds);
    costs.add(cost);
    from.add(back);
  }
  final held = <(int, int), _Hold>{};
  if (order.isNotEmpty) {
    var k = 0;
    for (var j = 1; j < costs.last.length; j++) {
      if (costs.last[j] < costs.last[k]) k = j;
    }
    for (var i = order.length - 1; i >= 0; i--) {
      held[order[i]] = ways[i][k];
      k = from[i][k];
    }
  }

  return (
    octaves: shift,
    part: part.copyWith(
      fretted: info,
      transposeSemitones: 0,
      staffCount: 1,
      measures: [
        for (final (mi, m) in part.measures.indexed)
          m.copyWith(
            directions: const [],
            harmonies: const [],
            voices: [
              for (final (vi, v) in m.voices.indexed)
                v.copyWith(events: [
                  for (final (ei, e) in v.events.indexed)
                    if (vi == voiceOf(m) && held[(mi, ei)] != null)
                      e.copyWith(
                        pitches: [
                          for (final h in held[(mi, ei)]!) _pitch(h.pitch),
                        ],
                        fretting: [for (final h in held[(mi, ei)]!) h.at],
                      )
                    else
                      e.copyWith(fretting: const []),
                ]),
            ],
          ),
      ],
    ),
  );
}

/// How many octaves [notes] have to move to lie well on strings from [open].
int _octave(List<int> notes, List<int> open) {
  if (notes.isEmpty) return 0;
  final low = open.reduce(math.min), high = open.reduce(math.max);
  var best = 0;
  var least = double.infinity;
  for (final by in const [0, -1, 1, -2, 2, -3]) {
    var cost = by.abs() * 3.0;
    for (final n in notes) {
      final at = n + by * 12;
      if (at < low || at > high + _lastFret) {
        cost += 100 / notes.length;
      } else {
        cost += math.max(0, at - high - 5) / notes.length;
      }
    }
    if (cost < least - 1e-9) {
      least = cost;
      best = by;
    }
  }
  return best;
}

/// The ways to hold [notes] at once; the lowest are left out when there is no
/// other way.
List<_Hold> _holds(List<int> notes, List<int> open) {
  final sorted = [...notes]..sort((a, b) => b.compareTo(a));
  while (sorted.length > open.length) {
    sorted.removeLast();
  }
  while (sorted.isNotEmpty) {
    final out = <_Hold>[];
    void next(int i, _Hold held) {
      if (out.length >= 40) return;
      if (i == sorted.length) {
        out.add(held);
        return;
      }
      for (final (s, midi) in open.indexed) {
        final fret = sorted[i] - midi;
        if (fret < 0 ||
            fret > _lastFret ||
            held.any((h) => h.at.string == s + 1)) {
          continue;
        }
        final frets = [
          for (final h in held) if (h.at.fret > 0) h.at.fret,
          if (fret > 0) fret,
        ];
        if (frets.isNotEmpty &&
            frets.reduce(math.max) - frets.reduce(math.min) > 4) {
          continue;
        }
        next(i + 1, [
          ...held,
          (pitch: sorted[i], at: FretPosition(string: s + 1, fret: fret)),
        ]);
      }
    }

    next(0, const []);
    if (out.isNotEmpty) return out;
    sorted.removeLast();
  }
  return [];
}

bool _outOfOrder(List<int> open, int string) =>
    string > 1 && open[string - 1] > open[string - 2];

double _effort(_Hold h) {
  var cost = 0.0;
  for (final x in h) {
    // Near the open strings, where beginners play.
    cost += x.at.fret * 0.15 + math.max(0, x.at.fret - 4) * 0.4;
  }
  return cost;
}

/// Where the hand is; open strings leave it where it was.
double? _hand(_Hold h) {
  final frets = [for (final x in h) if (x.at.fret > 0) x.at.fret];
  return frets.isEmpty ? null : frets.reduce(math.min).toDouble();
}

double _move(_Hold a, _Hold b) {
  final from = _hand(a), to = _hand(b);
  final far = from == null || to == null ? 0.0 : (from - to).abs();
  final strings = a.isEmpty || b.isEmpty
      ? 0
      : (a.first.at.string - b.first.at.string).abs();
  return far * 0.2 + math.max(0, far - 3) + strings * 0.1;
}

bool _same(_Hold a, _Hold b) =>
    a.length == b.length &&
    a.indexed.every((e) =>
        e.$2.at.string == b[e.$1].at.string && e.$2.at.fret == b[e.$1].at.fret);

const _sharps = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
const _flats = ['C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B'];

Pitch _pitch(int midi, {bool flats = false}) {
  final name = (flats ? _flats : _sharps)[midi % 12];
  return Pitch(
    step: name[0],
    alter: name.length == 1 ? 0 : flats ? -1 : 1,
    octave: midi ~/ 12 - 1,
  );
}

// ---- The chords ----

Part _grips(SongScore score, TabInstrument instrument, List<int> open,
    FrettedInfo info, int capo, String name) {
  var fifths = 0;
  Harmony? last;
  return Part(
    id: 'grips',
    name: name,
    clefs: [instrument.clef],
    fretted: info,
    measures: [
      for (var i = 0; i < barCount(score); i++)
        () {
          for (final k in score.global.keySignatures) {
            if (k.measureIndex <= i) fifths = k.fifths;
          }
          final length = playedLength(score, i);
          final chords = [
            for (final h in barHarmonies(score, i)) if (h.beat < length - 0.03) h,
          ];
          final events = <MusicEvent>[];
          void rest(double beats) {
            for (final d in durationsFor(beats)) {
              events.add(MusicEvent(
                  type: EventType.rest, duration: d, hidden: true));
            }
          }

          if (chords.isEmpty) {
            rest(length);
          } else if (chords.first.beat > 0) {
            rest(chords.first.beat);
          }
          for (final (k, h) in chords.indexed) {
            final to = k + 1 < chords.length ? chords[k + 1].beat : length;
            // The same chord once more is not gripped anew.
            final again = last != null && harmonyLabel(last!) == harmonyLabel(h);
            last = h;
            final frets = again
                ? null
                : instrument == TabInstrument.bass
                    ? _root(h, open)
                    : gripOf(harmonyLabel(moveHarmony(h, -capo)), instrument);
            if (frets == null) {
              rest(to - h.beat);
              continue;
            }
            // Counted from the highest string, written from the lowest note.
            final held = [
              for (final (s, f) in frets.indexed)
                if (f != null) (string: s + 1, fret: f, midi: open[s] + f),
            ]..sort((a, b) => a.midi.compareTo(b.midi));
            final flats = fifths < 0 || h.root.contains('b');
            for (final (n, d) in durationsFor(to - h.beat).indexed) {
              events.add(n > 0
                  ? MusicEvent(type: EventType.rest, duration: d, hidden: true)
                  : MusicEvent(
                      duration: d,
                      pitches: [
                        for (final x in held) _pitch(x.midi, flats: flats),
                      ],
                      fretting: [
                        for (final x in held)
                          FretPosition(string: x.string, fret: x.fret),
                      ],
                    ));
            }
          }
          return Measure(index: i, voices: [Voice(events: events)]);
        }(),
    ],
  );
}

/// The root (or the bass that is asked for) on the lowest strings.
List<int?>? _root(Harmony h, List<int> open) {
  final pc = pitchClassOf(h.bass ?? h.root);
  if (pc == null) return null;
  int? string, fret;
  for (final (s, midi) in open.indexed) {
    final f = (pc - midi) % 12;
    // The lowest string where the hand need not go far.
    if (f <= 4 || fret == null || f < fret) (string, fret) = (s, f);
  }
  return [for (var s = 0; s < open.length; s++) s == string ? fret : null];
}

final Map<(String, TabInstrument), List<int?>?> _known = {};

/// The frets for [symbol] from the highest string on, null = not played: the
/// grips shown elsewhere in the app, else the easiest that has all its notes.
List<int?>? gripOf(String symbol, TabInstrument instrument) =>
    _known.putIfAbsent((symbol, instrument), () {
      final chord = Chord.tryParse(symbol);
      final root = chord == null ? null : pitchClassOf(chord.root);
      if (chord == null || root == null) return null;
      if (instrument == TabInstrument.guitar) {
        final shape = guitarChordShape('${chord.root}${chord.quality}');
        if (shape != null) {
          return [
            for (final f in shape.frets.split(' ').reversed)
              switch (int.parse(f)) {
                -1 => null,
                0 => 0,
                final n => n + shape.baseFret - 1,
              },
          ];
        }
      }
      return _search(root, chordIntervals(chord.quality), instrument.open);
    });

List<int?>? _search(int root, List<int> intervals, List<int> open) {
  final tones = {for (final i in intervals) (root + i) % 12};
  // With many tones the fifth may be left out.
  final needed = {...tones};
  if (tones.length > 3) needed.remove((root + 7) % 12);
  List<int?>? best;
  var least = double.infinity;
  final frets = List<int?>.filled(open.length, null);
  void look(int s) {
    if (s < 0) {
      final played = [for (final f in frets) ?f];
      final there = {
        for (final (i, f) in frets.indexed)
          if (f != null) (open[i] + f) % 12,
      };
      if (!there.containsAll(needed)) return;
      final pressed = [for (final f in played) if (f > 0) f];
      final low = pressed.isEmpty ? 0 : pressed.reduce(math.min);
      final high = pressed.isEmpty ? 0 : pressed.reduce(math.max);
      if (high - low > 3) return;
      // One finger lies across the lowest fret, unless a string is open.
      final flat = pressed.where((f) => f == low).length;
      final fingers = pressed.length - (played.contains(0) ? 0 : math.max(0, flat - 1));
      if (fingers > 4) return;
      final cost = high * 1.0 +
          fingers * 0.8 +
          (high - low) * 0.5 +
          (open.length - played.length) * 1.5 +
          pressed.fold(0, (a, b) => a + b) * 0.05;
      if (cost < least) {
        least = cost;
        best = [...frets];
      }
      return;
    }
    // From the lowest string; only the lowest may be left out, and the first
    // that sounds on six strings is the root.
    final begun = frets.skip(s + 1).any((f) => f != null);
    if (!begun && open.length > 4 && s > 2) {
      frets[s] = null;
      look(s - 1);
    }
    for (var f = 0; f <= 7; f++) {
      final tone = (open[s] + f) % 12;
      if (!tones.contains(tone)) continue;
      if (!begun && open.length > 4 && tone != root) continue;
      frets[s] = f;
      look(s - 1);
    }
    frets[s] = null;
  }

  look(open.length - 1);
  return best;
}
