/// Changes to the parts of a score: another name or instrument, a copy, one
/// less, or one more from another file.
library;

import 'arrangement.dart' show keyOfScore, transposeKey, transposeScore;
import 'score_time.dart' show barCount;
import 'song_score.dart';

SongScore _with(SongScore score, List<Part> parts) => score.copyWith(parts: [
      // The order in the list is the order on the page.
      for (final (i, p) in parts.indexed) p.copyWith(position: i),
    ]);

/// A new id that no part of [score] has.
String _freeId(SongScore score) {
  final taken = {for (final p in score.parts) p.id};
  var n = score.parts.length + 1;
  while (taken.contains('P$n')) {
    n++;
  }
  return 'P$n';
}

/// [name], or with the next number when a part is called so already.
String freePartName(SongScore score, String name) {
  final taken = {for (final p in score.parts) p.name.toLowerCase()};
  if (!taken.contains(name.toLowerCase())) return name;
  final stem = name.replaceFirst(RegExp(r'\s+\d+$'), '');
  var n = 2;
  while (taken.contains('$stem $n'.toLowerCase())) {
    n++;
  }
  return '$stem $n';
}

/// Says who sings or plays the part. The notes stay as they are.
SongScore assignPart(SongScore score, String id,
        {required String name, required PartKind kind, int? program}) =>
    score.copyWith(parts: [
      for (final p in score.parts)
        p.id != id
            ? p
            : p.copyWith(
                name: name,
                abbreviation: '',
                kind: kind,
                instrument: Instrument(name: name, midiProgram: program),
              ),
    ]);

SongScore renamePart(SongScore score, String id, String name) =>
    score.copyWith(parts: [
      for (final p in score.parts)
        p.id == id ? p.copyWith(name: name, abbreviation: '') : p,
    ]);

/// A copy of the part right below it, to change single notes in.
SongScore duplicatePart(SongScore score, String id) => _with(score, [
      for (final p in score.parts) ...[
        p,
        if (p.id == id)
          p.copyWith(
              id: _freeId(score), name: freePartName(score, p.name)),
      ],
    ]);

/// Without the part; the last one stays.
SongScore removePart(SongScore score, String id) => score.parts.length < 2
    ? score
    : _with(score, [
        for (final p in score.parts)
          if (p.id != id) p,
      ]);

SongScore movePart(SongScore score, int from, int to) {
  final parts = [...score.parts];
  parts.insert(to, parts.removeAt(from));
  return _with(score, parts);
}

/// The key a score sounds in. A file with only a clarinet in B flat says the
/// key it is written in.
String? soundingKey(SongScore score) {
  final key = keyOfScore(score);
  if (key == null || score.parts.isEmpty) return key;
  if (score.parts.any((p) => p.transposeSemitones % 12 == 0)) return key;
  return transposeKey(key, score.parts.first.transposeSemitones);
}

/// Its signs, as fifths: major and minor with the same signs are one.
int? _soundingFifths(SongScore score) {
  final fifths = score.global.keySignatures.firstOrNull?.fifths;
  if (fifths == null || score.parts.isEmpty) return fifths;
  if (score.parts.any((p) => p.transposeSemitones % 12 == 0)) return fifths;
  return fifths + 7 * score.parts.first.transposeSemitones;
}

/// How a file fits to the notes that are there.
typedef PartFit = ({
  String? key,
  String? otherKey,

  /// Semitones the file has to move to be in the same key; 0 = it is.
  int move,
  int bars,
  int otherBars,
});

PartFit comparePart(SongScore score, SongScore other) {
  final key = soundingKey(score), otherKey = soundingKey(other);
  final a = _soundingFifths(score), b = _soundingFifths(other);
  final up = a == null || b == null ? 0 : (a - b) * 7 % 12;
  return (
    key: key,
    otherKey: otherKey,
    move: key == null || otherKey == null
        ? 0
        : up > 6
            ? up - 12
            : up,
    bars: barCount(score),
    otherBars: barCount(other),
  );
}

/// Adds the parts [ids] of [other], moved by [move] semitones.
SongScore addParts(SongScore score, SongScore other, Set<String> ids,
    {int move = 0}) {
  final from = transposeScore(other, move);
  // Written keys of transposing parts stand with the part, as the key of the
  // score is the one that sounds.
  final alone = from.parts.every((p) => p.transposeSemitones % 12 != 0);
  final keys = {
    for (final k in from.global.keySignatures) k.measureIndex: k,
  };
  var out = score;
  for (final p in from.parts) {
    if (!ids.contains(p.id)) continue;
    out = _with(out, [
      ...out.parts,
      p.copyWith(
        id: _freeId(out),
        name: freePartName(out, p.name),
        measures: [
          for (final m in p.measures)
            alone && keys[m.index] != null && m.attributes?.keyFifths == null
                ? m.copyWith(
                    attributes: MeasureAttributes(
                      clef: m.attributes?.clef,
                      keyFifths: keys[m.index]!.fifths,
                      keyMode: keys[m.index]!.mode,
                    ),
                  )
                : m,
        ],
      ),
    ]);
  }
  // Every part has every bar, else the engraver sets them side by side wrongly.
  final count = barCount(out);
  return out.copyWith(parts: [
    for (final p in out.parts)
      p.measures.length >= count
          ? p
          : p.copyWith(measures: [
              ...p.measures,
              for (var i = p.measures.length; i < count; i++)
                Measure(index: i, voices: const [Voice(events: [])]),
            ]),
  ]);
}
