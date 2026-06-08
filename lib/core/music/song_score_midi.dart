/// `SongScore` → Standard MIDI File projection (§5A derived views).
///
/// Unlike `midi_export.dart` (chord-block sketch from ChordPro), this plays the
/// *real* notes: a format-1 SMF with a conductor track (tempo + time signature)
/// and one instrument track per visible part, using each event's actual pitch
/// and [NoteDuration.quarterLength]. Powers "hear/solo/mute my part". Pure so the
/// byte layout stays unit-testable.
library;

import 'dart:typed_data';

import 'song_score.dart';

const int _ppq = 480;

/// Renders [score] to a format-1 SMF, or null when no visible part has a
/// playable pitch. [visibleParts] (ids) restricts which parts sound; null = all.
Uint8List? songScoreToMidi(
  SongScore score,
  {Set<String>? visibleParts, int velocity = 80}) {
  final parts = [
    for (final p in score.parts)
      if (visibleParts == null || visibleParts.contains(p.id)) p,
  ];
  if (parts.isEmpty) return null;

  final bpm = score.global.tempoMap.isEmpty
      ? 100.0
      : score.global.tempoMap.first.bpm;

  final maxIndex = parts.fold<int>(
      -1,
      (m, p) => p.measures.fold(
          m, (mm, me) => me.index > mm ? me.index : mm));
  final starts = _measureStartTicks(score.global.timeSignatures, maxIndex);

  final trackChunks = <List<int>>[_conductorTrack(bpm, score.global)];
  var channel = 0;
  var anyNotes = false;

  for (final part in parts) {
    final ch = _nextChannel(part, () {
      final c = channel;
      channel = (channel + 1) % 16;
      if (channel == 9) channel = 10; // keep 9 for percussion
      return c == 9 ? 10 : c;
    });
    final (chunk, hadNotes) = _partTrack(part, ch, starts, velocity);
    if (hadNotes) anyNotes = true;
    trackChunks.add(chunk);
  }

  if (!anyNotes) return null;

  final bytes = <int>[
    0x4D, 0x54, 0x68, 0x64, // "MThd"
    ..._u32(6),
    ..._u16(1), // format 1
    ..._u16(trackChunks.length),
    ..._u16(_ppq),
    for (final chunk in trackChunks) ...chunk,
  ];
  return Uint8List.fromList(bytes);
}

/// Percussion-ish parts go to channel 9; everything else takes the next channel.
int _nextChannel(Part part, int Function() next) {
  final name = part.name.toLowerCase();
  if (name.contains('drum') || name.contains('perc')) return 9;
  return next();
}

List<int> _conductorTrack(double bpm, GlobalTimeline global) {
  final track = <int>[];
  final usPerQuarter = (60000000 / (bpm <= 0 ? 100 : bpm)).round();
  track
    ..addAll(_vlq(0))
    ..addAll([
      0xFF, 0x51, 0x03,
      (usPerQuarter >> 16) & 0xFF,
      (usPerQuarter >> 8) & 0xFF,
      usPerQuarter & 0xFF,
    ]);

  if (global.timeSignatures.isNotEmpty) {
    final ts = global.timeSignatures.first;
    final denomPow = _log2(ts.beatType);
    track
      ..addAll(_vlq(0))
      ..addAll([0xFF, 0x58, 0x04, ts.beats & 0xFF, denomPow & 0xFF, 24, 8]);
  }

  track
    ..addAll(_vlq(0))
    ..addAll([0xFF, 0x2F, 0x00]);
  return _chunk(track);
}

(List<int>, bool) _partTrack(
  Part part,
  int channel,
  List<int> starts,
  int velocity,
) {
  final events = <_Ev>[];
  var order = 0;
  void emit(int tick, List<int> bytes) =>
      events.add(_Ev(tick < 0 ? 0 : tick, order++, bytes));

  // Track name + program change at tick 0.
  final name = _ascii(part.name);
  if (name.isNotEmpty) emit(0, [0xFF, 0x03, ..._vlq(name.length), ...name]);
  final program = part.instrument?.midiProgram;
  if (program != null) emit(0, [0xC0 | channel, program & 0x7F]);

  var hadNotes = false;
  for (final measure in part.measures) {
    final startTick =
        measure.index < starts.length ? starts[measure.index] : 0;
    for (final voice in measure.voices) {
      var cursor = startTick;
      for (final e in voice.events) {
        final durTicks = (e.duration.quarterLength * _ppq).round();
        if (!e.isRest) {
          for (final p in e.pitches) {
            final midi = p.midiNote;
            if (midi == null) continue;
            final n = (midi + part.transposeSemitones).clamp(0, 127);
            emit(cursor, [0x90 | channel, n, velocity & 0x7F]);
            emit(cursor + durTicks, [0x80 | channel, n, 0]);
            hadNotes = true;
          }
        }
        cursor += durTicks;
      }
    }
  }

  // Stable sort by (tick, insertion order) so simultaneous on/off keep order.
  events.sort((a, b) => a.tick != b.tick ? a.tick - b.tick : a.order - b.order);

  final track = <int>[];
  var last = 0;
  for (final ev in events) {
    track
      ..addAll(_vlq(ev.tick - last))
      ..addAll(ev.bytes);
    last = ev.tick;
  }
  track
    ..addAll(_vlq(0))
    ..addAll([0xFF, 0x2F, 0x00]);
  return (_chunk(track), hadNotes);
}

/// Absolute start tick for each measure index `0..maxIndex`, honouring time
/// signature changes from [timeSignatures].
List<int> _measureStartTicks(List<TimeSignatureChange> timeSignatures, int maxIndex) {
  final starts = <int>[];
  var tick = 0;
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
    starts.add(tick);
    final quarters = beats * 4 / (beatType <= 0 ? 4 : beatType);
    tick += (quarters * _ppq).round();
  }
  return starts;
}

class _Ev {
  _Ev(this.tick, this.order, this.bytes);
  final int tick;
  final int order;
  final List<int> bytes;
}

List<int> _chunk(List<int> track) => [
      0x4D, 0x54, 0x72, 0x6B, // "MTrk"
      ..._u32(track.length),
      ...track,
    ];

List<int> _ascii(String s) => [
      for (final c in s.codeUnits)
        if (c >= 0x20 && c < 0x7F) c,
    ];

int _log2(int v) {
  var n = v;
  var p = 0;
  while (n > 1) {
    n >>= 1;
    p++;
  }
  return p;
}

List<int> _vlq(int value) {
  var v = value < 0 ? 0 : value;
  final out = <int>[v & 0x7F];
  v >>= 7;
  while (v > 0) {
    out.add((v & 0x7F) | 0x80);
    v >>= 7;
  }
  return out.reversed.toList();
}

List<int> _u16(int v) => [(v >> 8) & 0xFF, v & 0xFF];
List<int> _u32(int v) =>
    [(v >> 24) & 0xFF, (v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF];
