/// Pure, immutable **edit operations** on a [SongScore] for the Stage-1 structured
/// notation editor (§5A): every mutation returns a new score, so the editor is
/// "edit the model → Verovio re-render" with full undo-friendliness and no hidden
/// state. Addressed by [ScoreAddress] (the same address the SVG-id hit-testing
/// decodes), so a tapped note can be edited directly.
library;

import 'song_score.dart';
import 'song_score_musicxml.dart' show ScoreAddress;

const List<String> _sharpStep = [
  'C', 'C', 'D', 'D', 'E', 'F', 'F', 'G', 'G', 'A', 'A', 'B',
];
const List<int> _sharpAlter = [0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 1, 0];

/// A MIDI note number → a (sharp-spelled) [Pitch] (C4 = 60).
Pitch pitchFromMidi(int midi) {
  final clamped = midi.clamp(0, 127);
  final pc = clamped % 12;
  final octave = (clamped ~/ 12) - 1;
  return Pitch(step: _sharpStep[pc], alter: _sharpAlter[pc], octave: octave);
}

/// Replaces the event at [addr] using [transform]; returning null from
/// [transform] deletes the event. No-op (returns [score] unchanged) when the
/// address doesn't resolve.
SongScore editEvent(
  SongScore score,
  ScoreAddress addr,
  MusicEvent? Function(MusicEvent) transform,
) {
  if (addr.partIndex < 0 || addr.partIndex >= score.parts.length) return score;
  final part = score.parts[addr.partIndex];

  var measurePos = -1;
  for (var i = 0; i < part.measures.length; i++) {
    if (part.measures[i].index == addr.measureIndex) {
      measurePos = i;
      break;
    }
  }
  if (measurePos < 0) return score;
  final measure = part.measures[measurePos];
  if (addr.voiceIndex < 0 || addr.voiceIndex >= measure.voices.length) {
    return score;
  }
  final voice = measure.voices[addr.voiceIndex];
  if (addr.eventIndex < 0 || addr.eventIndex >= voice.events.length) {
    return score;
  }

  final events = [...voice.events];
  final replacement = transform(events[addr.eventIndex]);
  if (replacement == null) {
    events.removeAt(addr.eventIndex);
  } else {
    events[addr.eventIndex] = replacement;
  }

  return _rebuild(score, addr.partIndex, measurePos, addr.voiceIndex, events);
}

/// Transposes every pitch of the event at [addr] by [semitones].
SongScore transposeEvent(SongScore score, ScoreAddress addr, int semitones) {
  return editEvent(score, addr, (e) {
    if (e.pitches.isEmpty) return e;
    return e.copyWith(pitches: [
      for (final p in e.pitches)
        p.midiNote == null ? p : pitchFromMidi(p.midiNote! + semitones),
    ]);
  });
}

/// Sets the pitches of the event at [addr] (also flips a rest to a note).
SongScore setEventPitches(
        SongScore score, ScoreAddress addr, List<Pitch> pitches) =>
    editEvent(
        score,
        addr,
        (e) => e.copyWith(
              pitches: pitches,
              type: pitches.isEmpty ? EventType.rest : EventType.note,
            ));

/// Sets the rhythmic duration of the event at [addr].
SongScore setEventDuration(
        SongScore score, ScoreAddress addr, NoteDuration duration) =>
    editEvent(score, addr, (e) => e.copyWith(duration: duration));

/// Toggles the event at [addr] between a note and a rest (keeps pitches so a
/// rest can be turned back into the same note).
SongScore toggleRest(SongScore score, ScoreAddress addr) => editEvent(
      score,
      addr,
      (e) => e.copyWith(type: e.isRest ? EventType.note : EventType.rest),
    );

/// Deletes the event at [addr].
SongScore deleteEvent(SongScore score, ScoreAddress addr) =>
    editEvent(score, addr, (_) => null);

/// Inserts [event] immediately after [addr] in the same voice.
SongScore insertEventAfter(
    SongScore score, ScoreAddress addr, MusicEvent event) {
  if (addr.partIndex < 0 || addr.partIndex >= score.parts.length) return score;
  final part = score.parts[addr.partIndex];
  final measurePos = _measurePos(part, addr.measureIndex);
  if (measurePos < 0) return score;
  final measure = part.measures[measurePos];
  if (addr.voiceIndex < 0 || addr.voiceIndex >= measure.voices.length) {
    return score;
  }
  final events = [...measure.voices[addr.voiceIndex].events];
  final at = (addr.eventIndex + 1).clamp(0, events.length);
  events.insert(at, event);
  return _rebuild(score, addr.partIndex, measurePos, addr.voiceIndex, events);
}

/// Appends [event] to the end of (part, measure, voice), creating the voice if
/// the measure has none.
SongScore appendEvent(
  SongScore score,
  int partIndex,
  int measureIndex,
  int voiceIndex,
  MusicEvent event,
) {
  if (partIndex < 0 || partIndex >= score.parts.length) return score;
  final part = score.parts[partIndex];
  final measurePos = _measurePos(part, measureIndex);
  if (measurePos < 0) return score;
  final measure = part.measures[measurePos];
  final voices = measure.voices.isEmpty
      ? [const Voice(events: [])]
      : [...measure.voices];
  final vi = voiceIndex.clamp(0, voices.length - 1);
  final events = [...voices[vi].events, event];
  return _rebuild(score, partIndex, measurePos, vi, events, voices: voices);
}

/// Appends an empty measure (one empty voice) to [partIndex].
SongScore appendMeasure(SongScore score, int partIndex) {
  if (partIndex < 0 || partIndex >= score.parts.length) return score;
  final part = score.parts[partIndex];
  final nextIndex =
      part.measures.isEmpty ? 0 : part.measures.last.index + 1;
  final measures = [
    ...part.measures,
    Measure(index: nextIndex, voices: const [Voice(events: [])]),
  ];
  final parts = [...score.parts];
  parts[partIndex] = part.copyWith(measures: measures);
  return score.copyWith(parts: parts);
}

/// A blank single-part score (4/4, treble clef, one empty measure) for starting
/// notation from scratch when a song has none.
SongScore blankScore({String partName = 'Voice', String? title}) {
  return SongScore(
    work: Work(title: title),
    global: const GlobalTimeline(
      timeSignatures: [TimeSignatureChange(measureIndex: 0, beats: 4, beatType: 4)],
      keySignatures: [KeySignatureChange(measureIndex: 0, fifths: 0, mode: 'major')],
    ),
    parts: [
      Part(
        id: 'p1',
        name: partName,
        clefs: const [Clef(sign: 'G', line: 2)],
        measures: const [
          Measure(index: 0, voices: [Voice(events: [])]),
        ],
      ),
    ],
  );
}

// ── internals ─────────────────────────────────────────────────────────────────

int _measurePos(Part part, int measureIndex) {
  for (var i = 0; i < part.measures.length; i++) {
    if (part.measures[i].index == measureIndex) return i;
  }
  return -1;
}

SongScore _rebuild(
  SongScore score,
  int partIndex,
  int measurePos,
  int voiceIndex,
  List<MusicEvent> events, {
  List<Voice>? voices,
}) {
  final part = score.parts[partIndex];
  final measure = part.measures[measurePos];
  final newVoices = voices ?? [...measure.voices];
  newVoices[voiceIndex] = newVoices[voiceIndex].copyWith(events: events);
  final measures = [...part.measures];
  measures[measurePos] = measure.copyWith(voices: newVoices);
  final parts = [...score.parts];
  parts[partIndex] = part.copyWith(measures: measures);
  return score.copyWith(parts: parts);
}
