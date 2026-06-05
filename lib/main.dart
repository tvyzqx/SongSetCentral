import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:songsetcentral/app.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/supabase/supabase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final sharedPreferences = await SharedPreferences.getInstance();

  // Sync backend is optional — the app is fully usable offline / local-only.
  await SupabaseBootstrap.initialize(sharedPreferences);

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWith((ref) async => sharedPreferences),
        sharedPreferencesInstanceProvider.overrideWithValue(sharedPreferences),
      ],
      child: const SongSetCentralApp(),
    ),
  );
}
