import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/features/practice/vocal/vocal_exercise.dart';
import 'package:songsetcentral/features/practice/vocal/vocal_exercise_generator.dart';
import 'package:songsetcentral/features/practice/vocal/vocal_range.dart';

List<int> _midiNotes(SongScore s) => [
      for (final p in s.parts)
        for (final m in p.measures)
          for (final v in m.voices)
            for (final e in v.events)
              for (final pitch in e.pitches) pitch.midiNote!,
    ];

void main() {
  group('VocalRange', () {
    test('keeps low <= high (swaps if inverted)', () {
      final r = VocalRange(lowMidi: 72, highMidi: 48);
      expect(r.lowMidi, 48);
      expect(r.highMidi, 72);
      expect(r.semitones, 24);
    });

    test('noteName maps MIDI to pitch + octave', () {
      expect(noteName(60), 'C4');
      expect(noteName(48), 'C3');
      expect(noteName(69), 'A4');
    });

    test('JSON round-trips', () {
      final r = VocalRange(lowMidi: 50, highMidi: 70);
      expect(VocalRange.fromJson(r.toJson()), r);
    });
  });

  group('generateVocalExercise', () {
    final range = VocalRange(lowMidi: 60, highMidi: 72); // C4–C5

    test('a normal exercise stays within the range', () {
      const ex = VocalExercise(
        id: 'x',
        pattern: [0, 2, 4, 2, 0],
        shape: ExerciseShape.scale,
      );
      final score = generateVocalExercise(ex, range);
      final notes = _midiNotes(score);
      expect(notes, isNotEmpty);
      expect(notes.reduce((a, b) => a < b ? a : b), greaterThanOrEqualTo(60));
      expect(notes.reduce((a, b) => a > b ? a : b), lessThanOrEqualTo(72));
    });

    test('first repetition starts at the bottom of the range', () {
      const ex = VocalExercise(
        id: 'x',
        pattern: [0, 4, 7],
        shape: ExerciseShape.arpeggio,
        roundTrip: false,
      );
      final score = generateVocalExercise(ex, range);
      // first measure, first event, first pitch == range low (patternMin 0).
      final first = score.parts.first.measures.first.voices.first.events.first;
      expect(first.pitches.first.midiNote, 60);
    });

    test('round trip ascends then descends (palindrome of starts)', () {
      const ex = VocalExercise(
        id: 'x',
        pattern: [0],
        shape: ExerciseShape.sustain,
        noteBase: 'quarter',
      );
      // C4..C5 by semitone, up then down → 13 up + 12 down = 25 measures.
      final score = generateVocalExercise(ex, range);
      final starts = [
        for (final m in score.parts.first.measures)
          m.voices.first.events.first.pitches.first.midiNote!,
      ];
      expect(starts.first, 60);
      expect(starts.reduce((a, b) => a > b ? a : b), 72);
      expect(starts.last, 60);
      expect(starts, equals(starts.reversed.toList())); // palindrome
    });

    test('range-builder (top) pushes above the stored top', () {
      const normal = VocalExercise(
        id: 'n',
        pattern: [0, 4, 7],
        shape: ExerciseShape.arpeggio,
      );
      const stretch = VocalExercise(
        id: 's',
        pattern: [0, 4, 7],
        shape: ExerciseShape.arpeggio,
        extend: RangeExtend.top,
      );
      final top = _midiNotes(generateVocalExercise(normal, range))
          .reduce((a, b) => a > b ? a : b);
      final stretchedTop = _midiNotes(
              generateVocalExercise(stretch, range, stretchSemitones: 3))
          .reduce((a, b) => a > b ? a : b);
      expect(stretchedTop, greaterThan(top));
      expect(stretchedTop, equals(72 + 3)); // pushed exactly 3 above
    });

    test('range-builder (bottom) pushes below the stored bottom', () {
      const stretch = VocalExercise(
        id: 's',
        pattern: [0, 2, 4],
        shape: ExerciseShape.scale,
        extend: RangeExtend.bottom,
      );
      final low = _midiNotes(
              generateVocalExercise(stretch, range, stretchSemitones: 2))
          .reduce((a, b) => a < b ? a : b);
      expect(low, 60 - 2);
    });

    test('time signature matches the pattern length and note value', () {
      const ex = VocalExercise(
        id: 'x',
        pattern: [0, 2, 4, 5, 7, 5, 4, 2, 0], // 9 notes
        shape: ExerciseShape.scale,
        noteBase: 'eighth',
      );
      final ts = generateVocalExercise(ex, range).global.timeSignatures.first;
      expect(ts.beats, 9);
      expect(ts.beatType, 8);
    });

    test('respects maxRepetitions', () {
      const ex = VocalExercise(
        id: 'x',
        pattern: [0],
        shape: ExerciseShape.sustain,
      );
      final score = generateVocalExercise(
        ex,
        VocalRange(lowMidi: 36, highMidi: 84),
        maxRepetitions: 10,
      );
      expect(score.parts.first.measures.length, 10);
    });

    test('narrow range still yields at least one repetition', () {
      const ex = VocalExercise(
        id: 'x',
        pattern: [0, 4, 7, 12],
        shape: ExerciseShape.arpeggio,
      );
      final tiny = VocalRange(lowMidi: 60, highMidi: 61); // narrower than pattern
      final score = generateVocalExercise(ex, tiny);
      expect(score.parts.first.measures, isNotEmpty);
    });

    test('scoreMidiSpan reports the exercise extent', () {
      const ex = VocalExercise(
        id: 'x',
        pattern: [0, 12],
        shape: ExerciseShape.leap,
        roundTrip: false,
      );
      final score = generateVocalExercise(ex, range);
      final span = scoreMidiSpan(score)!;
      expect(span.low, 60);
      expect(span.high, 72);
    });

    test('catalog has both normal and range-builder exercises', () {
      expect(kVocalExercises.any((e) => !e.isRangeBuilder), isTrue);
      expect(kVocalExercises.any((e) => e.isRangeBuilder), isTrue);
      // every id is unique
      final ids = kVocalExercises.map((e) => e.id).toSet();
      expect(ids.length, kVocalExercises.length);
    });
  });
}
