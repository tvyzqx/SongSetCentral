import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/audio/mic_pitch_stream.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_edit.dart' show pitchFromMidi;
import 'package:songsetcentral/features/practice/core/live_feedback.dart';

/// A two-measure, 4/4 @ 60 bpm part where each quarter note = 1 second, so
/// target onsets land on whole seconds 0,1,2,…
SongScore _score(List<int> midis, {List<String?>? lyrics}) {
  MusicEvent note(int m, int i) => MusicEvent(
        duration: const NoteDuration(base: 'quarter'),
        pitches: [pitchFromMidi(m)],
        lyrics: (lyrics != null && lyrics[i] != null)
            ? [Lyric(verse: 1, text: lyrics[i]!)]
            : const [],
      );
  final measures = <Measure>[];
  for (var i = 0; i < midis.length; i += 4) {
    measures.add(Measure(
      index: i ~/ 4,
      voices: [
        Voice(events: [for (var j = i; j < i + 4 && j < midis.length; j++) note(midis[j], j)]),
      ],
    ));
  }
  return SongScore(
    global: GlobalTimeline(
      tempoMap: const [TempoChange(measureIndex: 0, bpm: 60)],
      timeSignatures: const [
        TimeSignatureChange(measureIndex: 0, beats: 4, beatType: 4),
      ],
    ),
    parts: [Part(id: 'P1', name: 'Voice', measures: measures)],
  );
}

void main() {
  group('flattenTargets', () {
    test('produces ordered targets with one-second onsets at 60 bpm', () {
      final targets = flattenTargets(_score([60, 62, 64, 65, 67, 69, 71, 72]));
      expect(targets.map((t) => t.midi),
          [60, 62, 64, 65, 67, 69, 71, 72]);
      expect(targets.map((t) => t.index), [0, 1, 2, 3, 4, 5, 6, 7]);
      for (var i = 0; i < targets.length; i++) {
        expect(targets[i].startSeconds, closeTo(i.toDouble(), 1e-6));
        expect(targets[i].durationSeconds, closeTo(1.0, 1e-6));
      }
    });

    test('tempoFactor scales the timeline', () {
      final targets =
          flattenTargets(_score([60, 62, 64, 65]), tempoFactor: 2.0);
      // Twice as fast → half-second onsets.
      expect(targets[1].startSeconds, closeTo(0.5, 1e-6));
      expect(targets[3].startSeconds, closeTo(1.5, 1e-6));
    });

    test('a region re-zeros time to its start', () {
      final targets = flattenTargets(
        _score([60, 62, 64, 65, 67, 69, 71, 72]),
        region: (fromMeasure: 1, toMeasure: 1),
      );
      expect(targets.map((t) => t.midi), [67, 69, 71, 72]);
      expect(targets.first.startSeconds, closeTo(0.0, 1e-6));
    });

    test('empty score yields no targets', () {
      expect(flattenTargets(_score(const [])), isEmpty);
    });
  });

  group('targetMidiSpan', () {
    test('reports low/high across targets', () {
      final span = targetMidiSpan(flattenTargets(_score([64, 60, 72, 67])));
      expect(span, isNotNull);
      expect(span!.low, 60);
      expect(span.high, 72);
    });

    test('null for empty', () {
      expect(targetMidiSpan(const []), isNull);
    });
  });

  group('isOnTarget', () {
    test('within tolerance counts, beyond does not', () {
      expect(isOnTarget(60.4, 60), isTrue); // +40¢
      expect(isOnTarget(60.7, 60), isFalse); // +70¢ default ±60
      expect(isOnTarget(59.6, 60), isTrue); // −40¢
    });

    test('midiRealFromHz maps A4 = 440 Hz to 69', () {
      expect(midiRealFromHz(440), closeTo(69, 1e-9));
      expect(midiRealFromHz(0), isNull);
    });
  });

  group('SustainedHit', () {
    test('fires only after the required on-target streak', () {
      final hit = SustainedHit(required: 3);
      expect(hit.register(onTarget: true), isFalse);
      expect(hit.register(onTarget: true), isFalse);
      expect(hit.register(onTarget: true), isTrue);
    });

    test('an off-target frame resets the streak', () {
      final hit = SustainedHit(required: 2);
      hit.register(onTarget: true);
      expect(hit.register(onTarget: false), isFalse);
      expect(hit.streak, 0);
      expect(hit.register(onTarget: true), isFalse);
      expect(hit.register(onTarget: true), isTrue);
    });
  });

  group('skipOffered', () {
    test('needs both enough attempts and >= 5 s on the note', () {
      expect(skipOffered(0, 10), isFalse); // too few attempts
      expect(skipOffered(5, 3), isFalse); // too soon
      expect(skipOffered(kSkipMinAttempts, kSkipMinSeconds), isTrue);
      expect(skipOffered(kSkipMinAttempts, kSkipMinSeconds - 0.1), isFalse);
    });
  });

  group('keyTonicName', () {
    test('maps circle-of-fifths to major tonics', () {
      expect(keyTonicName(0), 'C');
      expect(keyTonicName(1), 'G');
      expect(keyTonicName(2), 'D');
      expect(keyTonicName(-1), 'F');
      expect(keyTonicName(-2), 'B♭');
    });
  });

  group('lyrics', () {
    test('attached to targets for a monophonic part by id', () {
      final targets = flattenTargets(
        _score([60, 62, 64, 65], lyrics: ['do', 're', null, 'fa']),
        partId: 'P1',
      );
      expect(targets.map((t) => t.lyric), ['do', 're', null, 'fa']);
    });

    test('not attached when no part id is given', () {
      final targets =
          flattenTargets(_score([60, 62], lyrics: ['do', 're']));
      expect(targets.every((t) => t.lyric == null), isTrue);
    });
  });

  group('foldOctaveToward', () {
    test('snaps an octave error to the reference octave', () {
      expect(foldOctaveToward(57, 69), closeTo(69, 1e-9)); // +1 octave
      expect(foldOctaveToward(81, 69), closeTo(69, 1e-9)); // -1 octave
      expect(foldOctaveToward(68.7, 69), closeTo(68.7, 1e-9)); // in-octave: kept
    });
  });
}
