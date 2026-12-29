/// Clefs by where the notes lie: a line that goes low is written in the bass
/// clef for as long as it stays there, instead of on many ledger lines.
library;

import 'song_score.dart';

const Clef trebleClef = Clef(sign: 'G', line: 2);
const Clef bassClef = Clef(sign: 'F', line: 4);

const _steps = {'C': 0, 'D': 1, 'E': 2, 'F': 3, 'G': 4, 'A': 5, 'B': 6};

/// How many ledger lines a note needs in the treble or bass clef.
int ledgerLines(Pitch p, {required bool bass}) {
  final at = p.octave * 7 + (_steps[p.step] ?? 0);
  // The lowest line: E4 or G2.
  final above = at - (bass ? 2 * 7 + 4 : 4 * 7 + 2);
  return above < 0 ? -above ~/ 2 : above > 8 ? (above - 8) ~/ 2 : 0;
}

/// Changing the clef costs as much reading as this many ledger lines in a bar,
/// so a single low bar does not change it.
const double _change = 3;

/// [score] with its clefs chosen anew for every part on one staff. Tablature,
/// frets, drums and piano staves stay as they are.
SongScore autoClefs(SongScore score) => score.copyWith(
      parts: [for (final p in score.parts) _autoClef(p)],
    );

Part _autoClef(Part part) {
  if (part.staffCount > 1 ||
      part.isFretted ||
      part.clefs.any((c) => c.sign != 'G' && c.sign != 'F' && c.sign != 'C')) {
    return part;
  }
  // Mean ledger lines of each bar in both clefs; null without notes.
  final costs = [
    for (final m in part.measures)
      () {
        var n = 0, treble = 0, bass = 0;
        for (final v in m.voices) {
          for (final e in v.events) {
            if (e.isRest) continue;
            for (final p in e.pitches) {
              n++;
              treble += ledgerLines(p, bass: false);
              bass += ledgerLines(p, bass: true);
            }
          }
        }
        return n == 0 ? const [0.0, 0.0] : [treble / n, bass / n];
      }(),
  ];
  if (costs.isEmpty) return part;

  // The cheapest way through all bars. Treble first when both are the same.
  final from = <List<int>>[];
  var sum = [0.0, 0.001];
  for (final c in costs) {
    final came = [
      sum[1] + _change < sum[0] ? 1 : 0,
      sum[0] + _change < sum[1] ? 0 : 1,
    ];
    sum = [
      for (final k in [0, 1])
        sum[came[k]] + (came[k] == k ? 0 : _change) + c[k],
    ];
    from.add(came);
  }
  final clefs = List.filled(costs.length, 0);
  var k = sum[1] < sum[0] ? 1 : 0;
  for (var i = costs.length - 1; i >= 0; i--) {
    clefs[i] = k;
    k = from[i][k];
  }
  Clef clef(int k) => k == 0 ? trebleClef : bassClef;
  return part.copyWith(
    clefs: [clef(clefs.first)],
    measures: [
      for (final (i, m) in part.measures.indexed)
        m.copyWith(
          attributes: MeasureAttributes(
            clef: i > 0 && clefs[i] != clefs[i - 1] ? clef(clefs[i]) : null,
            keyFifths: m.attributes?.keyFifths,
            keyMode: m.attributes?.keyMode,
            timeBeats: m.attributes?.timeBeats,
            timeBeatType: m.attributes?.timeBeatType,
            tempoBpm: m.attributes?.tempoBpm,
          ),
        ),
    ],
  );
}
