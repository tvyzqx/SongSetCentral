/// Pure, audio-engine-agnostic playback scheduling for [SongScore] (§5A
/// "hear/solo/mute my part").
///
/// This is the testable core of per-part playback: it flattens the visible
/// parts of a score into an absolute-time list of [ScheduledNote]s (seconds),
/// honouring the tempo map (with a [tempoFactor] for practice slow-down/speed-up),
/// per-part transpose, GM channel assignment and percussion routing — exactly
/// mirroring `song_score_midi.dart`'s pitch/channel rules so the SMF export and
/// the in-app synth agree. No Flutter, no synth, no `dart:io` — the audio output
/// (soundfont synth) consumes this and is kept separate so the rest of the app
/// never depends on a specific engine.
library;

import '../music/song_score.dart'
    show SongScore, Part, PartKind, TimeSignatureChange;

/// One sounding note placed on an absolute timeline (seconds from start).
class ScheduledNote {
  const ScheduledNote({
    required this.startSeconds,
    required this.durationSeconds,
    required this.channel,
    required this.program,
    required this.key,
    required this.velocity,
  });

  /// Onset, seconds from the start of playback.
  final double startSeconds;

  /// Sounding length in seconds (already tempo-scaled).
  final double durationSeconds;

  /// GM channel 0–15; 9 is the percussion channel.
  final int channel;

  /// GM program 0–127 the channel should use (0 = Acoustic Grand by default).
  final int program;

  /// MIDI key 0–127 (sounding pitch, transpose already applied).
  final int key;

  /// MIDI velocity 1–127.
  final int velocity;

  double get endSeconds => startSeconds + durationSeconds;

  @override
  String toString() =>
      'ScheduledNote(t=$startSeconds, d=$durationSeconds, ch=$channel, '
      'prog=$program, key=$key, vel=$velocity)';
}

/// A fully resolved, ready-to-play timeline. [notes] is sorted by onset.
class PlaybackSchedule {
  const PlaybackSchedule({
    required this.notes,
    required this.totalSeconds,
    required this.channelPrograms,
  });

  static const PlaybackSchedule empty =
      PlaybackSchedule(notes: [], totalSeconds: 0, channelPrograms: {});

  final List<ScheduledNote> notes;

  /// End of the last note (seconds); 0 when silent.
  final double totalSeconds;

  /// channel → GM program to select before playback (so each part keeps its
  /// instrument even on a shared channel sequence).
  final Map<int, int> channelPrograms;

  bool get isEmpty => notes.isEmpty;
}

/// Builds a [PlaybackSchedule] from [score].
///
/// - [visibleParts]: part ids that should sound; null = every part. This is the
///   "solo my voice" / "mute the band" control — pass the current `SongView`
///   visibility.
/// - [tempoFactor]: practice speed; 1.0 = notated tempo, 0.5 = half speed, 2.0 =
///   double speed. Must be > 0.
/// - [defaultBpm]: used when the score carries no tempo map (e.g. `song.bpm`).
/// - [velocity]: constant note velocity (dynamics-aware velocity is future work).
/// - [region]: restrict to an inclusive measure range `(fromMeasure, toMeasure)`
///   and re-zero time to its start — the "loop/practise this passage" control.
///   null = the whole score.
PlaybackSchedule buildPlaybackSchedule(
  SongScore score, {
  Set<String>? visibleParts,
  double tempoFactor = 1.0,
  double defaultBpm = 100,
  int velocity = 80,
  ({int fromMeasure, int toMeasure})? region,
}) {
  final factor = tempoFactor <= 0 ? 1.0 : tempoFactor;

  final parts = [
    for (final p in score.parts)
      if (visibleParts == null || visibleParts.contains(p.id)) p,
  ];
  if (parts.isEmpty) return PlaybackSchedule.empty;

  final maxIndex = parts.fold<int>(
    -1,
    (m, p) => p.measures.fold(m, (mm, me) => me.index > mm ? me.index : mm),
  );
  final measureStartQuarters =
      _measureStartQuarters(score.global.timeSignatures, maxIndex);
  final clock = _TempoClock(score, defaultBpm, factor);

  // Normalise the region and find its start time so playback begins at 0.
  final from = region == null ? -1 : (region.fromMeasure <= region.toMeasure ? region.fromMeasure : region.toMeasure);
  final to = region == null ? 1 << 30 : (region.toMeasure >= region.fromMeasure ? region.toMeasure : region.fromMeasure);
  final regionStartSec = (region != null && from >= 0 && from < measureStartQuarters.length)
      ? clock.secondsAt(measureStartQuarters[from])
      : 0.0;

  final notes = <ScheduledNote>[];
  final channelPrograms = <int, int>{};
  var nextChannel = 0;

  for (final part in parts) {
    final channel = _channelFor(part, () {
      var c = nextChannel;
      if (c == 9) c = 10; // reserve 9 for percussion
      nextChannel = c + 1;
      return c & 0x0F;
    });
    final program = (part.instrument?.midiProgram ?? 0).clamp(0, 127);
    channelPrograms.putIfAbsent(channel, () => program);

    for (final measure in part.measures) {
      if (measure.index < from || measure.index > to) continue;
      final measureStart = measure.index < measureStartQuarters.length
          ? measureStartQuarters[measure.index]
          : 0.0;
      for (final voice in measure.voices) {
        var cursorQuarters = measureStart;
        for (final e in voice.events) {
          final durQuarters = e.duration.quarterLength;
          if (!e.isRest) {
            final startSec = clock.secondsAt(cursorQuarters) - regionStartSec;
            final endSec = clock.secondsAt(cursorQuarters + durQuarters) - regionStartSec;
            for (final p in e.pitches) {
              final midi = p.midiNote;
              if (midi == null) continue;
              final key = (midi + part.transposeSemitones).clamp(0, 127);
              notes.add(ScheduledNote(
                startSeconds: startSec < 0 ? 0 : startSec,
                durationSeconds: (endSec - startSec).clamp(0.0, double.infinity),
                channel: channel,
                program: program,
                key: key,
                velocity: velocity.clamp(1, 127),
              ));
            }
          }
          cursorQuarters += durQuarters;
        }
      }
    }
  }

  if (notes.isEmpty) return PlaybackSchedule.empty;

  notes.sort((a, b) => a.startSeconds != b.startSeconds
      ? a.startSeconds.compareTo(b.startSeconds)
      : a.key.compareTo(b.key));
  final total = notes.fold<double>(0, (m, n) => n.endSeconds > m ? n.endSeconds : m);

  return PlaybackSchedule(
    notes: notes,
    totalSeconds: total,
    channelPrograms: channelPrograms,
  );
}

/// Percussion parts go to channel 9; everything else takes the next free
/// channel (mirrors `song_score_midi.dart`).
int _channelFor(Part part, int Function() next) {
  if (part.kind == PartKind.instrument) {
    final name = part.name.toLowerCase();
    if (name.contains('drum') || name.contains('perc')) return 9;
  }
  final ch = part.instrument?.midiChannel;
  if (ch != null && ch >= 0 && ch <= 15) return ch;
  return next();
}

/// Absolute start position (in quarter notes) of each measure `0..maxIndex`,
/// honouring time-signature changes.
List<double> _measureStartQuarters(
    List<TimeSignatureChange> timeSignatures, int maxIndex) {
  final starts = <double>[];
  var quarters = 0.0;
  var beats = 4;
  var beatType = 4;
  var tsCursor = 0;
  for (var i = 0; i <= (maxIndex < 0 ? -1 : maxIndex); i++) {
    while (tsCursor < timeSignatures.length &&
        timeSignatures[tsCursor].measureIndex == i) {
      beats = timeSignatures[tsCursor].beats;
      beatType = timeSignatures[tsCursor].beatType;
      tsCursor++;
    }
    starts.add(quarters);
    quarters += beats * 4 / (beatType <= 0 ? 4 : beatType);
  }
  return starts;
}

/// Maps an absolute quarter-note position to seconds by integrating the score's
/// tempo map (piecewise-constant bpm), scaled by [factor].
class _TempoClock {
  _TempoClock(SongScore score, double defaultBpm, this.factor) {
    final ts = score.global.timeSignatures;
    final maxIndex = score.global.tempoMap.fold<int>(
        -1, (m, t) => t.measureIndex > m ? t.measureIndex : m);
    final starts = _measureStartQuarters(ts, maxIndex);
    final changes = [
      for (final t in score.global.tempoMap)
        (
          quarters: (t.measureIndex < starts.length
                  ? starts[t.measureIndex]
                  : 0.0) +
              t.beat,
          bpm: t.bpm <= 0 ? defaultBpm : t.bpm,
        ),
    ]..sort((a, b) => a.quarters.compareTo(b.quarters));

    if (changes.isEmpty || changes.first.quarters > 0) {
      _breaks.add((quarters: 0.0, bpm: defaultBpm <= 0 ? 100 : defaultBpm));
    }
    _breaks.addAll(changes);
  }

  final double factor;
  final List<({double quarters, double bpm})> _breaks = [];

  /// Seconds from playback start to reach [quarters].
  double secondsAt(double quarters) {
    var seconds = 0.0;
    for (var i = 0; i < _breaks.length; i++) {
      final segStart = _breaks[i].quarters;
      if (quarters <= segStart) break;
      final segEnd =
          i + 1 < _breaks.length ? _breaks[i + 1].quarters : double.infinity;
      final upto = quarters < segEnd ? quarters : segEnd;
      final span = upto - segStart;
      if (span > 0) {
        // seconds-per-quarter = 60 / bpm; faster tempoFactor → fewer seconds.
        seconds += span * 60.0 / (_breaks[i].bpm * factor);
      }
    }
    return seconds;
  }
}
