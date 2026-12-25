import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/features/practice/core/exercise_run_config.dart';

String _key(String profileId) => 'exercise_run_config_$profileId';

/// The persisted [ExerciseRunConfig] for one practice profile, keyed by profile
/// id in shared_preferences — a bass and a flute have different sensible clefs
/// and directions. Tempo factor and key stay ephemeral screen state.
class ExerciseRunConfigNotifier extends AsyncNotifier<ExerciseRunConfig> {
  ExerciseRunConfigNotifier(this.profileId);

  final String profileId;

  @override
  Future<ExerciseRunConfig> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    final raw = prefs.getString(_key(profileId));
    if (raw == null) return const ExerciseRunConfig();
    try {
      return ExerciseRunConfig.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } catch (_) {
      return const ExerciseRunConfig();
    }
  }

  Future<void> save(ExerciseRunConfig value) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString(_key(profileId), jsonEncode(value.toJson()));
    state = AsyncData(value);
  }
}

final exerciseRunConfigProvider = AsyncNotifierProvider.family<
    ExerciseRunConfigNotifier, ExerciseRunConfig, String>(
  ExerciseRunConfigNotifier.new,
);
