import 'package:flutter_test/flutter_test.dart';

import 'package:songsetcentral/core/accessibility/accessibility_settings.dart';

void main() {
  group('clampTextScale', () {
    test('keeps values inside the band', () {
      expect(clampTextScale(1.0), 1.0);
      expect(clampTextScale(1.2), 1.2);
    });

    test('clamps out-of-range values', () {
      expect(clampTextScale(0.1), kTextScaleMin);
      expect(clampTextScale(5.0), kTextScaleMax);
    });

    test('NaN falls back to the default', () {
      expect(clampTextScale(double.nan), kTextScaleDefault);
    });
  });

  group('textScaleLabel', () {
    test('formats as a rounded percentage', () {
      expect(textScaleLabel(1.0), '100%');
      expect(textScaleLabel(1.15), '115%');
      expect(textScaleLabel(0.85), '85%');
    });

    test('clamps before labelling', () {
      expect(textScaleLabel(9.0), '160%');
    });
  });

  group('AccessibilitySettings', () {
    test('defaults are all off / 100%', () {
      const s = AccessibilitySettings();
      expect(s.readableFont, isFalse);
      expect(s.textScale, kTextScaleDefault);
      expect(s.highContrast, isFalse);
      expect(s.reduceMotion, isFalse);
      expect(s.isDefault, isTrue);
    });

    test('isDefault flips when any option changes', () {
      expect(const AccessibilitySettings(readableFont: true).isDefault, isFalse);
      expect(const AccessibilitySettings(textScale: 1.3).isDefault, isFalse);
      expect(const AccessibilitySettings(highContrast: true).isDefault, isFalse);
      expect(const AccessibilitySettings(reduceMotion: true).isDefault, isFalse);
    });

    test('copyWith clamps the text scale', () {
      final s = const AccessibilitySettings().copyWith(textScale: 9.0);
      expect(s.textScale, kTextScaleMax);
    });

    test('copyWith preserves untouched fields', () {
      const base = AccessibilitySettings(readableFont: true, textScale: 1.2);
      final next = base.copyWith(highContrast: true);
      expect(next.readableFont, isTrue);
      expect(next.textScale, 1.2);
      expect(next.highContrast, isTrue);
    });

    test('value equality', () {
      expect(
        const AccessibilitySettings(readableFont: true),
        const AccessibilitySettings(readableFont: true),
      );
      expect(
        const AccessibilitySettings(readableFont: true),
        isNot(const AccessibilitySettings(highContrast: true)),
      );
    });
  });
}
