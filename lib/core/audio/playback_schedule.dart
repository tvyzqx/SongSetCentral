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

import '../music/score_time.dart';
import '../music/song_score.dart';
import 'voice_sound.dart';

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

  /// The same note, held longer.
  ScheduledNote until(double end) => ScheduledNote(
        startSeconds: startSeconds,
        durationSeconds: end - startSeconds,
        channel: channel,
        program: program,
        key: key,
        velocity: velocity,
      );

  @override
  String toString() =>
      'ScheduledNote(t=$startSeconds, d=$durationSeconds, ch=$channel, '
      'prog=$program, key=$key, vel=$velocity)';
}

/// When a bar sounds.
typedef BarTime = ({int bar, double start, double end});

/// A fully resolved, ready-to-play timeline. [notes] is sorted by onset.
class PlaybackSchedule {
  const PlaybackSchedule({
    required this.notes,
    required this.totalSeconds,
    required this.channelPrograms,
    this.bars = const [],
    this.musicStart = 0,
    this.musicEnd = 0,
    this.a4,
  });

  static const PlaybackSchedule empty =
      PlaybackSchedule(notes: [], totalSeconds: 0, channelPrograms: {});

  final List<ScheduledNote> notes;

  /// End of the last note (seconds); 0 when silent.
  final double totalSeconds;

  /// channel → GM program to select before playback (so each part keeps its
  /// instrument even on a shared channel sequence).
  final Map<int, int> channelPrograms;

  /// The bars in the order they are played, with repeats.
  final List<BarTime> bars;

  /// After the count-in, and the end of the last bar: what is repeated in a
  /// loop, exactly in time.
  final double musicStart;
  final double musicEnd;

  /// For a reference to tune to: plain tones that are exactly right, with this
  /// frequency for A4. The recorded instruments are off by some cents.
  final double? a4;

  bool get isEmpty => notes.isEmpty;

  /// The bar that sounds at [seconds]; null before the music and after it.
  int? barAt(double seconds) {
    var low = 0, high = bars.length - 1;
    while (low <= high) {
      final mid = (low + high) ~/ 2;
      final b = bars[mid];
      if (seconds < b.start) {
        high = mid - 1;
      } else if (seconds >= b.end) {
        low = mid + 1;
      } else {
        return b.bar;
      }
    }
    return null;
  }
}

/// Channel and keys of the count-in: high and low wood block.
const int _clickChannel = 9;
const int _clickHigh = 76;
const int _clickLow = 77;

/// Builds a [PlaybackSchedule] from [score].
///
/// - [visibleParts]: part ids that should sound; null = every part. This is the
///   "solo my voice" / "mute the band" control — pass the current `SongView`
///   visibility.
/// - [tempoFactor]: practice speed; 1.0 = notated tempo, 0.5 = half speed, 2.0 =
///   double speed. Must be > 0.
/// - [defaultBpm]: used when the score carries no tempo map (e.g. `song.bpm`).
/// - [velocity]: note velocity; [velocities] for single parts by id.
/// - [region]: restrict to an inclusive measure range `(fromMeasure, toMeasure)`
///   and re-zero time to its start — the "loop/practise this passage" control.
///   null = the whole score, with its repeats.
/// - [from]: begins at this bar, the first time it comes.
/// - [countIn]: bars of clicks before the music; [countInBeats] quarter notes
///   instead, where a bar is no measure to count in.
/// - [voice]: what sung parts sound like, whatever the file says.
PlaybackSchedule buildPlaybackSchedule(
  SongScore score, {
  Set<String>? visibleParts,
  double tempoFactor = 1.0,
  double defaultBpm = 100,
  int velocity = 80,
  Map<String, int> velocities = const {},
  ({int fromMeasure, int toMeasure})? region,
  int? from,
  int countIn = 0,
  int? countInBeats,
  VoiceSound voice = VoiceSound.piano,
}) {
  final factor = tempoFactor <= 0 ? 1.0 : tempoFactor;
  final parts = [
    for (final p in score.parts)
      if (visibleParts == null || visibleParts.contains(p.id)) p,
  ];
  if (parts.isEmpty) return PlaybackSchedule.empty;

  final count = barCount(score);
  List<int> order;
  if (region != null) {
    final a = region.fromMeasure, b = region.toMeasure;
    order = [
      for (var i = a <= b ? a : b; i <= (a <= b ? b : a); i++)
        if (i >= 0 && i < count) i,
    ];
  } else {
    order = [
      for (final r in playingOrder(score))
        for (var i = r.start; i < r.end; i++) i,
    ];
    final at = from == null ? -1 : order.indexOf(from);
    if (at > 0) order = order.sublist(at);
  }
  if (order.isEmpty) return PlaybackSchedule.empty;

  final tempo = _Tempo(score, defaultBpm, factor);
  final notes = <ScheduledNote>[];
  final channelPrograms = <int, int>{};
  var nextChannel = 0;
  final channels = <String, int>{};
  for (final part in parts) {
    final channel = _channelFor(part, () {
      var c = nextChannel;
      if (c == 9) c = 10; // reserve 9 for percussion
      nextChannel = c + 1;
      return c & 0x0F;
    });
    channels[part.id] = channel;
    channelPrograms.putIfAbsent(
        channel,
        () => ((isSung(part) ? voice.program : null) ??
                part.instrument?.midiProgram ??
                // A voice of a choir that does not say how it sounds.
                (part.kind == PartKind.voice ? 52 : 0))
            .clamp(0, 127));
  }

  var now = 0.0;
  if (countInBeats != null && countInBeats > 0) {
    final length = tempo.seconds(order.first, 0, 1);
    for (var i = 0; i < countInBeats; i++) {
      notes.add(ScheduledNote(
        startSeconds: now,
        durationSeconds: length * 0.4,
        channel: _clickChannel,
        program: 0,
        key: i == 0 ? _clickHigh : _clickLow,
        velocity: 110,
      ));
      now += length;
    }
  } else if (countIn > 0) {
    // In the beat of the first bar; before an upbeat only what is missing to
    // the full bar, after the counted ones.
    final first = order.first;
    final signature = _signature(score, first);
    final beat = 4 / signature.beatType;
    final full = barLength(score, first);
    final missing = full - playedLength(score, first);
    final beats = signature.beats * countIn +
        (missing > 1e-6 ? (missing / beat).round() : 0);
    final length = tempo.seconds(first, 0, beat);
    for (var i = 0; i < beats; i++) {
      notes.add(ScheduledNote(
        startSeconds: now,
        durationSeconds: length * 0.4,
        channel: _clickChannel,
        program: 0,
        key: i % signature.beats == 0 ? _clickHigh : _clickLow,
        velocity: 110,
      ));
      now += length;
    }
  }
  final musicStart = now;

  final bars = <BarTime>[];
  // Notes that are tied into the next bar: made longer there.
  final tied = <(String, int), int>{};
  for (final (n, index) in order.indexed) {
    final length = playedLength(score, index);
    final follows = n > 0 && order[n - 1] == index - 1;
    if (!follows) tied.clear();
    for (final part in parts) {
      final measure = measureAt(part, index);
      if (measure == null) continue;
      final loud = (velocities[part.id] ?? velocity).clamp(0, 127);
      for (final voice in measure.voices) {
        final lengths = eventLengths(voice, barLength(score, index));
        var at = 0.0;
        for (final (i, e) in voice.events.indexed) {
          final quarters = lengths[i];
          if (!e.isRest && !e.grace && loud > 0) {
            final start = now + tempo.seconds(index, 0, at);
            final duration = tempo.seconds(index, at, at + quarters);
            for (final p in e.pitches) {
              final midi = p.midiNote;
              if (midi == null) continue;
              final key = (midi + part.transposeSemitones).clamp(0, 127);
              final id = (part.id, key);
              final before = e.tieStop ? tied.remove(id) : null;
              if (before != null) {
                notes[before] = notes[before].until(start + duration);
                if (e.tieStart) tied[id] = before;
                continue;
              }
              notes.add(ScheduledNote(
                startSeconds: start,
                durationSeconds: duration,
                channel: channels[part.id]!,
                program: channelPrograms[channels[part.id]!]!,
                key: key,
                velocity: loud,
              ));
              if (e.tieStart) tied[id] = notes.length - 1;
            }
          }
          at += quarters;
        }
      }
    }
    final seconds = tempo.seconds(index, 0, length);
    bars.add((bar: index, start: now, end: now + seconds));
    now += seconds;
  }

  if (notes.length <=
      (countIn > 0 || countInBeats != null ? _clicks(notes) : 0)) {
    return PlaybackSchedule.empty;
  }
  notes.sort((a, b) => a.startSeconds != b.startSeconds
      ? a.startSeconds.compareTo(b.startSeconds)
      : a.key.compareTo(b.key));
  final total =
      notes.fold<double>(0, (m, n) => n.endSeconds > m ? n.endSeconds : m);
  return PlaybackSchedule(
    notes: notes,
    totalSeconds: total,
    channelPrograms: channelPrograms,
    bars: bars,
    musicStart: musicStart,
    musicEnd: now,
  );
}

int _clicks(List<ScheduledNote> notes) => notes
    .where((n) =>
        n.channel == _clickChannel &&
        (n.key == _clickHigh || n.key == _clickLow) &&
        n.velocity == 110)
    .length;

TimeSignatureChange _signature(SongScore score, int bar) {
  TimeSignatureChange? found;
  for (final t in score.global.timeSignatures) {
    if (t.measureIndex <= bar) found = t;
  }
  return found == null || found.beatType <= 0 || found.beats <= 0
      ? const TimeSignatureChange(measureIndex: 0, beats: 4, beatType: 4)
      : found;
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

/// How long something lasts, by the tempo marks where it is written: the same
/// bar takes the same time whenever it is played.
class _Tempo {
  _Tempo(SongScore score, double defaultBpm, this.factor)
      : _usual = defaultBpm <= 0 ? 100 : defaultBpm,
        _marks = [
          for (final t in score.global.tempoMap)
            if (t.bpm > 0) t,
        ]..sort((a, b) => a.measureIndex != b.measureIndex
            ? a.measureIndex.compareTo(b.measureIndex)
            : a.beat.compareTo(b.beat));

  final double factor;
  final double _usual;
  final List<TempoChange> _marks;

  /// Seconds from quarter [a] to quarter [b] of a bar.
  double seconds(int bar, double a, double b) {
    if (b <= a) return 0;
    var bpm = _usual;
    var at = a;
    var sum = 0.0;
    for (final t in _marks) {
      if (t.measureIndex > bar) break;
      if (t.measureIndex < bar || t.beat <= a) {
        bpm = t.bpm;
      } else if (t.beat < b) {
        sum += (t.beat - at) * 60 / (bpm * factor);
        at = t.beat;
        bpm = t.bpm;
      }
    }
    return sum + (b - at) * 60 / (bpm * factor);
  }
}
