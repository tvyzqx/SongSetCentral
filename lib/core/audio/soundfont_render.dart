/// Renders scheduled notes with the bundled instruments. Pure Dart, so that it
/// runs in an isolate and in tests.
library;

import 'dart:math' as math;
import 'dart:typed_data';

// Not the package's main library: it also exports a MIDI file reader that does
// not compile to JavaScript.
import 'package:dart_melty_soundfont/synthesizer.dart';
import 'package:dart_melty_soundfont/synthesizer_settings.dart';

import 'playback_schedule.dart';

/// The instrument in `assets/soundfonts/general.sf2` that sounds most like the
/// General MIDI [program]. Keep in step with `tool/soundfont/sf2klein.py`.
int nearestProgram(int program) => switch (program) {
      < 8 => 0, // pianos
      < 16 => 11, // vibraphone, bells
      < 19 => 16, // electric organs
      21 || 22 || 23 => 16, // accordion, harmonica
      < 24 => 19, // church organ
      24 => 24,
      25 => 25,
      < 32 => 27, // electric guitars
      < 40 => 33, // basses
      40 || 41 => 40, // violin, viola
      42 || 43 => 42, // cello, double bass
      45 || 46 => 24, // plucked strings, harp
      47 => 0,
      < 52 => 48, // strings
      < 55 => 52, // choir
      55 => 48,
      56 || 59 => 56, // trumpet
      < 64 => 57, // trombone, tuba, horn, brass
      < 68 => 65, // saxophones
      < 71 => 68, // oboe, bassoon
      71 => 71,
      < 80 => 73, // flutes
      < 88 => 16, // synth leads
      < 104 => 48, // pads
      < 112 => 25, // banjo, koto
      _ => 11,
    };

/// [notes] as 16-bit samples of [totalSeconds]: left and right in turn, or one
/// channel with [mono].
Int16List renderWithSoundfont(
  Uint8List sf2,
  List<ScheduledNote> notes, {
  required Map<int, int> programs,
  required double totalSeconds,
  required int sampleRate,
  bool mono = false,
}) {
  final synth = Synthesizer.loadByteData(
    ByteData.view(sf2.buffer, sf2.offsetInBytes, sf2.lengthInBytes),
    // A little room is enough; without it notes end too dryly.
    SynthesizerSettings(sampleRate: sampleRate, maximumPolyphony: 96),
  );
  programs.forEach((channel, program) {
    if (channel == 9) return;
    synth.processMidiMessage(
        channel: channel,
        command: 0xC0, // program change
        data1: nearestProgram(program),
        data2: 0);
  });

  final frames = (totalSeconds * sampleRate).ceil();
  final left = Float32List(frames), right = Float32List(frames);
  int at(double seconds) => (seconds * sampleRate).round().clamp(0, frames);
  final events = [
    for (final n in notes) ...[
      (frame: at(n.startSeconds), on: true, note: n),
      (frame: at(n.endSeconds), on: false, note: n),
    ],
    // What ends goes first, so that the same key can begin again.
  ]..sort((a, b) =>
      a.frame != b.frame ? a.frame - b.frame : (a.on ? 1 : 0) - (b.on ? 1 : 0));

  var cursor = 0;
  void renderTo(int frame) {
    if (frame <= cursor) return;
    synth.render(Float32List.sublistView(left, cursor, frame),
        Float32List.sublistView(right, cursor, frame));
    cursor = frame;
  }

  for (final e in events) {
    renderTo(e.frame);
    e.on
        ? synth.noteOn(
            channel: e.note.channel,
            key: e.note.key,
            velocity: e.note.velocity)
        : synth.noteOff(channel: e.note.channel, key: e.note.key);
  }
  renderTo(frames);

  // As loud as it goes without ever being cut off; what is meant to be quiet
  // stays quiet.
  var most = 0.0;
  for (var i = 0; i < frames; i++) {
    most = math.max(most, math.max(left[i].abs(), right[i].abs()));
  }
  final scale = most <= 0 ? 0.0 : 0.85 * 32767 / math.max(most, 0.12);
  if (mono) {
    final out = Int16List(frames);
    for (var i = 0; i < frames; i++) {
      out[i] = ((left[i] + right[i]) / 2 * scale).round();
    }
    return out;
  }
  final out = Int16List(frames * 2);
  for (var i = 0; i < frames; i++) {
    out[2 * i] = (left[i] * scale).round();
    out[2 * i + 1] = (right[i] * scale).round();
  }
  return out;
}
