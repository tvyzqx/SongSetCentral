import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/profile/profile_settings.dart';
import 'package:songsetcentral/core/providers.dart';

const _kDisplayName = 'profile_display_name';
const _kOnboardingComplete = 'profile_onboarding_complete';

/// Persisted [ProfileSettings]. Drives the first-run onboarding gate in
/// `app.dart` and the profile header on the settings screen.
class ProfileSettingsNotifier extends AsyncNotifier<ProfileSettings> {
  @override
  Future<ProfileSettings> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    return ProfileSettings(
      displayName: prefs.getString(_kDisplayName),
      onboardingComplete: prefs.getBool(_kOnboardingComplete) ?? false,
    );
  }

  ProfileSettings get _current => state.value ?? const ProfileSettings();

  Future<void> _persist(ProfileSettings next) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    if (next.displayName == null) {
      await prefs.remove(_kDisplayName);
    } else {
      await prefs.setString(_kDisplayName, next.displayName!);
    }
    await prefs.setBool(_kOnboardingComplete, next.onboardingComplete);
    state = AsyncData(next);
  }

  /// Sets (or clears) the display name, normalizing it first.
  Future<void> setDisplayName(String? raw) {
    final name = normalizeDisplayName(raw);
    return _persist(_current.copyWith(
      displayName: name,
      clearDisplayName: name == null,
    ));
  }

  /// Marks onboarding finished, optionally storing the name picked there.
  Future<void> completeOnboarding({String? displayName}) {
    final name = normalizeDisplayName(displayName);
    return _persist(_current.copyWith(
      displayName: name,
      clearDisplayName: name == null,
      onboardingComplete: true,
    ));
  }

  /// Re-runs onboarding (used from settings).
  Future<void> resetOnboarding() =>
      _persist(_current.copyWith(onboardingComplete: false));
}

final profileSettingsProvider =
    AsyncNotifierProvider<ProfileSettingsNotifier, ProfileSettings>(
  ProfileSettingsNotifier.new,
);
