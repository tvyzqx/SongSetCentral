import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/accessibility/accessibility_settings.dart';
import 'package:songsetcentral/core/providers.dart';

const _kReadableFont = 'a11y_readable_font';
const _kTextScale = 'a11y_text_scale';
const _kHighContrast = 'a11y_high_contrast';
const _kReduceMotion = 'a11y_reduce_motion';

/// Persisted [AccessibilitySettings]. Defaults to everything off / 100%.
class AccessibilityNotifier extends AsyncNotifier<AccessibilitySettings> {
  @override
  Future<AccessibilitySettings> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    return AccessibilitySettings(
      readableFont: prefs.getBool(_kReadableFont) ?? false,
      textScale: clampTextScale(prefs.getDouble(_kTextScale) ?? kTextScaleDefault),
      highContrast: prefs.getBool(_kHighContrast) ?? false,
      reduceMotion: prefs.getBool(_kReduceMotion) ?? false,
    );
  }

  Future<void> _update(AccessibilitySettings next) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setBool(_kReadableFont, next.readableFont);
    await prefs.setDouble(_kTextScale, next.textScale);
    await prefs.setBool(_kHighContrast, next.highContrast);
    await prefs.setBool(_kReduceMotion, next.reduceMotion);
    state = AsyncData(next);
  }

  AccessibilitySettings get _current =>
      state.value ?? const AccessibilitySettings();

  Future<void> setReadableFont(bool value) =>
      _update(_current.copyWith(readableFont: value));

  Future<void> setTextScale(double value) =>
      _update(_current.copyWith(textScale: value));

  Future<void> setHighContrast(bool value) =>
      _update(_current.copyWith(highContrast: value));

  Future<void> setReduceMotion(bool value) =>
      _update(_current.copyWith(reduceMotion: value));

  Future<void> reset() => _update(const AccessibilitySettings());
}

final accessibilityProvider =
    AsyncNotifierProvider<AccessibilityNotifier, AccessibilitySettings>(
  AccessibilityNotifier.new,
);
