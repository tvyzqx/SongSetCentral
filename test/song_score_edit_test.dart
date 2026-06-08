import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_edit.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';

SongScore _score() => const SongScore(parts: [
      Part(id: 'p', name: 'P', measures: [
        Measure(index: 0, voices: [
          Voice(events: [
            MusicEvent(pitches: [Pitch(step: 'C', octave: 4)]),
            MusicEvent(type: EventType.rest),
          ]),
        ]),
      ]),
    ]);

ScoreAddress _at(int e) =>
    ScoreAddress(partIndex: 0, measureIndex: 0, voiceIndex: 0, eventIndex: e);

MusicEvent _event(SongScore s, int e) =>
    s.parts[0].measures[0].voices[0].events[e];

void main() {
  group('pitchFromMidi', () {
    test('C4 = 60, sharps', () {
      expect(pitchFromMidi(60).step, 'C');
      expect(pitchFromMidi(60).octave, 4);
      final cs = pitchFromMidi(61);
      expect(cs.step, 'C');
      expect(cs.alter, 1);
    });
  });

  group('transposeEvent', () {
    test('shifts pitch up a semitone', () {
      final out = transposeEvent(_score(), _at(0), 1);
      final p = _event(out, 0).pitches.single;
      expect(p.step, 'C');
      expect(p.alter, 1);
    });

    test('octave up keeps step, bumps octave', () {
      final out = transposeEvent(_score(), _at(0), 12);
      expect(_event(out, 0).pitches.single.octave, 5);
    });

    test('does not mutate the original (immutability)', () {
      final s = _score();
      transposeEvent(s, _at(0), 5);
      expect(_event(s, 0).pitches.single.alter, 0);
    });
  });

  test('setEventPitches turns a rest into a note', () {
    final out = setEventPitches(_score(), _at(1), [const Pitch(step: 'G', octave: 4)]);
    expect(_event(out, 1).isRest, isFalse);
    expect(_event(out, 1).pitches.single.step, 'G');
  });

  test('setEventDuration changes the rhythm', () {
    final out = setEventDuration(
        _score(), _at(0), const NoteDuration(base: 'eighth', dots: 1));
    expect(_event(out, 0).duration.base, 'eighth');
    expect(_event(out, 0).duration.dots, 1);
  });

  test('toggleRest flips note <-> rest', () {
    final out = toggleRest(_score(), _at(0));
    expect(_event(out, 0).isRest, isTrue);
    expect(toggleRest(out, _at(0)).parts[0].measures[0].voices[0].events[0].isRest,
        isFalse);
  });

  test('deleteEvent removes it', () {
    final out = deleteEvent(_score(), _at(0));
    expect(out.parts[0].measures[0].voices[0].events.length, 1);
    expect(_event(out, 0).isRest, isTrue);
  });

  test('insertEventAfter places a new event', () {
    final out = insertEventAfter(
        _score(), _at(0), const MusicEvent(pitches: [Pitch(step: 'E', octave: 4)]));
    expect(out.parts[0].measures[0].voices[0].events.length, 3);
    expect(_event(out, 1).pitches.single.step, 'E');
  });

  test('appendEvent adds to the end of a voice', () {
    final out = appendEvent(_score(), 0, 0, 0,
        const MusicEvent(pitches: [Pitch(step: 'A', octave: 4)]));
    final events = out.parts[0].measures[0].voices[0].events;
    expect(events.length, 3);
    expect(events.last.pitches.single.step, 'A');
  });

  test('appendMeasure adds an empty measure with the next index', () {
    final out = appendMeasure(_score(), 0);
    expect(out.parts[0].measures.length, 2);
    expect(out.parts[0].measures.last.index, 1);
  });

  test('out-of-range address is a no-op', () {
    final s = _score();
    expect(deleteEvent(s, _at(9)).parts[0].measures[0].voices[0].events.length, 2);
  });

  test('edits resolve through the SVG-id hit-testing address', () {
    final out = transposeEvent(_score(), _at(0), 2);
    final resolved = _at(0).resolve(out);
    expect(resolved, isNotNull);
    expect(resolved!.pitches.single.step, 'D');
  });

  test('blankScore is editable', () {
    final s = blankScore(title: 'New');
    final out = appendEvent(s, 0, 0, 0,
        const MusicEvent(pitches: [Pitch(step: 'C', octave: 4)]));
    expect(out.parts.single.measures.single.voices.single.events.length, 1);
  });
}
