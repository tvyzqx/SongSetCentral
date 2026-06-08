import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/midi_file.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_midi.dart';

SongScore _twoPartScore() => const SongScore(
      global: GlobalTimeline(
        tempoMap: [TempoChange(measureIndex: 0, bpm: 120)],
        timeSignatures: [TimeSignatureChange(measureIndex: 0, beats: 3, beatType: 4)],
      ),
      parts: [
        Part(id: 'v', name: 'Voice', instrument: Instrument(midiProgram: 52), measures: [
          Measure(index: 0, voices: [
            Voice(events: [
              MusicEvent(
                duration: NoteDuration(base: 'quarter'),
                pitches: [Pitch(step: 'C', octave: 4)],
              ),
              MusicEvent(duration: NoteDuration(base: 'quarter')), // rest
              MusicEvent(
                type: EventType.chord,
                duration: NoteDuration(base: 'quarter'),
                pitches: [Pitch(step: 'E', octave: 4), Pitch(step: 'G', octave: 4)],
              ),
            ]),
          ]),
        ]),
        Part(id: 'g', name: 'Guitar', transposeSemitones: -12, measures: [
          Measure(index: 0, voices: [
            Voice(events: [
              MusicEvent(
                duration: NoteDuration(base: 'half'),
                pitches: [Pitch(step: 'C', octave: 4)],
              ),
            ]),
          ]),
        ]),
      ],
    );

void main() {
  group('songScoreToMidi', () {
    test('returns null when nothing is playable', () {
      expect(songScoreToMidi(const SongScore()), isNull);
      expect(
        songScoreToMidi(const SongScore(parts: [
          Part(id: 'x', name: 'X', measures: [
            Measure(index: 0, voices: [
              Voice(events: [MusicEvent(duration: NoteDuration(base: 'quarter'))]),
            ]),
          ]),
        ])),
        isNull,
      );
    });

    test('builds a format-1 file: conductor + one track per part', () {
      final bytes = songScoreToMidi(_twoPartScore())!;
      final info = MidiFileInfo.parse(bytes)!;
      expect(info.format, 1);
      expect(info.trackCount, 3); // conductor + 2 parts
      expect(info.ticksPerBeat, 480);
      expect(info.bpm, 120);
      expect(info.timeSignature, '3/4');
      expect(info.trackNames, containsAll(['Voice', 'Guitar']));
    });

    test('emits note-on/off for real pitches (incl. chords)', () {
      final bytes = songScoreToMidi(_twoPartScore())!;
      // Channel-0 note-on for the voice's first note (C4 = 60).
      var foundC4On = false;
      var foundEOn = false;
      for (var i = 0; i + 2 < bytes.length; i++) {
        if (bytes[i] == 0x90 && bytes[i + 1] == 60) foundC4On = true;
        if (bytes[i] == 0x90 && bytes[i + 1] == 64) foundEOn = true;
      }
      expect(foundC4On, isTrue);
      expect(foundEOn, isTrue); // chord member E4
    });

    test('applies part transposition to sounding pitch', () {
      final bytes = songScoreToMidi(_twoPartScore())!;
      // Guitar plays written C4 (60) at -12 ⇒ sounding C3 (48) on channel 1.
      var found = false;
      for (var i = 0; i + 2 < bytes.length; i++) {
        if (bytes[i] == 0x91 && bytes[i + 1] == 48) found = true;
      }
      expect(found, isTrue);
    });

    test('visibleParts restricts the rendered tracks', () {
      final bytes = songScoreToMidi(_twoPartScore(), visibleParts: {'v'})!;
      final info = MidiFileInfo.parse(bytes)!;
      expect(info.trackCount, 2); // conductor + voice only
      expect(info.trackNames, contains('Voice'));
      expect(info.trackNames.contains('Guitar'), isFalse);
    });

    test('percussion parts route to channel 9', () {
      const score = SongScore(parts: [
        Part(id: 'd', name: 'Drums', measures: [
          Measure(index: 0, voices: [
            Voice(events: [
              MusicEvent(
                duration: NoteDuration(base: 'quarter'),
                pitches: [Pitch(step: 'C', octave: 2)],
              ),
            ]),
          ]),
        ]),
      ]);
      final bytes = songScoreToMidi(score)!;
      var onChannel9 = false;
      for (var i = 0; i + 2 < bytes.length; i++) {
        if (bytes[i] == 0x99 && bytes[i + 1] == 36) onChannel9 = true;
      }
      expect(onChannel9, isTrue);
    });
  });
}
