import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';

const _kThemeModeKey = 'theme_mode';

/// Persisted [ThemeMode]. Light unless chosen otherwise: that is the
/// approved look of the Studio design.
class ThemeSettings extends AsyncNotifier<ThemeMode> {
  @override
  Future<ThemeMode> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    final stored = prefs.getString(_kThemeModeKey);
    return _parse(stored);
  }

  Future<void> setMode(ThemeMode mode) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString(_kThemeModeKey, mode.name);
    state = AsyncData(mode);
  }

  ThemeMode _parse(String? value) {
    return switch (value) {
      'system' => ThemeMode.system,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.light,
    };
  }
}

final themeSettingsProvider =
    AsyncNotifierProvider<ThemeSettings, ThemeMode>(ThemeSettings.new);
