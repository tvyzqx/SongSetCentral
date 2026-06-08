import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:songsetcentral/app.dart';
import 'package:songsetcentral/core/device/display_settings.dart';
import 'package:songsetcentral/core/licenses/third_party_licenses.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/observability/crash_reporting.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/supabase/supabase_bootstrap.dart';

Future<void> main() async {
  // Sentry (when a DSN is configured) wraps the whole bootstrap so early errors
  // are captured too; otherwise this just runs the app directly.
  await CrashReporting.runGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Attribution for the bundled Verovio notation toolkit (LGPLv3) + fonts.
    registerThirdPartyLicenses();

    // Smooth auto-scroll / animations on high-refresh Android panels (no-op
    // elsewhere).
    await applyHighRefreshRate();

    final sharedPreferences = await SharedPreferences.getInstance();

    // Sync backend is optional — the app is fully usable offline / local-only.
    await SupabaseBootstrap.initialize(sharedPreferences);

    talker.info('SongSetCentral started '
        '(sync=${SupabaseBootstrap.isInitialized}, '
        'crashReporting=${CrashReporting.isEnabled})');

    runApp(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider
              .overrideWith((ref) async => sharedPreferences),
          sharedPreferencesInstanceProvider
              .overrideWithValue(sharedPreferences),
        ],
        child: const SongSetCentralApp(),
      ),
    );
  });
}
