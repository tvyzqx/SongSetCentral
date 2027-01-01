import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';

const _kLocaleKey = 'app_locale';

/// The languages of the app, each by its own name.
const languageNames = {
  'de': 'Deutsch',
  'en': 'English',
  'es': 'Español',
  'fr': 'Français',
  'it': 'Italiano',
};

/// The language of the app for [locale]: English where there is no other.
String appLanguage(Locale locale) =>
    languageNames.containsKey(locale.languageCode) ? locale.languageCode : 'en';

/// Persisted app [Locale]. `null` means follow the system language.
class LocaleSettings extends AsyncNotifier<Locale?> {
  @override
  Future<Locale?> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    final code = prefs.getString(_kLocaleKey);
    if (code == null || code.isEmpty) return null;
    return Locale(code);
  }

  Future<void> setLocale(Locale? locale) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    if (locale == null) {
      await prefs.remove(_kLocaleKey);
    } else {
      await prefs.setString(_kLocaleKey, locale.languageCode);
    }
    state = AsyncData(locale);
  }
}

final localeSettingsProvider =
    AsyncNotifierProvider<LocaleSettings, Locale?>(LocaleSettings.new);
