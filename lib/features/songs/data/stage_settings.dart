import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';

/// Smallest and largest size of text and notes on the stage, 1 = as usual.
const double stageSizeMin = 0.5;
const double stageSizeMax = 2;

double clampStageSize(double size) =>
    size.isNaN ? 1 : size.clamp(stageSizeMin, stageSizeMax);

/// How the stage begins; only on this device.
typedef StageSettings = ({
  double size,
  bool light,

  /// Text side by side: 0 = as it reads best on this screen, 1 = one column to
  /// scroll, 2 or 3 = so many, as large as they fit.
  int columns,
});

class StageSettingsNotifier extends Notifier<StageSettings> {
  static const _size = 'stage_size';
  static const _light = 'stage_light';
  static const _columns = 'stage_columns';

  @override
  StageSettings build() {
    final prefs = ref.watch(sharedPreferencesInstanceProvider);
    return (
      size: clampStageSize(prefs.getDouble(_size) ?? 1),
      light: prefs.getBool(_light) ?? false,
      columns: (prefs.getInt(_columns) ?? 0).clamp(0, 3),
    );
  }

  Future<void> setSize(double size) async {
    state = (
      size: clampStageSize(size),
      light: state.light,
      columns: state.columns,
    );
    await ref
        .read(sharedPreferencesInstanceProvider)
        .setDouble(_size, state.size);
  }

  Future<void> setLight(bool light) async {
    state = (size: state.size, light: light, columns: state.columns);
    await ref.read(sharedPreferencesInstanceProvider).setBool(_light, light);
  }

  Future<void> setColumns(int columns) async {
    state = (size: state.size, light: state.light, columns: columns);
    await ref
        .read(sharedPreferencesInstanceProvider)
        .setInt(_columns, columns);
  }
}

final stageSettingsProvider =
    NotifierProvider<StageSettingsNotifier, StageSettings>(
        StageSettingsNotifier.new);
