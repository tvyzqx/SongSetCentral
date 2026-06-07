import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/security/app_lock_settings.dart';

const _kEnabled = 'security_lock_enabled';
const _kGrace = 'security_lock_grace';

/// Persisted [AppLockSettings]. Defaults to the lock being off.
class AppLockNotifier extends AsyncNotifier<AppLockSettings> {
  @override
  Future<AppLockSettings> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    return AppLockSettings(
      enabled: prefs.getBool(_kEnabled) ?? false,
      graceSeconds: clampLockGrace(prefs.getInt(_kGrace) ?? kLockGraceDefault),
    );
  }

  AppLockSettings get _current => state.value ?? const AppLockSettings();

  Future<void> _update(AppLockSettings next) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setBool(_kEnabled, next.enabled);
    await prefs.setInt(_kGrace, next.graceSeconds);
    state = AsyncData(next);
  }

  Future<void> setEnabled(bool value) =>
      _update(_current.copyWith(enabled: value));

  Future<void> setGraceSeconds(int value) =>
      _update(_current.copyWith(graceSeconds: value));
}

final appLockProvider =
    AsyncNotifierProvider<AppLockNotifier, AppLockSettings>(AppLockNotifier.new);
