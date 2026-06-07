import 'package:flutter_test/flutter_test.dart';

import 'package:songsetcentral/core/security/app_lock_settings.dart';

void main() {
  group('clampLockGrace', () {
    test('keeps supported options', () {
      for (final option in kLockGraceOptions) {
        expect(clampLockGrace(option), option);
      }
    });

    test('negative collapses to immediate', () {
      expect(clampLockGrace(-10), 0);
    });

    test('snaps to the closest option', () {
      expect(clampLockGrace(50), 60); // closer to 60 than to 0
      expect(clampLockGrace(20), 0); // closer to 0 than to 60
      expect(clampLockGrace(800), 900);
    });
  });

  group('AppLockSettings', () {
    test('default is off', () {
      const s = AppLockSettings();
      expect(s.enabled, isFalse);
      expect(s.graceSeconds, kLockGraceDefault);
      expect(s.isDefault, isTrue);
    });

    test('isDefault flips when enabled or grace changes', () {
      expect(const AppLockSettings(enabled: true).isDefault, isFalse);
      expect(const AppLockSettings(graceSeconds: 60).isDefault, isFalse);
    });

    test('copyWith clamps the grace period', () {
      final s = const AppLockSettings().copyWith(graceSeconds: 800);
      expect(s.graceSeconds, 900);
    });

    test('copyWith preserves untouched fields', () {
      const base = AppLockSettings(enabled: true, graceSeconds: 60);
      final next = base.copyWith(graceSeconds: 300);
      expect(next.enabled, isTrue);
      expect(next.graceSeconds, 300);
    });

    test('value equality', () {
      expect(const AppLockSettings(enabled: true),
          const AppLockSettings(enabled: true));
      expect(const AppLockSettings(enabled: true),
          isNot(const AppLockSettings(graceSeconds: 60)));
    });
  });

  group('shouldLockOnResume', () {
    test('never locks when disabled', () {
      const s = AppLockSettings(graceSeconds: 0);
      expect(shouldLockOnResume(s, const Duration(hours: 1)), isFalse);
    });

    test('immediate grace locks on any away time', () {
      const s = AppLockSettings(enabled: true, graceSeconds: 0);
      expect(shouldLockOnResume(s, Duration.zero), isTrue);
      expect(shouldLockOnResume(s, const Duration(seconds: 1)), isTrue);
    });

    test('respects the grace period', () {
      const s = AppLockSettings(enabled: true, graceSeconds: 60);
      expect(shouldLockOnResume(s, const Duration(seconds: 30)), isFalse);
      expect(shouldLockOnResume(s, const Duration(seconds: 60)), isTrue);
      expect(shouldLockOnResume(s, const Duration(seconds: 90)), isTrue);
    });

    test('ignores a negative (clock-skew) duration', () {
      const s = AppLockSettings(enabled: true, graceSeconds: 0);
      expect(shouldLockOnResume(s, const Duration(seconds: -5)), isFalse);
    });
  });

  group('shouldLockOnLaunch', () {
    test('follows the enabled flag', () {
      expect(shouldLockOnLaunch(const AppLockSettings(enabled: true)), isTrue);
      expect(shouldLockOnLaunch(const AppLockSettings()), isFalse);
    });
  });
}
