/// `SongScore` → MusicXML *render feed* for the Verovio (WASM) notation view, and
/// the **element-id ↔ model address** mapping that backs click selection in the
/// editor (§5A).
///
/// This is the Verovio-prototype's verifiable core. Verovio engraves MusicXML to
/// SVG and echoes each note's `xml:id` into the SVG element ids; tapping an SVG
/// element therefore resolves back to a model event via [parseScoreElementId].
/// The actual WASM wiring + on-screen render is environment-bound (browser/device)
/// and handled separately — this part is pure and unit-tested.
///
/// Notes, text, chords and tablature are layers that are shown or not; chords
/// belong to the whole score and stay when the part they are stored at is
/// hidden.
library;

import 'musicxml_writer.dart';
import 'song_score.dart';

export 'musicxml_writer.dart'
    show MusicXmlOptions, ScoreLayer, musicXmlDivisions, scoreElementId;

/// Serializes [score] to a `score-partwise` MusicXML string for rendering.
/// [visibleParts] (ids) optionally restricts which parts are emitted; null = all.
String songScoreToMusicXml(
  SongScore score, {
  Set<String>? visibleParts,
  MusicXmlOptions options = const MusicXmlOptions.view(),
}) =>
    MusicXmlWriter(score, options).write([
      for (final (i, p) in score.parts.indexed)
        if (visibleParts == null || visibleParts.contains(p.id)) i,
    ]);

// ── element-id ↔ model address (Verovio SVG hit-testing) ──────────────────────

/// A location inside a [SongScore]: which part/measure/voice/event a rendered
/// note maps back to.
class ScoreAddress {
  const ScoreAddress({
    required this.partIndex,
    required this.measureIndex,
    required this.voiceIndex,
    required this.eventIndex,
  });

  final int partIndex;
  final int measureIndex;
  final int voiceIndex;
  final int eventIndex;

  /// Resolves to the actual [MusicEvent] in [score], or null if out of range /
  /// no longer present (the score may have been edited since rendering).
  MusicEvent? resolve(SongScore score) {
    if (partIndex < 0 || partIndex >= score.parts.length) return null;
    final part = score.parts[partIndex];
    Measure? measure;
    for (final m in part.measures) {
      if (m.index == measureIndex) {
        measure = m;
        break;
      }
    }
    if (measure == null || voiceIndex >= measure.voices.length) return null;
    final events = measure.voices[voiceIndex].events;
    if (eventIndex < 0 || eventIndex >= events.length) return null;
    return events[eventIndex];
  }

  @override
  bool operator ==(Object other) =>
      other is ScoreAddress &&
      other.partIndex == partIndex &&
      other.measureIndex == measureIndex &&
      other.voiceIndex == voiceIndex &&
      other.eventIndex == eventIndex;

  @override
  int get hashCode => Object.hash(partIndex, measureIndex, voiceIndex, eventIndex);
}

final RegExp _idPattern = RegExp(r'^e_p(\d+)_m(\d+)_v(\d+)_n(\d+)(?:_\d+)?$');

/// Parses an element id produced by [scoreElementId] (tolerating the chord-member
/// `_<n>` suffix and any Verovio prefix/suffix around it), or null.
ScoreAddress? parseScoreElementId(String id) {
  // Verovio may wrap the id (e.g. "note-e_p0_m0_v0_n1"); scan for our token.
  final match = _idPattern.firstMatch(id) ??
      RegExp(r'e_p(\d+)_m(\d+)_v(\d+)_n(\d+)').firstMatch(id);
  if (match == null) return null;
  return ScoreAddress(
    partIndex: int.parse(match.group(1)!),
    measureIndex: int.parse(match.group(2)!),
    voiceIndex: int.parse(match.group(3)!),
    eventIndex: int.parse(match.group(4)!),
  );
}
