/// Pure accessibility-settings model (Phase 10): a dependency-free value type
/// plus the clamp/label maths for the text-scale slider, so the logic is
/// unit-testable independent of Flutter, prefs or the theme.
library;

/// Smallest and largest user text scale we allow (a band around 100%).
const double kTextScaleMin = 0.85;
const double kTextScaleMax = 1.6;
const double kTextScaleDefault = 1.0;

/// Clamps an arbitrary text scale into the supported band.
double clampTextScale(double value) {
  if (value.isNaN) return kTextScaleDefault;
  return value.clamp(kTextScaleMin, kTextScaleMax);
}

/// A short percent label for a text scale, e.g. 1.15 → "115%".
String textScaleLabel(double value) => '${(clampTextScale(value) * 100).round()}%';

/// User accessibility preferences, applied app-wide.
class AccessibilitySettings {
  const AccessibilitySettings({
    this.readableFont = false,
    this.textScale = kTextScaleDefault,
    this.highContrast = false,
    this.reduceMotion = false,
  });

  /// Swap the display font for the high-readability "Lexend" face (helps with
  /// dyslexia / low vision).
  final bool readableFont;

  /// App-wide text scale multiplier (independent of the OS setting).
  final double textScale;

  /// Boost foreground/border contrast for low-vision and bright-stage use.
  final bool highContrast;

  /// Minimise non-essential motion (route transitions, implicit animations).
  final bool reduceMotion;

  /// True when every option is at its default — i.e. nothing to reset.
  bool get isDefault =>
      !readableFont &&
      textScale == kTextScaleDefault &&
      !highContrast &&
      !reduceMotion;

  AccessibilitySettings copyWith({
    bool? readableFont,
    double? textScale,
    bool? highContrast,
    bool? reduceMotion,
  }) =>
      AccessibilitySettings(
        readableFont: readableFont ?? this.readableFont,
        textScale: textScale == null ? this.textScale : clampTextScale(textScale),
        highContrast: highContrast ?? this.highContrast,
        reduceMotion: reduceMotion ?? this.reduceMotion,
      );

  @override
  bool operator ==(Object other) =>
      other is AccessibilitySettings &&
      other.readableFont == readableFont &&
      other.textScale == textScale &&
      other.highContrast == highContrast &&
      other.reduceMotion == reduceMotion;

  @override
  int get hashCode =>
      Object.hash(readableFont, textScale, highContrast, reduceMotion);
}
