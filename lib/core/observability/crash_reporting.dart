import 'dart:async';

import 'package:sentry_flutter/sentry_flutter.dart';

/// Crash & performance monitoring. **Opt-in:** Sentry only initializes when a
/// DSN is supplied via `--dart-define=SENTRY_DSN=...`. Without it [runGuarded]
/// simply runs the app directly, so local/dev builds carry zero Sentry overhead
/// and report nothing — matching the app's "works fully offline / unconfigured"
/// philosophy.
class CrashReporting {
  CrashReporting._();

  static const _dsn = String.fromEnvironment('SENTRY_DSN');

  static bool get isEnabled => _dsn.isNotEmpty;

  /// Runs [appRunner] inside the Sentry error zone when enabled, otherwise
  /// directly.
  static Future<void> runGuarded(FutureOr<void> Function() appRunner) async {
    if (!isEnabled) {
      await appRunner();
      return;
    }
    await SentryFlutter.init(
      (options) {
        options.dsn = _dsn;
        options.tracesSampleRate = 0.2;
        options.environment = const String.fromEnvironment(
          'APP_ENV',
          defaultValue: 'production',
        );
      },
      appRunner: () => appRunner(),
    );
  }
}
