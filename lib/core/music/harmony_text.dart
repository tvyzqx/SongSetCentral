/// Chord symbols of a [SongScore] as text and back: `Harmony` ↔ "F#m7/A".
library;

import 'chord.dart';
import 'song_score.dart';

/// MusicXML's names for the kinds of chords and how they are written.
const _suffixes = {
  'major': '',
  'minor': 'm',
  'augmented': 'aug',
  'diminished': 'dim',
  'dominant': '7',
  'major-seventh': 'maj7',
  'minor-seventh': 'm7',
  'diminished-seventh': 'dim7',
  'augmented-seventh': 'aug7',
  'half-diminished': 'm7b5',
  'major-minor': 'mMaj7',
  'major-sixth': '6',
  'minor-sixth': 'm6',
  'dominant-ninth': '9',
  'major-ninth': 'maj9',
  'minor-ninth': 'm9',
  'dominant-11th': '11',
  'major-11th': 'maj11',
  'minor-11th': 'm11',
  'dominant-13th': '13',
  'major-13th': 'maj13',
  'minor-13th': 'm13',
  'suspended-second': 'sus2',
  'suspended-fourth': 'sus4',
  'power': '5',
};

/// Other ways people write the same chords.
const _spellings = {
  '': 'major', 'maj': 'major', 'M': 'major',
  'min': 'minor', '-': 'minor',
  '+': 'augmented', '°': 'diminished', 'o': 'diminished',
  'dom7': 'dominant',
  'M7': 'major-seventh', 'j7': 'major-seventh', 'Maj7': 'major-seventh',
  'min7': 'minor-seventh', '-7': 'minor-seventh',
  '°7': 'diminished-seventh', 'o7': 'diminished-seventh',
  '7#5': 'augmented-seventh', '+7': 'augmented-seventh',
  'ø': 'half-diminished', 'ø7': 'half-diminished',
  'mmaj7': 'major-minor', 'mM7': 'major-minor',
  'min6': 'minor-sixth', 'min9': 'minor-ninth',
  'sus': 'suspended-fourth',
};

final _kinds = {
  for (final e in _suffixes.entries) e.value: e.key,
  ..._spellings,
};

/// MusicXML's name of a [kind], which may be such a name or a written suffix;
/// 'other' when there is none.
String harmonyKindName(String kind) =>
    _suffixes.containsKey(kind) ? kind : _kinds[kind] ?? 'other';

/// What follows the root: the text of the score, else the usual sign.
String harmonySuffix(Harmony h) {
  final text = h.text?.trim();
  if (text != null) return text;
  final known = _suffixes[h.kind];
  if (known != null) return known;
  return Chord.tryParse('C${h.kind}') != null ? h.kind : '';
}

/// "F#m7/A" for a chord symbol.
String harmonyLabel(Harmony h) =>
    '${h.root}${harmonySuffix(h)}${h.bass == null ? '' : '/${h.bass}'}';

/// The chord symbol for a chord as people write it; null when it is none. A
/// German H is read as B.
Harmony? harmonyFrom(String text, double beat) {
  var t = text.trim();
  if (t.startsWith('H')) t = 'B${t.substring(1)}';
  if (t.endsWith('/H')) t = '${t.substring(0, t.length - 1)}B';
  t = t.replaceAll('♯', '#').replaceAll('♭', 'b');
  final chord = Chord.tryParse(t);
  if (chord == null || !_quality.hasMatch(chord.quality)) return null;
  return Harmony(
    beat: beat,
    root: chord.root,
    kind: harmonyKindName(chord.quality),
    text: chord.quality,
    bass: chord.bass,
  );
}

/// Signs that occur in chord symbols: "Gute" and "Am Abend" are none.
final _quality = RegExp(
  r'^(maj|min|dim|aug|sus|add|no|omit|alt|dom|M|m|j|o|ø|°|Δ|\+|-|\d|#|b|\(|\)|,)*$',
);

/// All chord symbols of a bar, whichever part they are stored at, by beat.
/// Where two parts carry one on the same beat, the first part counts. Symbols
/// of a transposing instrument are written as it reads them; here they are in
/// concert pitch.
List<Harmony> barHarmonies(SongScore score, int measureIndex) {
  final found = <int, Harmony>{};
  for (final part in score.parts) {
    for (final m in part.measures) {
      if (m.index != measureIndex) continue;
      for (final h in m.harmonies) {
        found.putIfAbsent(
          (h.beat * 960).round(),
          () => moveHarmony(h, part.transposeSemitones),
        );
      }
      break;
    }
  }
  final keys = found.keys.toList()..sort();
  return [for (final k in keys) found[k]!];
}

/// The chord that was tapped in the notes, moved by [by] semitones as it is
/// shown. [id] is `harm:bar:place`, the place counted in beats from 1.
String? tappedChord(SongScore score, String id, {int by = 0}) {
  final parts = id.split(':');
  final bar = int.tryParse(parts.elementAtOrNull(1) ?? '');
  final place = double.tryParse(parts.elementAtOrNull(2) ?? '');
  if (bar == null || place == null) return null;
  final beatType = score.global.timeSignatures
          .where((t) => t.measureIndex <= bar)
          .lastOrNull
          ?.beatType ??
      4;
  final beat = (place - 1) * 4 / beatType;
  final near = barHarmonies(score, bar)
      .where((h) => (h.beat - beat).abs() < 0.3)
      .toList()
    ..sort((a, b) => (a.beat - beat).abs().compareTo((b.beat - beat).abs()));
  return near.isEmpty ? null : harmonyLabel(moveHarmony(near.first, by));
}

bool hasHarmonies(SongScore score) => score.parts
    .any((p) => p.measures.any((m) => m.harmonies.isNotEmpty));

/// [h] moved by [semitones]; spelled with flats when [flats] or when the chord
/// itself is.
Harmony moveHarmony(Harmony h, int semitones, {bool? flats}) {
  if (semitones % 12 == 0) return h;
  final moved = Chord(root: h.root, bass: h.bass).transpose(
    semitones,
    preferFlats: flats ?? h.root.contains('b'),
  );
  return Harmony(
    beat: h.beat,
    root: moved.root,
    kind: h.kind,
    bass: moved.bass,
    text: h.text,
  );
}
