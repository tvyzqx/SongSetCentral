import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/ai/ai_client.dart';
import 'package:songsetcentral/core/ai/ai_config.dart';
import 'package:songsetcentral/core/ai/anthropic_proxy_client.dart';
import 'package:songsetcentral/core/providers.dart';

/// Resolved AI proxy configuration (prefs override compile-time env).
final aiConfigProvider = Provider<AiConfig>((ref) {
  final prefs = ref.watch(sharedPreferencesInstanceProvider);
  final fromPrefs = AiConfig.fromPreferences(prefs);
  return fromPrefs.isConfigured ? fromPrefs : AiConfig.fromEnvironment();
});

/// The active AI client. Falls back to a [DisabledAiClient] (every capability
/// absent, every call throws) when no proxy endpoint is configured, so the UI
/// can gate on `isConfigured` and stay crash-free.
final aiClientProvider = Provider<AiClient>((ref) {
  final config = ref.watch(aiConfigProvider);
  if (!config.isConfigured) return const DisabledAiClient();
  final client = AnthropicProxyClient(config);
  ref.onDispose(client.close);
  return client;
});
