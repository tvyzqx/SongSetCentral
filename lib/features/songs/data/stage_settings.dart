import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';

/// Smallest and largest size of text and notes on the stage, 1 = as usual.
const double stageSizeMin = 0.5;
const double stageSizeMax = 2;

double clampStageSize(double size) =>
    size.isNaN ? 1 : size.clamp(stageSizeMin, stageSizeMax);

/// How the stage begins; only on this device.
typedef StageSettings = ({double size, bool light});

class StageSettingsNotifier extends Notifier<StageSettings> {
  static const _size = 'stage_size';
  static const _light = 'stage_light';

  @override
  StageSettings build() {
    final prefs = ref.watch(sharedPreferencesInstanceProvider);
    return (
      size: clampStageSize(prefs.getDouble(_size) ?? 1),
      light: prefs.getBool(_light) ?? false,
    );
  }

  Future<void> setSize(double size) async {
    state = (size: clampStageSize(size), light: state.light);
    await ref
        .read(sharedPreferencesInstanceProvider)
        .setDouble(_size, state.size);
  }

  Future<void> setLight(bool light) async {
    state = (size: state.size, light: light);
    await ref.read(sharedPreferencesInstanceProvider).setBool(_light, light);
  }
}

final stageSettingsProvider =
    NotifierProvider<StageSettingsNotifier, StageSettings>(
        StageSettingsNotifier.new);
