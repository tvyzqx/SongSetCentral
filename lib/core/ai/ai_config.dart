import 'package:shared_preferences/shared_preferences.dart';

/// Resolves the AI server-proxy connection from either compile-time
/// environment (`--dart-define`) or user-provided preferences.
///
/// The Anthropic API key lives **only** on the proxy — never on device. This
/// config holds the proxy's base URL and an optional app-level token the proxy
/// may require to authorize the app (distinct from the Anthropic key).
///
/// When no endpoint is configured the whole AI feature set is disabled; the
/// app stays fully usable offline / local-only.
class AiConfig {
  const AiConfig({
    required this.endpoint,
    required this.token,
    required this.modelOverride,
  });

  static const endpointKey = 'ai_proxy_url';
  static const tokenKey = 'ai_proxy_token';
  static const modelKey = 'ai_model';

  /// Default model. Per Anthropic guidance, the latest, most capable Claude.
  static const defaultModel = 'claude-opus-4-8';

  factory AiConfig.fromEnvironment() {
    return const AiConfig(
      endpoint: String.fromEnvironment('AI_PROXY_URL'),
      token: String.fromEnvironment('AI_PROXY_TOKEN'),
      modelOverride: String.fromEnvironment('AI_MODEL'),
    );
  }

  factory AiConfig.fromPreferences(SharedPreferences prefs) {
    return AiConfig(
      endpoint: prefs.getString(endpointKey)?.trim() ?? '',
      token: prefs.getString(tokenKey)?.trim() ?? '',
      modelOverride: prefs.getString(modelKey)?.trim() ?? '',
    );
  }

  /// Preferences win over compile-time env (lets users point at their own
  /// proxy without a rebuild), matching the Supabase config strategy.
  static Future<AiConfig> resolved(SharedPreferences prefs) async {
    final fromPrefs = AiConfig.fromPreferences(prefs);
    if (fromPrefs.isConfigured) return fromPrefs;
    return AiConfig.fromEnvironment();
  }

  final String endpoint;
  final String token;
  final String modelOverride;

  bool get isConfigured => endpoint.trim().isNotEmpty;

  String get model =>
      modelOverride.trim().isEmpty ? defaultModel : modelOverride.trim();

  /// The fully-qualified URL for the Anthropic-style messages endpoint on the
  /// proxy. Tolerates a trailing slash and an endpoint that already points at
  /// the messages route.
  Uri messagesUri() {
    var base = endpoint.trim();
    while (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }
    if (base.endsWith('/v1/messages') || base.endsWith('/messages')) {
      return Uri.parse(base);
    }
    return Uri.parse('$base/v1/messages');
  }
}
