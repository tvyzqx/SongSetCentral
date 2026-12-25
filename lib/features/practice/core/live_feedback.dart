/// Pure engine for the live-feedback practice view: turn any [SongScore]
/// (a real song passage or a generated warm-up exercise) into an ordered,
/// monophonic list of timed [PitchTarget]s, and provide the small scoring /
/// progression primitives the screen drives.
///
/// No Flutter, no audio backend — the timing reuses [buildPlaybackSchedule]
/// (so the live cursor and the synth agree exactly) and the maths layers on
/// `core/music/pitch.dart`. Unit-testable in isolation.
library;

import 'dart:math' as math;

import '../../../core/audio/playback_schedule.dart';
import '../../../core/music/song_score.dart';

/// One note the singer should hit, placed on an absolute timeline (seconds from
/// the start of the practised region). [midi] is the sounding pitch (part
/// transpose already applied).
class PitchTarget {
  const PitchTarget({
    required this.index,
    required this.midi,
    required this.startSeconds,
    required this.durationSeconds,
    this.lyric,
  });

  /// Position in the ordered target list (0-based).
  final int index;

  /// Sounding MIDI note (C4 = 60).
  final int midi;

  /// Onset, seconds from the start of the region.
  final double startSeconds;

  /// Sounding length in seconds (tempo already applied).
  final double durationSeconds;

  /// Lyric/syllable to sing on this note, if the source carries one.
  final String? lyric;

  double get endSeconds => startSeconds + durationSeconds;

  PitchTarget withLyric(String? lyric) => PitchTarget(
        index: index,
        midi: midi,
        startSeconds: startSeconds,
        durationSeconds: durationSeconds,
        lyric: lyric,
      );

  @override
  String toString() =>
      'PitchTarget(#$index, midi=$midi, t=$startSeconds, d=$durationSeconds)';
}

/// How the user advances through the targets.
/// - [time]: a cursor runs forward at tempo; hit each note when the cursor is
///   on it.
/// - [noteByNote]: stay on the current note until it is sung correctly, then
///   advance.
enum LiveFeedbackMode { time, noteByNote }

/// Flattens [score] into an ordered, **monophonic** target line for the chosen
/// [partId] (null = all parts merged), optionally restricted to a measure
/// [region] (re-zeroed to its start) and scaled by [tempoFactor].
///
/// Reuses [buildPlaybackSchedule] so the timeline matches playback exactly;
/// chords collapse to their **highest** note (the melody) per onset.
List<PitchTarget> flattenTargets(
  SongScore score, {
  String? partId,
  ({int fromMeasure, int toMeasure})? region,
  double tempoFactor = 1.0,
  double defaultBpm = 100,
}) {
  final schedule = buildPlaybackSchedule(
    score,
    visibleParts: partId == null ? null : {partId},
    tempoFactor: tempoFactor,
    defaultBpm: defaultBpm,
    region: region,
  );
  if (schedule.isEmpty) return const [];

  // schedule.notes is sorted by (startSeconds, key); collapse simultaneous
  // notes to the top voice (highest key) so we follow a single melodic line.
  const epsilon = 1e-4;
  final targets = <PitchTarget>[];
  ScheduledNote? group;
  for (final n in schedule.notes) {
    if (group == null || (n.startSeconds - group.startSeconds).abs() > epsilon) {
      if (group != null) {
        targets.add(_targetFrom(targets.length, group));
      }
      group = n;
    } else if (n.key > group.key) {
      group = n; // keep the highest note of the chord
    }
  }
  if (group != null) targets.add(_targetFrom(targets.length, group));

  // Attach lyrics when the source is a single monophonic part: its in-order
  // non-rest events line up 1:1 with the collapsed onsets.
  if (partId != null && targets.isNotEmpty) {
    final lyrics = _lyricsInOrder(score, partId, region);
    if (lyrics.length == targets.length) {
      for (var i = 0; i < targets.length; i++) {
        if (lyrics[i] != null) targets[i] = targets[i].withLyric(lyrics[i]);
      }
    }
  }
  return targets;
}

/// Lyric text of each non-rest event of [partId]'s first voice, in order,
/// restricted to [region] when given (matches the schedule's onset ordering).
List<String?> _lyricsInOrder(
  SongScore score,
  String partId,
  ({int fromMeasure, int toMeasure})? region,
) {
  Part? part;
  for (final p in score.parts) {
    if (p.id == partId) {
      part = p;
      break;
    }
  }
  if (part == null) return const [];
  final from = region == null
      ? -1
      : (region.fromMeasure <= region.toMeasure
          ? region.fromMeasure
          : region.toMeasure);
  final to = region == null
      ? 1 << 30
      : (region.toMeasure >= region.fromMeasure
          ? region.toMeasure
          : region.fromMeasure);
  final out = <String?>[];
  final measures = [...part.measures]..sort((a, b) => a.index.compareTo(b.index));
  for (final m in measures) {
    if (m.index < from || m.index > to) continue;
    final voice = m.voices.isEmpty ? null : m.voices.first;
    if (voice == null) continue;
    for (final e in voice.events) {
      if (e.isRest) continue;
      final text = e.lyrics.isEmpty ? null : e.lyrics.first.text;
      out.add(text == null || text.isEmpty ? null : text);
    }
  }
  return out;
}

PitchTarget _targetFrom(int index, ScheduledNote n) => PitchTarget(
      index: index,
      midi: n.key,
      startSeconds: n.startSeconds,
      durationSeconds: n.durationSeconds,
    );

/// The lowest/highest target MIDI note, or null when [targets] is empty —
/// used to fit the staff's vertical window.
({int low, int high})? targetMidiSpan(List<PitchTarget> targets) {
  if (targets.isEmpty) return null;
  var low = targets.first.midi;
  var high = targets.first.midi;
  for (final t in targets) {
    if (t.midi < low) low = t.midi;
    if (t.midi > high) high = t.midi;
  }
  return (low: low, high: high);
}

// ── scoring ──────────────────────────────────────────────────────────────────

/// Real-valued MIDI note for a detected fundamental [hz] (69 + 12·log2(hz/a4)),
/// or null for non-positive / non-finite input.
double? midiRealFromHz(double hz, {double a4 = 440.0}) {
  if (hz <= 0 || !hz.isFinite || a4 <= 0) return null;
  return 69 + 12 * (math.log(hz / a4) / math.ln2);
}

/// Signed cents from a detected [detectedMidiReal] to the centre of
/// [targetMidi] (negative = flat).
double centsToTargetMidi(double detectedMidiReal, int targetMidi) =>
    (detectedMidiReal - targetMidi) * 100;

/// Whether [detectedMidiReal] counts as hitting [targetMidi] — within
/// [toleranceCents] of its centre (default ±60¢, comfortably inside the
/// neighbouring semitones so "the right note, roughly in tune" counts).
bool isOnTarget(double detectedMidiReal, int targetMidi,
        {double toleranceCents = 60}) =>
    centsToTargetMidi(detectedMidiReal, targetMidi).abs() <= toleranceCents;

/// Accumulates consecutive on-target frames; a note is considered *hit* once it
/// is held on target for [required] frames in a row, so a momentary pass-through
/// while sliding doesn't count.
class SustainedHit {
  SustainedHit({this.required = 3});

  final int required;
  int _streak = 0;

  int get streak => _streak;

  /// Feeds one frame; returns true once the on-target streak reaches [required].
  bool register({required bool onTarget}) {
    _streak = onTarget ? _streak + 1 : 0;
    return _streak >= required;
  }

  void reset() => _streak = 0;
}

/// Note-by-note skip gating: the skip option is offered only after a few real
/// attempts AND at least [kSkipMinSeconds] on the current note, so the user gets
/// a genuine chance before bailing out.
const int kSkipMinAttempts = 3;
const double kSkipMinSeconds = 5.0;

bool skipOffered(int attempts, double secondsOnNote) =>
    attempts >= kSkipMinAttempts && secondsOnNote >= kSkipMinSeconds;

// ── key signatures ─────────────────────────────────────────────────────────

/// Major-key tonic name for a key signature given as a circle-of-fifths count
/// (0 = C, +n = n sharps, −n = n flats). Clamped to the −7…+7 range.
String keyTonicName(int fifths) {
  const sharps = ['C', 'G', 'D', 'A', 'E', 'B', 'F♯', 'C♯'];
  const flats = ['C', 'F', 'B♭', 'E♭', 'A♭', 'D♭', 'G♭', 'C♭'];
  final f = fifths.clamp(-7, 7);
  return f >= 0 ? sharps[f] : flats[-f];
}
