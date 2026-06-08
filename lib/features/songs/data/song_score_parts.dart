/// Pure mapping between a [SongScore] and the denormalized `song_parts` mirror
/// (§5A). Kept Flutter/drift-free so the column derivation (clef string, tuning
/// CSV, ordering) is unit-testable; [SongRepository] turns [PartRow]s into drift
/// companions.
library;

import 'package:songsetcentral/core/music/song_score.dart';

/// A flat row mirroring one [Part] for fast listing/toggling without parsing the
/// whole `scoreDoc`.
class PartRow {
  const PartRow({
    required this.id,
    required this.songId,
    this.versionId,
    this.parentId,
    required this.name,
    this.abbreviation,
    required this.kind,
    this.clef,
    this.transposeSemitones = 0,
    this.staffCount = 1,
    this.tuning,
    this.capo,
    this.midiProgram,
    this.defaultVisible = true,
    this.color,
    this.position = 0,
  });

  final String id;
  final String songId;
  final String? versionId;
  final String? parentId;
  final String name;
  final String? abbreviation;
  final String kind; // 'instrument' | 'voice'
  final String? clef; // e.g. "G2", "F4", "TAB"
  final int transposeSemitones;
  final int staffCount;
  final String? tuning; // CSV of MIDI notes, high→low
  final int? capo;
  final int? midiProgram;
  final bool defaultVisible;
  final String? color;
  final int position;
}

/// Derives the `song_parts` rows for [score] (under [songId], optionally scoped
/// to [versionId]). [position] follows each part's own position then document
/// order as a tiebreaker.
List<PartRow> songScoreToPartRows(
  String songId,
  SongScore score, {
  String? versionId,
}) {
  final rows = <PartRow>[];
  for (var i = 0; i < score.parts.length; i++) {
    final p = score.parts[i];
    rows.add(PartRow(
      id: p.id,
      songId: songId,
      versionId: versionId,
      parentId: p.parentId,
      name: p.name,
      abbreviation: p.abbreviation,
      kind: p.kind.token,
      clef: clefToString(p.clefs.isEmpty ? null : p.clefs.first),
      transposeSemitones: p.transposeSemitones,
      staffCount: p.staffCount,
      tuning: tuningToCsv(p.fretted?.tuning),
      capo: p.fretted?.capo,
      midiProgram: p.instrument?.midiProgram,
      defaultVisible: p.defaultVisible,
      color: p.color,
      position: p.position != 0 ? p.position : i,
    ));
  }
  return rows;
}

/// "G2" / "F4" / "TAB" from a [Clef] (sign + line, octave change ignored for the
/// short mirror form). Null when [clef] is null.
String? clefToString(Clef? clef) {
  if (clef == null) return null;
  return clef.line == null ? clef.sign : '${clef.sign}${clef.line}';
}

/// Tuning MIDI notes → CSV (e.g. "64,59,55,50,45,40"); null when empty.
String? tuningToCsv(List<int>? tuning) {
  if (tuning == null || tuning.isEmpty) return null;
  return tuning.join(',');
}

/// Parses a tuning CSV back to MIDI notes; empty list when null/blank.
List<int> tuningFromCsv(String? csv) {
  if (csv == null || csv.trim().isEmpty) return const [];
  return [
    for (final tok in csv.split(','))
      if (int.tryParse(tok.trim()) != null) int.parse(tok.trim()),
  ];
}
