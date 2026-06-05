import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:songsetcentral/core/storage/secure_store.dart';
import 'package:songsetcentral/core/supabase/supabase_config.dart';

/// Initializes Supabase if a backend is configured. Safe to call when no
/// backend is set up — the app remains fully usable offline / local-only.
class SupabaseBootstrap {
  SupabaseBootstrap._();

  static bool _initialized = false;
  static bool get isInitialized => _initialized;

  static Future<void> initialize(SharedPreferences prefs) async {
    if (_initialized) return;
    final config = await SupabaseConfig.resolved(prefs);
    if (!config.isConfigured) return;
    await Supabase.initialize(
      url: config.url,
      // ignore: deprecated_member_use
      anonKey: config.anonKey,
      // Persist the auth session in encrypted storage (Keychain /
      // EncryptedSharedPreferences) instead of plain SharedPreferences.
      authOptions: const FlutterAuthClientOptions(
        localStorage: SecureLocalStorage(),
      ),
    );
    _initialized = true;
  }

  static SupabaseClient? get clientOrNull =>
      _initialized ? Supabase.instance.client : null;
}
