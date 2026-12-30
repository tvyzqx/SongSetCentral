/// Singing along with one part of a score: which note comes when, and whether
/// it was sung. No sound and no widgets, so all of it can be tested.
library;

import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/music/score_time.dart';
import 'package:songsetcentral/core/music/song_score.dart';

/// One note to sing, in seconds from the start of the schedule.
class SingNote {
  const SingNote({
    required this.midi,
    required this.start,
    required this.end,
    required this.bar,
    this.text = '',
  });

  final int midi;
  final double start;
  final double end;

  /// Counted from 0.
  final int bar;
  final String text;
}

/// The notes of [partId] one after the other; of a chord the highest one.
/// [schedule] is made of this part alone.
List<SingNote> singNotes(
    SongScore score, String partId, PlaybackSchedule schedule) {
  final part = score.partById(partId);
  if (part == null) return const [];
  final notes = <({int midi, double start, double end})>[];
  for (final n in schedule.notes) {
    if (n.startSeconds < schedule.musicStart - 1e-6 || n.channel == 9) continue;
    final last = notes.lastOrNull;
    if (last != null && (n.startSeconds - last.start).abs() < 1e-4) {
      // Sorted by pitch within one moment.
      notes.last = (midi: n.key, start: last.start, end: n.endSeconds);
    } else {
      if (last != null && last.end > n.startSeconds) {
        notes.last = (midi: last.midi, start: last.start, end: n.startSeconds);
      }
      notes.add((midi: n.key, start: n.startSeconds, end: n.endSeconds));
    }
  }

  final out = <SingNote>[];
  final times = <int, int>{}; // how often a bar has come
  var i = 0;
  for (final b in schedule.bars) {
    final time = times[b.bar] = (times[b.bar] ?? 0) + 1;
    final here = <({int midi, double start, double end})>[];
    while (i < notes.length && notes[i].start < b.end - 1e-6) {
      here.add(notes[i++]);
    }
    final texts = _texts(part, b.bar, time);
    for (final (n, note) in here.indexed) {
      out.add(SingNote(
        midi: note.midi,
        start: note.start,
        end: note.end,
        bar: b.bar,
        // Only when they surely belong together.
        text: texts.length == here.length ? texts[n] : '',
      ));
    }
  }
  return out;
}

/// The syllables of a bar, one for every note that begins in it.
List<String> _texts(Part part, int bar, int verse) {
  final measure = measureAt(part, bar);
  if (measure == null || measure.voices.isEmpty) return const [];
  return [
    for (final e in measure.voices.first.events)
      if (!e.isRest && !e.grace && !e.tieStop && e.pitches.isNotEmpty)
        (e.lyrics.where((l) => l.verse == verse).firstOrNull ??
                    e.lyrics.firstOrNull)
                ?.text ??
            '',
  ];
}

/// Only the clicks of the count-in.
PlaybackSchedule clicksOf(PlaybackSchedule s) {
  final clicks = [
    for (final n in s.notes)
      if (n.startSeconds < s.musicStart - 1e-6) n,
  ];
  return PlaybackSchedule(
    notes: clicks,
    totalSeconds: clicks.lastOrNull?.endSeconds ?? 0,
    channelPrograms: const {},
  );
}

/// Time to breathe between two phrases, or the count-in; [next] is the note
/// after it.
typedef Breath = ({double start, double end, int next});

/// Where nothing is to be sung for at least [least] seconds, from the start of
/// the clock on.
List<Breath> breathsOf(List<SingNote> notes, {double least = 0.6}) {
  final out = <Breath>[];
  var from = 0.0;
  for (final n in notes) {
    if (n.start - from >= least) {
      out.add((start: from, end: n.start, next: n.midi));
    }
    if (n.end > from) from = n.end;
  }
  return out;
}

/// What sounds while an exercise is done: the count-in, with [guide] the notes
/// as well, and with [cue] softly the next first note before it has to be
/// sung. [volume] (0 to 1) is that of the notes, not of the count-in.
PlaybackSchedule soundsOf(
  PlaybackSchedule s,
  List<Breath> breaths, {
  required bool guide,
  required bool cue,
  required double volume,
}) {
  // The upper half of the scale is what is well heard on a phone.
  final loud = (28 + 99 * volume.clamp(0.0, 1.0)).round();
  ScheduledNote note(ScheduledNote n) => ScheduledNote(
        startSeconds: n.startSeconds,
        durationSeconds: n.durationSeconds,
        channel: n.channel,
        program: n.program,
        key: n.key,
        velocity: loud,
      );
  final clicks = clicksOf(s).notes;
  final tone = s.notes.where((n) => n.startSeconds >= s.musicStart - 1e-6);
  final channel = tone.firstOrNull?.channel ?? 0;
  final program = tone.firstOrNull?.program ?? 0;
  final notes = [
    ...clicks,
    if (guide)
      for (final n in tone) note(n),
    if (cue)
      for (final b in breaths)
        // In the last half, with a little silence before the voice begins.
        if ((b.end - b.start) / 2 case final half)
          ScheduledNote(
            startSeconds: b.end - (half > 1.2 ? 1.2 : half),
            durationSeconds: (half > 1.2 ? 1.2 : half) * 0.8,
            channel: channel,
            program: program,
            key: b.next,
            velocity: loud,
          ),
  ]..sort((a, b) => a.startSeconds.compareTo(b.startSeconds));
  return PlaybackSchedule(
    notes: notes,
    totalSeconds:
        notes.fold(0, (m, n) => n.endSeconds > m ? n.endSeconds : m),
    channelPrograms: {if (guide || cue) channel: program},
    bars: s.bars,
    musicStart: s.musicStart,
    musicEnd: s.musicEnd,
  );
}

/// [sounds] for beginning at [from] instead of the first note: the clicks of
/// the count-in stand right before it, and what comes earlier is silent. It is
/// played from `from - musicStart` on.
PlaybackSchedule soundsFrom(PlaybackSchedule sounds, double from) {
  final lead = from - sounds.musicStart;
  final notes = [
    for (final n in sounds.notes)
      if (n.startSeconds >= from - 1e-6)
        n
      else if (n.channel == 9 && n.startSeconds < sounds.musicStart - 1e-6)
        ScheduledNote(
          startSeconds: n.startSeconds + lead,
          durationSeconds: n.durationSeconds,
          channel: n.channel,
          program: n.program,
          key: n.key,
          velocity: n.velocity,
        ),
  ]..sort((a, b) => a.startSeconds.compareTo(b.startSeconds));
  return PlaybackSchedule(
    notes: notes,
    totalSeconds:
        notes.fold(0, (m, n) => n.endSeconds > m ? n.endSeconds : m),
    channelPrograms: sounds.channelPrograms,
    bars: sounds.bars,
    musicStart: sounds.musicStart,
    musicEnd: sounds.musicEnd,
  );
}

/// In which octave a voice is drawn, so that it is seen among the notes. Stays
/// in it: the picture of the voice must not leap with every note that comes.
class VoiceOctave {
  int? _by;
  int _elsewhere = 0;

  /// So many moments (23 ms) the voice is nearer in another octave.
  static const _patience = 12;

  /// Where [midi] is drawn while [near] is to be sung.
  double place(double midi, int? near) {
    if (near != null) {
      final nearest = -((midi - near) / 12).round() * 12;
      final by = _by ??= nearest;
      if ((midi + by - near).abs() <= 7) {
        _elsewhere = 0;
      } else if (++_elsewhere >= _patience) {
        _by = nearest;
        _elsewhere = 0;
      }
    }
    return midi + (_by ?? 0);
  }
}

/// How far [heard] is from [target] in semitones, negative = too low. With
/// [anyOctave] the nearest octave counts: men sing most melodies lower.
double singDistance(double heard, int target, {bool anyOctave = true}) {
  final d = heard - target;
  return anyOctave ? d - (d / 12).round() * 12 : d;
}

/// As near as a choir needs it: well within the note, with some vibrato.
const double singTolerance = 0.6;

enum SungState { open, sung, missed }

/// Keeps count while the song goes on in time.
class SingScore {
  SingScore(this.notes, {this.anyOctave = true, this.delay = 0.1})
      : _right = List.filled(notes.length, 0),
        _all = List.filled(notes.length, 0),
        states = List.filled(notes.length, SungState.open);

  final List<SingNote> notes;
  final bool anyOctave;

  /// Seconds from singing until it is heard here.
  final double delay;
  final List<int> _right;
  final List<int> _all;
  final List<SungState> states;
  int _at = 0;

  /// The first note since the last [jump].
  int _since = 0;
  final List<({double time, double? midi})> _log = [];

  /// So much of a note has to be right; its beginning is never quite clean.
  static const _share = 0.5;

  /// The note at [time]; null in a rest.
  int? noteAt(double time) {
    for (var i = _at; i < notes.length && notes[i].start <= time; i++) {
      if (time < notes[i].end) return i;
    }
    return null;
  }

  void hear(double time, double? midi) {
    _log.add((time: time, midi: midi));
    final then = time - delay;
    advance(time);
    final i = noteAt(then);
    if (i == null) return;
    _all[i]++;
    if (midi != null &&
        singDistance(midi, notes[i].midi, anyOctave: anyOctave).abs() <=
            singTolerance) {
      _right[i]++;
    }
  }

  /// Goes on at another place: from there on everything counts anew, and what
  /// is left out stays open.
  void jump(double time) {
    final i = notes.indexWhere((n) => n.start >= time - 0.1);
    _at = _since = i < 0 ? notes.length : i;
    for (var k = _at; k < notes.length; k++) {
      states[k] = SungState.open;
      _right[k] = _all[k] = 0;
    }
    _log.clear();
  }

  /// Notes that are over get their result.
  void advance(double time) {
    while (_at < notes.length && notes[_at].end <= time - delay) {
      _close(_at++);
    }
  }

  /// The end; without [all] what has not come yet stays open.
  void finish({bool all = true}) {
    while (all && _at < notes.length) {
      _close(_at++);
    }
  }

  /// Nobody knows how long a microphone takes, and with some headphones it is a
  /// third of a second. Tries what was heard against every delay and takes the
  /// one that fits best; that many notes do not fit by chance. Gives the delay.
  double settle() {
    final over = states.lastIndexWhere((s) => s != SungState.open);
    var best = this;
    if (over - _since < 7) return delay;
    ({int sung, int right}) fit(SingScore s) {
      var sung = 0, right = 0;
      for (var i = _since; i <= over; i++) {
        if (s.states[i] == SungState.sung) sung++;
        right += s._right[i];
      }
      return (sung: sung, right: right);
    }

    var most = fit(this);
    for (var d = 0.0; d < 0.46; d += 0.02) {
      final other = SingScore(notes, anyOctave: anyOctave, delay: d)
        .._at = _since;
      for (final h in _log) {
        other.hear(h.time, h.midi);
      }
      while (other._at <= over) {
        other._close(other._at++);
      }
      // By what fits longest, not by what is just enough: the voice is drawn
      // by it, too. A little more is no reason to change what is known.
      final now = fit(other);
      if (now.sung >= most.sung &&
          now.right > (best == this ? most.right * 1.05 : most.right)) {
        most = now;
        best = other;
      }
    }
    if (best == this || most.sung * 2 < over + 1 - _since) return delay;
    for (var i = _since; i <= over; i++) {
      states[i] = best.states[i];
    }
    return best.delay;
  }

  void _close(int i) => states[i] =
      _all[i] > 0 && _right[i] / _all[i] >= _share
          ? SungState.sung
          : SungState.missed;
}

/// Note by note: goes on when a note has been held.
class SingSteps {
  SingSteps(this.notes, {this.anyOctave = true, this.hold = 5})
      : states = List.filled(notes.length, SungState.open);

  final List<SingNote> notes;
  final bool anyOctave;

  /// So many moments in a row (one is about 23 ms).
  final int hold;
  final List<SungState> states;
  int at = 0;
  int _held = 0;

  bool get done => at >= notes.length;

  /// Whether the note was reached now.
  bool hear(double? midi) {
    if (done) return false;
    final right = midi != null &&
        singDistance(midi, notes[at].midi, anyOctave: anyOctave).abs() <=
            singTolerance;
    _held = right ? _held + 1 : 0;
    if (_held < hold) return false;
    _go(SungState.sung);
    return true;
  }

  /// Goes on with note [i]; from there on everything is open again.
  void jump(int i) {
    at = i.clamp(0, notes.length - 1);
    states.fillRange(at, states.length, SungState.open);
    _held = 0;
  }

  void skip() {
    if (!done) _go(SungState.missed);
  }

  void _go(SungState state) {
    states[at++] = state;
    _held = 0;
  }
}

/// How much was sung, and the bars (from 0) that need another try.
({int sung, int all, List<int> bars}) singResult(
    List<SingNote> notes, List<SungState> states) {
  var sung = 0, all = 0;
  final bars = <int>{};
  for (final (i, s) in states.indexed) {
    if (s == SungState.open) continue;
    all++;
    if (s == SungState.sung) {
      sung++;
    } else {
      bars.add(notes[i].bar);
    }
  }
  return (sung: sung, all: all, bars: bars.toList()..sort());
}

/// "3–5, 8" for bars counted from 0.
String barList(List<int> bars) {
  final out = <String>[];
  for (var i = 0; i < bars.length; i++) {
    var j = i;
    while (j + 1 < bars.length && bars[j + 1] == bars[j] + 1) {
      j++;
    }
    out.add(i == j ? '${bars[i] + 1}' : '${bars[i] + 1}–${bars[j] + 1}');
    i = j;
  }
  return out.join(', ');
}

/// The lowest and highest sounding note of a part; null without notes.
({int low, int high})? partSpan(SongScore score, String partId) {
  final part = score.partById(partId);
  if (part == null) return null;
  int? low, high;
  for (final m in part.measures) {
    for (final v in m.voices) {
      for (final e in v.events) {
        if (e.isRest) continue;
        for (final p in e.pitches) {
          final midi = p.midiNote;
          if (midi == null) continue;
          final n = midi + part.transposeSemitones;
          if (low == null || n < low) low = n;
          if (high == null || n > high) high = n;
        }
      }
    }
  }
  return low == null ? null : (low: low, high: high!);
}

/// Whether a part lies in someone's range. [move] is the fewest semitones that
/// make it fit; null when nothing does, because it spans more than the voice.
typedef RangeFit = ({bool fits, int tooHigh, int tooLow, int? move});

/// Whole octaves count as fitting when [anyOctave]: a man sings a melody for
/// women an octave lower without thinking about it.
RangeFit rangeFit(({int low, int high}) part, ({int low, int high}) voice,
    {bool anyOctave = true}) {
  RangeFit at(int octave) {
    final low = part.low + octave * 12, high = part.high + octave * 12;
    final tooHigh = high > voice.high ? high - voice.high : 0;
    final tooLow = low < voice.low ? voice.low - low : 0;
    return (
      fits: tooHigh == 0 && tooLow == 0,
      tooHigh: tooHigh,
      tooLow: tooLow,
      move: tooHigh > 0 && tooLow > 0 ||
              part.high - part.low > voice.high - voice.low
          ? null
          : tooLow - tooHigh,
    );
  }

  final own = at(0);
  if (own.fits || !anyOctave) return own;
  RangeFit best = own;
  int off(RangeFit f) => f.tooHigh + f.tooLow;
  for (final octave in [-1, 1, -2, 2]) {
    final f = at(octave);
    if (off(f) < off(best)) best = f;
  }
  return best;
}
