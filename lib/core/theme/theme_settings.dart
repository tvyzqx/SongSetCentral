import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';

const _kThemeModeKey = 'theme_mode';

/// Persisted [ThemeMode]. Defaults to dark — the "Spotlight" experience is
/// designed dark-first.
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
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
  }
}

final themeSettingsProvider =
    AsyncNotifierProvider<ThemeSettings, ThemeMode>(ThemeSettings.new);
