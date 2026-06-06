import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/features/practice/data/gamification_logic.dart';

void main() {
  group('sessionXp', () {
    test('completion bonus for zero/short sessions', () {
      expect(sessionXp(0), 5);
      expect(sessionXp(30), 5); // under a minute
    });
    test('one XP per whole minute plus bonus', () {
      expect(sessionXp(60), 6);
      expect(sessionXp(90), 6); // floors to 1 minute
      expect(sessionXp(600), 15); // 10 minutes
    });
  });

  group('levels', () {
    test('levelForXp', () {
      expect(levelForXp(0), 1);
      expect(levelForXp(99), 1);
      expect(levelForXp(100), 2);
      expect(levelForXp(250), 3);
      expect(levelForXp(-5), 1);
    });
    test('xpIntoCurrentLevel', () {
      expect(xpIntoCurrentLevel(0), 0);
      expect(xpIntoCurrentLevel(150), 50);
      expect(xpIntoCurrentLevel(100), 0);
    });
    test('levelProgress', () {
      expect(levelProgress(0), 0.0);
      expect(levelProgress(150), 0.5);
    });
  });

  group('applySessionToState', () {
    final now = DateTime(2026, 6, 6, 20);

    test('first ever session starts streak at 1', () {
      final u = applySessionToState(
        priorXp: 0,
        priorCurrentStreak: 0,
        priorLongestStreak: 0,
        lastPracticedOn: null,
        durationSeconds: 600,
        now: now,
      );
      expect(u.xp, 15);
      expect(u.level, 1);
      expect(u.currentStreak, 1);
      expect(u.longestStreak, 1);
      expect(u.lastPracticedOn, DateTime(2026, 6, 6));
    });

    test('same-day session keeps streak, adds XP', () {
      final u = applySessionToState(
        priorXp: 50,
        priorCurrentStreak: 3,
        priorLongestStreak: 5,
        lastPracticedOn: DateTime(2026, 6, 6, 8),
        durationSeconds: 600,
        now: now,
      );
      expect(u.xp, 65);
      expect(u.currentStreak, 3);
      expect(u.longestStreak, 5);
    });

    test('next-day session increments streak', () {
      final u = applySessionToState(
        priorXp: 0,
        priorCurrentStreak: 3,
        priorLongestStreak: 3,
        lastPracticedOn: DateTime(2026, 6, 5, 10),
        durationSeconds: 60,
        now: now,
      );
      expect(u.currentStreak, 4);
      expect(u.longestStreak, 4); // new record
    });

    test('gap resets streak to 1 but keeps longest', () {
      final u = applySessionToState(
        priorXp: 0,
        priorCurrentStreak: 7,
        priorLongestStreak: 7,
        lastPracticedOn: DateTime(2026, 6, 3, 10), // 3-day gap
        durationSeconds: 60,
        now: now,
      );
      expect(u.currentStreak, 1);
      expect(u.longestStreak, 7);
    });

    test('level advances when XP crosses a boundary', () {
      final u = applySessionToState(
        priorXp: 96,
        priorCurrentStreak: 1,
        priorLongestStreak: 1,
        lastPracticedOn: DateTime(2026, 6, 6, 8),
        durationSeconds: 60, // +6 XP → 102
        now: now,
      );
      expect(u.xp, 102);
      expect(u.level, 2);
    });
  });
}
