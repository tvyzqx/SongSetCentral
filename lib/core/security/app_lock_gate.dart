import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/security/app_lock_provider.dart';
import 'package:songsetcentral/core/security/app_lock_settings.dart';
import 'package:songsetcentral/core/security/biometric_auth.dart';
import 'package:songsetcentral/core/security/lock_controller.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Wraps the app content and, when the app lock is on, hides it behind a lock
/// screen until the user authenticates. Locks on cold launch and re-locks when
/// the app returns from the background past the configured grace period.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  DateTime? _backgroundedAt;
  bool _launchHandled = false;
  bool _authInProgress = false;
  bool _autoPrompted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  AppLockSettings get _settings =>
      ref.read(appLockProvider).value ?? const AppLockSettings();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The authentication prompt itself drives the app inactive/paused — ignore
    // lifecycle churn while it is up so we don't double-lock.
    if (_authInProgress) return;
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        _backgroundedAt ??= DateTime.now();
      case AppLifecycleState.resumed:
        final since = _backgroundedAt;
        _backgroundedAt = null;
        if (since != null &&
            shouldLockOnResume(_settings, DateTime.now().difference(since))) {
          ref.read(lockControllerProvider.notifier).lock();
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _authenticate() async {
    if (_authInProgress) return;
    _authInProgress = true;
    final reason = context.l10n.securityLockReason;
    final ok = await ref.read(biometricAuthProvider).authenticate(reason);
    _authInProgress = false;
    // A successful prompt drove a resume; don't let that resume re-lock us.
    _backgroundedAt = null;
    if (ok) ref.read(lockControllerProvider.notifier).unlock();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appLockProvider).value;
    // Still loading prefs — show content (the onboarding gate already passed).
    if (settings == null) return widget.child;

    if (!_launchHandled) {
      _launchHandled = true;
      if (shouldLockOnLaunch(settings)) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => ref.read(lockControllerProvider.notifier).lock(),
        );
      }
    }

    final showLock = settings.enabled && ref.watch(lockControllerProvider);
    if (!showLock) {
      _autoPrompted = false;
      return widget.child;
    }

    // Prompt automatically the first time the lock appears; after a cancel the
    // user retries with the button (no auto-prompt loop).
    if (!_autoPrompted && !_authInProgress) {
      _autoPrompted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
    }

    return _LockScreen(onUnlock: _authenticate);
  }
}

class _LockScreen extends StatelessWidget {
  const _LockScreen({required this.onUnlock});

  final Future<void> Function() onUnlock;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: Padding(
          padding: AppTokens.pagePadding,
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    gradient: AppTokens.brandGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(LucideIcons.lock, color: Colors.white),
                ),
                const SizedBox(height: AppTokens.space16),
                Text(
                  l10n.securityLockTitle,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppTokens.space4),
                Text(
                  l10n.securityLockSubtitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: context.palette.muted),
                ),
                const SizedBox(height: AppTokens.space24),
                FilledButton.icon(
                  onPressed: onUnlock,
                  icon: const Icon(LucideIcons.fingerprint, size: 18),
                  label: Text(l10n.securityLockUnlock),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
