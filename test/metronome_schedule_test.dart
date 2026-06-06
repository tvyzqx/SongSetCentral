import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/audio/metronome_schedule.dart';

void main() {
  group('countInBeats', () {
    test('multiplies bars by beats per bar', () {
      expect(countInBeats(1, 4), 4);
      expect(countInBeats(2, 3), 6);
    });

    test('guards non-positive input', () {
      expect(countInBeats(0, 4), 0);
      expect(countInBeats(-1, 4), 0);
      expect(countInBeats(1, 0), 1);
    });
  });

  group('planBeat without count-in', () {
    test('cycles the bar and accents the downbeat', () {
      final b0 = planBeat(0, countInBeats: 0, beatsPerBar: 4);
      expect(b0.isCountIn, isFalse);
      expect(b0.beatInBar, 0);
      expect(b0.accent, isTrue);
      expect(b0.countInRemaining, 0);

      expect(planBeat(1, countInBeats: 0, beatsPerBar: 4).accent, isFalse);
      expect(planBeat(4, countInBeats: 0, beatsPerBar: 4).beatInBar, 0);
      expect(planBeat(4, countInBeats: 0, beatsPerBar: 4).accent, isTrue);
    });
  });

  group('planBeat with count-in', () {
    test('lead-in beats are count-in, accented, and count down', () {
      const lead = 4; // one bar of 4
      final first = planBeat(0, countInBeats: lead, beatsPerBar: 4);
      expect(first.isCountIn, isTrue);
      expect(first.accent, isTrue);
      expect(first.countInRemaining, 4);

      expect(
        planBeat(3, countInBeats: lead, beatsPerBar: 4).countInRemaining,
        1,
      );
    });

    test('music starts after the lead-in with a fresh bar', () {
      const lead = 4;
      final firstMusical = planBeat(4, countInBeats: lead, beatsPerBar: 4);
      expect(firstMusical.isCountIn, isFalse);
      expect(firstMusical.beatInBar, 0);
      expect(firstMusical.accent, isTrue);
      expect(firstMusical.countInRemaining, 0);

      expect(planBeat(5, countInBeats: lead, beatsPerBar: 4).beatInBar, 1);
      expect(planBeat(8, countInBeats: lead, beatsPerBar: 4).beatInBar, 0);
    });
  });
}
