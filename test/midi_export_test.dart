import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/midi_export.dart';
import 'package:songsetcentral/core/music/midi_file.dart';

void main() {
  group('chordIntervals', () {
    test('triads', () {
      expect(chordIntervals(''), [0, 4, 7]); // major
      expect(chordIntervals('m'), [0, 3, 7]); // minor
      expect(chordIntervals('dim'), [0, 3, 6]);
      expect(chordIntervals('aug'), [0, 4, 8]);
      expect(chordIntervals('sus4'), [0, 5, 7]);
      expect(chordIntervals('sus2'), [0, 2, 7]);
    });

    test('sevenths distinguish minor7 / dom7 / maj7', () {
      expect(chordIntervals('m7'), [0, 3, 7, 10]);
      expect(chordIntervals('7'), [0, 4, 7, 10]);
      expect(chordIntervals('maj7'), [0, 4, 7, 11]);
    });
  });

  group('chordToMidiNotes', () {
    test('C major triad at C3', () {
      expect(chordToMidiNotes('C'), [48, 52, 55]);
    });

    test('A minor triad', () {
      // A = pitch class 9 → 57, 60, 64
      expect(chordToMidiNotes('Am'), [57, 60, 64]);
    });

    test('slash chord prepends an octave-down bass', () {
      // D/F# → bass F#(pc6)=42, then D triad 50,54,57
      expect(chordToMidiNotes('D/F#'), [42, 50, 54, 57]);
    });

    test('unrecognised token yields no notes', () {
      expect(chordToMidiNotes('xyz'), isEmpty);
      expect(chordToMidiNotes(''), isEmpty);
    });
  });

  group('buildChordMidi', () {
    test('produces a valid format-0 SMF the reader can parse back', () {
      final bytes = buildChordMidi(
        chordNotes: [
          chordToMidiNotes('C'),
          chordToMidiNotes('G'),
          chordToMidiNotes('Am'),
          chordToMidiNotes('F'),
        ],
        bpm: 120,
        ppq: 480,
        trackName: 'Test',
      );
      final info = MidiFileInfo.parse(bytes);
      expect(info, isNotNull);
      expect(info!.format, 0);
      expect(info.trackCount, 1);
      expect(info.ticksPerBeat, 480);
      expect(info.bpm, closeTo(120, 0.5));
      expect(info.trackNames, contains('Test'));
    });
  });

  group('songChordProToMidi', () {
    test('extracts chords from a ChordPro body', () {
      const body = '{title: Demo}\n[C]Twin[G]kle [Am]twin[F]kle';
      final bytes = songChordProToMidi(body, bpm: 90, title: 'Demo');
      expect(bytes, isNotNull);
      final info = MidiFileInfo.parse(bytes!);
      expect(info!.bpm, closeTo(90, 0.5));
    });

    test('returns null when there are no chords', () {
      expect(songChordProToMidi('just some lyrics, no chords'), isNull);
    });
  });
}
