/// Notes for instruments that sound other than they are written: a clarinet
/// player reads a D where a C is meant to sound.
library;

import 'arrangement.dart';
import 'song_score.dart';

/// What an instrument is in: how many semitones above the sound it is written.
enum InstrumentPitch {
  c(0),
  bFlat(2),
  eFlat(9),
  f(7),
  a(3);

  const InstrumentPitch(this.semitones);

  final int semitones;
}

/// [score] as someone with an instrument in [pitch] reads it: every part in
/// the same written key. Parts already written for such an instrument stay as
/// they are, those for another one are rewritten. What sounds is the same
/// ([Part.transposeSemitones] says how), so playback and chords stay right.
SongScore readAs(SongScore score, InstrumentPitch pitch) {
  final n = pitch.semitones;
  if (n == 0) return score;
  final moved = transposeScore(score, n);
  return moved.copyWith(parts: [
    for (final (i, part) in score.parts.indexed)
      () {
        final sounds = part.transposeSemitones;
        // Without whole octaves: a tenor's clef is no other key.
        final other = -((-sounds) % 12);
        final by = n + other;
        final written = by == n
            ? moved.parts[i]
            : by == 0
                ? part
                : transposeScore(
                    SongScore(global: _keyOf(score, part), parts: [part]), by,
                  ).parts.single;
        return written.copyWith(
          transposeSemitones: sounds - other - n,
          measures: other == 0
              ? null
              // Its own key: now that of all.
              : [
                  for (final m in written.measures)
                    m.attributes?.keyFifths == null
                        ? m
                        : m.copyWith(
                            attributes: MeasureAttributes(
                              clef: m.attributes!.clef,
                              timeBeats: m.attributes!.timeBeats,
                              timeBeatType: m.attributes!.timeBeatType,
                              tempoBpm: m.attributes!.tempoBpm,
                            ),
                          ),
                ],
        );
      }(),
  ]);
}

/// The timeline with the key the part itself is written in.
GlobalTimeline _keyOf(SongScore score, Part part) {
  final own = part.measures
      .map((m) => m.attributes?.keyFifths)
      .whereType<int>()
      .firstOrNull;
  return own == null
      ? score.global
      : GlobalTimeline(
          keySignatures: [KeySignatureChange(measureIndex: 0, fifths: own)],
          timeSignatures: score.global.timeSignatures,
        );
}

/// The verses that are written under the notes, in order.
List<int> versesOf(SongScore score, [Set<String>? parts]) => ({
      for (final p in score.parts)
        if (parts == null || parts.contains(p.id))
          for (final m in p.measures)
            for (final v in m.voices)
              for (final e in v.events)
                for (final l in e.lyrics) l.verse,
    }.toList()
      ..sort());
