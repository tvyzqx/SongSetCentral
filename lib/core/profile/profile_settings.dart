/// User profile + onboarding state (Phase 8). Dependency-free value type plus
/// display-name normalization, so the logic is unit-testable; the prefs-backed
/// notifier lives in `profile_settings_provider.dart` and the first-run UI in
/// `features/onboarding/`.
library;

/// Maximum stored length of a display name.
const int kDisplayNameMaxLength = 40;

class ProfileSettings {
  const ProfileSettings({
    this.displayName,
    this.onboardingComplete = false,
  });

  /// The user's chosen name, or null if they skipped it.
  final String? displayName;

  /// Whether the first-run onboarding flow has been finished.
  final bool onboardingComplete;

  ProfileSettings copyWith({
    String? displayName,
    bool clearDisplayName = false,
    bool? onboardingComplete,
  }) =>
      ProfileSettings(
        displayName: clearDisplayName ? null : (displayName ?? this.displayName),
        onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      );

  @override
  bool operator ==(Object other) =>
      other is ProfileSettings &&
      other.displayName == displayName &&
      other.onboardingComplete == onboardingComplete;

  @override
  int get hashCode => Object.hash(displayName, onboardingComplete);
}

/// Cleans a raw name field: trims, collapses internal whitespace and caps the
/// length. Returns null for an empty/whitespace-only input (= "no name").
String? normalizeDisplayName(String? raw) {
  if (raw == null) return null;
  final collapsed = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (collapsed.isEmpty) return null;
  return collapsed.length > kDisplayNameMaxLength
      ? collapsed.substring(0, kDisplayNameMaxLength).trim()
      : collapsed;
}
