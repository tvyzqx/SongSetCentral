/// Where the notes that are sung stand on the staff: line or space, signs, note
/// values and the clef. No widgets, so all of it can be tested.
library;

import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/music/score_time.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/features/practice/core/sing_along.dart';

const _names = ['C', 'D', 'E', 'F', 'G', 'A', 'B'];
const _semitones = [0, 2, 4, 5, 7, 9, 11];

/// The names in fifths, F C G D A E B, from F = -1.
const _fifths = [0, 2, 4, -1, 1, 3, 5];

/// A place on the staff: seven to an octave, C4 = 28. Lines are even.
int staffPlace(Pitch p) => p.octave * 7 + _names.indexOf(p.step.toUpperCase());

/// How the key signature moves the note at [place].
int keyAlter(int place, int fifths) {
  final f = _fifths[place % 7] + 1; // F = 0 … B = 6
  if (fifths > 0) return f < fifths ? 1 : 0;
  return 6 - f < -fifths ? -1 : 0;
}

int _midi(int place, int alter) =>
    (place ~/ 7 + 1) * 12 + _semitones[place % 7] + alter;

/// The usual name of [midi] in a key: the one nearest to it in fifths.
({int place, int alter}) spellIn(int midi, int fifths) {
  ({int place, int alter})? best;
  var least = 1000;
  for (var alter = -1; alter <= 1; alter++) {
    final step = _semitones.indexOf((midi - alter) % 12);
    if (step < 0) continue;
    final far = (_fifths[step] + 7 * alter - fifths - 2).abs();
    if (far >= least) continue;
    least = far;
    best = (place: ((midi - alter) ~/ 12 - 1) * 7 + step, alter: alter);
  }
  return best!;
}

/// One note as it is written; a tied note has several of them.
typedef StaffHead = ({double start, String base, int dots});

/// A [SingNote] on the staff.
class StaffNote {
  const StaffNote({
    required this.place,
    required this.midi,
    required this.sign,
    required this.heads,
  });

  final int place;
  final int midi;

  /// The sign to write before it (-2 to 2, 0 = natural); null = none.
  final int? sign;
  final List<StaffHead> heads;
}

enum StaffClef { treble, bass, both }

/// The places of the lines.
const trebleLines = [30, 32, 34, 36, 38];
const bassLines = [18, 20, 22, 24, 26];

class SungStaff {
  const SungStaff({
    required this.notes,
    required this.clef,
    required this.keys,
  });

  /// One for each note that is sung.
  final List<StaffNote> notes;
  final StaffClef clef;

  /// The signature from each moment on.
  final List<({double start, int fifths})> keys;

  int fifthsAt(double time) {
    var found = keys.firstOrNull?.fifths ?? 0;
    for (final k in keys) {
      if (k.start > time) break;
      found = k.fifths;
    }
    return found;
  }

  List<int> get lines => [
        if (clef != StaffClef.treble) ...bassLines,
        if (clef != StaffClef.bass) ...trebleLines,
      ];

  /// The ledger lines for a note at [place].
  List<int> ledgers(int place) {
    final low = lines.first, high = lines.last;
    return [
      if (clef == StaffClef.both && place == 28) 28,
      for (var l = high + 2; l <= place; l += 2) l,
      for (var l = low - 2; l >= place; l -= 2) l,
    ];
  }

  /// The place of any pitch, between the places when it is between the notes.
  /// Exact for [near], which is what should be sung, however it is spelled.
  static double placeOf(double midi, int fifths, {StaffNote? near}) {
    var place = near?.place ?? spellIn(midi.round(), fifths).place;
    var at = (near?.midi ?? _midi(place, keyAlter(place, fifths))).toDouble();
    final way = midi >= at ? 1 : -1;
    for (var next = place + way; next > 0 && next < 80; next += way) {
      final to = _midi(next, keyAlter(next, fifths)).toDouble();
      // As high as the one before, only written otherwise.
      if ((to - at) * way <= 0) continue;
      if ((midi - to) * way <= 0) {
        return place + (midi - at) / (to - at) * (next - place);
      }
      place = next;
      at = to;
    }
    return place.toDouble();
  }
}

/// How many ledger lines [place] needs.
int _ledgers(int place, List<int> lines) => place > lines.last
    ? (place - lines.last) ~/ 2
    : place < lines.first
        ? (lines.first - place) ~/ 2
        : 0;

/// The clef in which [places] are read best: one, unless they go far beyond
/// both. It stays the same all the way, so that nothing jumps while singing.
StaffClef clefFor(Iterable<int> places) {
  if (places.isEmpty) return StaffClef.treble;
  var treble = 0, bass = 0, low = 200, high = 0;
  for (final p in places) {
    treble += _ledgers(p, trebleLines);
    bass += _ledgers(p, bassLines);
    if (p < low) low = p;
    if (p > high) high = p;
  }
  if (_ledgers(low, trebleLines) > 2 && low < 30 &&
      _ledgers(high, bassLines) > 2 && high > 26) {
    return StaffClef.both;
  }
  return bass < treble ? StaffClef.bass : StaffClef.treble;
}

int _fifthsOf(SongScore score, Part part, int bar) {
  var found = 0;
  for (final k in score.global.keySignatures) {
    if (k.measureIndex <= bar) found = k.fifths;
  }
  for (final m in part.measures) {
    if (m.index > bar) break;
    found = m.attributes?.keyFifths ?? found;
  }
  if (part.transposeSemitones % 12 == 0) return found.clamp(-7, 7);
  // As it sounds, not as the instrument reads it.
  final moved = (found + 7 * part.transposeSemitones) % 12;
  return moved > 6 ? moved - 12 : moved;
}

/// The staff for [notes], which come from the same [schedule] (`singNotes`).
SungStaff staffOf(SongScore score, String partId, PlaybackSchedule schedule,
    List<SingNote> notes) {
  final part = score.partById(partId);
  if (part == null) {
    return const SungStaff(notes: [], clef: StaffClef.treble, keys: []);
  }
  final octaves = part.transposeSemitones % 12 == 0;

  // Everything that is written, with its time.
  final written = <({StaffHead head, int midi, Pitch pitch})>[];
  final keys = <({double start, int fifths})>[];
  final keyOf = <int, int>{};
  final quarter = <double>[]; // seconds, by the order of the bars
  for (final b in schedule.bars) {
    final fifths = keyOf[b.bar] ??= _fifthsOf(score, part, b.bar);
    if (keys.lastOrNull?.fifths != fifths) {
      keys.add((start: b.start, fifths: fifths));
    }
    final seconds = (b.end - b.start) / playedLength(score, b.bar);
    quarter.add(seconds);
    final bar = barLength(score, b.bar);
    for (final v in measureAt(part, b.bar)?.voices ?? const <Voice>[]) {
      final lengths = eventLengths(v, bar);
      var at = b.start;
      for (final (i, e) in v.events.indexed) {
        if (!e.isRest && !e.grace) {
          for (final p in e.pitches) {
            if (p.midiNote case final midi?) {
              written.add((
                head: (start: at, base: e.duration.base, dots: e.duration.dots),
                midi: midi + part.transposeSemitones,
                pitch: p,
              ));
            }
          }
        }
        at += lengths[i] * seconds;
      }
    }
  }
  written.sort((a, b) => a.head.start.compareTo(b.head.start));

  final out = <StaffNote>[];
  final signs = <int, int>{}; // what was written before, in this bar
  var from = 0, bar = 0, signsOf = -1;
  for (final n in notes) {
    while (bar + 1 < schedule.bars.length &&
        schedule.bars[bar + 1].start <= n.start + 1e-3) {
      bar++;
    }
    if (bar != signsOf) signs.clear();
    signsOf = bar;
    while (from < written.length && written[from].head.start < n.start - 0.01) {
      from++;
    }
    final heads = <StaffHead>[];
    Pitch? pitch;
    for (var i = from;
        i < written.length && written[i].head.start < n.end - 0.01;
        i++) {
      final w = written[i];
      if (w.midi != n.midi) continue;
      if (heads.isEmpty && w.head.start > n.start + 0.02) break;
      pitch ??= w.pitch;
      // Two voices on the same note are one note to sing.
      if (heads.isEmpty || w.head.start > heads.last.start + 0.01) {
        heads.add(w.head);
      }
    }
    final fifths = keyOf[n.bar] ?? 0;
    final own = pitch == null || !octaves
        ? spellIn(n.midi, fifths)
        : (
            place: staffPlace(pitch) + part.transposeSemitones ~/ 12 * 7,
            alter: pitch.alter,
          );
    if (heads.isEmpty) {
      final value =
          durationsFor((n.end - n.start) / quarter[bar]).firstOrNull;
      heads.add((
        start: n.start,
        base: value?.base ?? 'quarter',
        dots: value?.dots ?? 0,
      ));
    }
    final usual = signs[own.place] ?? keyAlter(own.place, fifths);
    signs[own.place] = own.alter;
    out.add(StaffNote(
      place: own.place,
      midi: n.midi,
      sign: own.alter == usual ? null : own.alter,
      heads: heads,
    ));
  }
  return SungStaff(
    notes: out,
    clef: clefFor(out.map((n) => n.place)),
    keys: keys,
  );
}
