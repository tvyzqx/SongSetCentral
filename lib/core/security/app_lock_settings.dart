/// Pure app-lock model (Phase 8 security): a dependency-free value type plus the
/// grace-period maths that decide whether to re-lock after the app has been in
/// the background, so the logic is unit-testable independent of Flutter,
/// `local_auth` or prefs. The prefs-backed notifier lives in
/// `app_lock_provider.dart`, the runtime lock state in `lock_controller.dart`,
/// and the biometric/PIN prompt is wrapped by `biometric_auth.dart`.
library;

/// The grace periods we offer (seconds the app may stay backgrounded before it
/// re-locks). `0` = lock immediately on leaving the foreground.
const List<int> kLockGraceOptions = [0, 60, 300, 900];

/// Default grace period: lock immediately.
const int kLockGraceDefault = 0;

/// Clamps an arbitrary grace value to the nearest supported option (so a value
/// read back from prefs after the option list changes never traps the user).
int clampLockGrace(int seconds) {
  if (seconds <= 0) return 0;
  // Snap to the closest offered option.
  var best = kLockGraceOptions.first;
  var bestDelta = (seconds - best).abs();
  for (final option in kLockGraceOptions) {
    final delta = (seconds - option).abs();
    if (delta < bestDelta) {
      best = option;
      bestDelta = delta;
    }
  }
  return best;
}

/// User security preferences for the app lock.
class AppLockSettings {
  const AppLockSettings({
    this.enabled = false,
    this.graceSeconds = kLockGraceDefault,
  });

  /// Whether the app requires authentication (biometric / device credential)
  /// before it can be used.
  final bool enabled;

  /// How long the app may remain in the background before it re-locks.
  final int graceSeconds;

  /// True when the lock is off — i.e. nothing is being protected.
  bool get isDefault => !enabled && graceSeconds == kLockGraceDefault;

  AppLockSettings copyWith({bool? enabled, int? graceSeconds}) => AppLockSettings(
        enabled: enabled ?? this.enabled,
        graceSeconds:
            graceSeconds == null ? this.graceSeconds : clampLockGrace(graceSeconds),
      );

  @override
  bool operator ==(Object other) =>
      other is AppLockSettings &&
      other.enabled == enabled &&
      other.graceSeconds == graceSeconds;

  @override
  int get hashCode => Object.hash(enabled, graceSeconds);
}

/// Whether the app should re-lock when it returns to the foreground after being
/// [backgrounded] for some time. Locks only when the lock is on and the away
/// time reached the configured grace period.
bool shouldLockOnResume(AppLockSettings settings, Duration backgrounded) {
  if (!settings.enabled) return false;
  if (backgrounded.isNegative) return false;
  return backgrounded.inSeconds >= settings.graceSeconds;
}

/// Whether the app should start locked on a cold launch.
bool shouldLockOnLaunch(AppLockSettings settings) => settings.enabled;
