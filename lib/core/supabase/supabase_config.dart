import 'package:shared_preferences/shared_preferences.dart';

/// Resolves the Supabase connection from either compile-time environment
/// (`--dart-define`) or user-provided preferences (self-hosted backend).
class SupabaseConfig {
  const SupabaseConfig({required this.url, required this.anonKey});

  static const syncServerUrlKey = 'sync_server_url';
  static const syncServerAnonKeyKey = 'sync_server_anon_key';

  factory SupabaseConfig.fromEnvironment() {
    return const SupabaseConfig(
      url: String.fromEnvironment('SUPABASE_URL'),
      anonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
    );
  }

  factory SupabaseConfig.fromPreferences(SharedPreferences prefs) {
    return SupabaseConfig(
      url: prefs.getString(syncServerUrlKey)?.trim() ?? '',
      anonKey: prefs.getString(syncServerAnonKeyKey)?.trim() ?? '',
    );
  }

  static Future<SupabaseConfig> resolved(SharedPreferences prefs) async {
    final prefsConfig = SupabaseConfig.fromPreferences(prefs);
    if (prefsConfig.isConfigured) return prefsConfig;
    return SupabaseConfig.fromEnvironment();
  }

  final String url;
  final String anonKey;

  bool get isConfigured => url.trim().isNotEmpty && anonKey.trim().isNotEmpty;
}
