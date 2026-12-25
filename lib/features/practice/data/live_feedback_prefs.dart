import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/features/practice/core/live_feedback.dart'
    show LiveFeedbackMode;

/// Content-independent live-feedback preferences (mode, tempo, mic latency
/// offset, audible cue) persisted in shared_preferences. Clef and key are
/// derived per content (song/exercise), so they're intentionally not stored.
class LiveFeedbackPrefs {
  const LiveFeedbackPrefs({
    this.mode = LiveFeedbackMode.noteByNote,
    this.tempoFactor = 1.0,
    this.latencyMs = 120,
    this.cue = false,
  });

  final LiveFeedbackMode mode;
  final double tempoFactor;
  final int latencyMs;
  final bool cue;

  LiveFeedbackPrefs copyWith({
    LiveFeedbackMode? mode,
    double? tempoFactor,
    int? latencyMs,
    bool? cue,
  }) =>
      LiveFeedbackPrefs(
        mode: mode ?? this.mode,
        tempoFactor: tempoFactor ?? this.tempoFactor,
        latencyMs: latencyMs ?? this.latencyMs,
        cue: cue ?? this.cue,
      );

  Map<String, Object?> toJson() => {
        'mode': mode.name,
        'tempoFactor': tempoFactor,
        'latencyMs': latencyMs,
        'cue': cue,
      };

  factory LiveFeedbackPrefs.fromJson(Map<String, Object?> json) =>
      LiveFeedbackPrefs(
        mode: LiveFeedbackMode.values.firstWhere(
          (m) => m.name == json['mode'],
          orElse: () => LiveFeedbackMode.noteByNote,
        ),
        tempoFactor: (json['tempoFactor'] as num?)?.toDouble() ?? 1.0,
        latencyMs: (json['latencyMs'] as num?)?.toInt() ?? 120,
        cue: json['cue'] as bool? ?? false,
      );
}

const _prefsKey = 'live_feedback_prefs';

class LiveFeedbackPrefsNotifier extends AsyncNotifier<LiveFeedbackPrefs> {
  @override
  Future<LiveFeedbackPrefs> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return const LiveFeedbackPrefs();
    try {
      return LiveFeedbackPrefs.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } catch (_) {
      return const LiveFeedbackPrefs();
    }
  }

  Future<void> save(LiveFeedbackPrefs value) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString(_prefsKey, jsonEncode(value.toJson()));
    state = AsyncData(value);
  }
}

final liveFeedbackPrefsProvider =
    AsyncNotifierProvider<LiveFeedbackPrefsNotifier, LiveFeedbackPrefs>(
  LiveFeedbackPrefsNotifier.new,
);
