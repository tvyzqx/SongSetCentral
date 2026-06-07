import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/profile/profile_settings.dart';

void main() {
  group('normalizeDisplayName', () {
    test('trims and collapses internal whitespace', () {
      expect(normalizeDisplayName('  Thomas   Timm  '), 'Thomas Timm');
    });

    test('empty / whitespace-only / null become null', () {
      expect(normalizeDisplayName(''), isNull);
      expect(normalizeDisplayName('   '), isNull);
      expect(normalizeDisplayName(null), isNull);
    });

    test('caps the length', () {
      final long = 'a' * 60;
      expect(normalizeDisplayName(long)!.length, kDisplayNameMaxLength);
    });
  });

  group('ProfileSettings', () {
    test('defaults: no name, onboarding incomplete', () {
      const s = ProfileSettings();
      expect(s.displayName, isNull);
      expect(s.onboardingComplete, isFalse);
    });

    test('copyWith updates fields and can clear the name', () {
      const s = ProfileSettings(displayName: 'Ann', onboardingComplete: true);
      expect(s.copyWith(displayName: 'Bea').displayName, 'Bea');
      expect(s.copyWith(onboardingComplete: false).onboardingComplete, isFalse);
      expect(s.copyWith(clearDisplayName: true).displayName, isNull);
      // clear wins over a provided value
      expect(
        s.copyWith(displayName: 'x', clearDisplayName: true).displayName,
        isNull,
      );
    });

    test('value equality', () {
      expect(
        const ProfileSettings(displayName: 'A', onboardingComplete: true),
        const ProfileSettings(displayName: 'A', onboardingComplete: true),
      );
      expect(
        const ProfileSettings(displayName: 'A'),
        isNot(const ProfileSettings(displayName: 'B')),
      );
    });
  });
}
