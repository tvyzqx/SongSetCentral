import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/music/instrument_tuning.dart';
import 'package:songsetcentral/core/providers.dart';

enum TunerLook { arc, strobe }

/// What is tuned, to which A, and how it is shown; only on this device.
typedef TunerSettings = ({InstrumentTuning tuning, double a4, TunerLook look});

const double lowestA4 = 415, highestA4 = 466;

class TunerSettingsNotifier extends Notifier<TunerSettings> {
  static const _key = 'tuner';

  @override
  TunerSettings build() {
    var m = const <String, Object?>{};
    try {
      final raw = ref.watch(sharedPreferencesInstanceProvider).getString(_key);
      if (raw != null) m = jsonDecode(raw) as Map<String, Object?>;
    } catch (_) {/* as usual */}
    return (
      tuning: builtInTunings.firstWhere((t) => t.id == m['tuning'],
          orElse: () => tuningChromatic),
      a4: m['a4'] is num
          ? (m['a4']! as num).toDouble().clamp(lowestA4, highestA4)
          : 440,
      look: TunerLook.values.asNameMap()[m['look']] ?? TunerLook.arc,
    );
  }

  Future<void> set({InstrumentTuning? tuning, double? a4, TunerLook? look}) async {
    state = (
      tuning: tuning ?? state.tuning,
      a4: (a4 ?? state.a4).clamp(lowestA4, highestA4),
      look: look ?? state.look,
    );
    await ref.read(sharedPreferencesInstanceProvider).setString(
        _key,
        jsonEncode({
          'tuning': state.tuning.id,
          'a4': state.a4,
          'look': state.look.name,
        }));
  }
}

final tunerSettingsProvider =
    NotifierProvider<TunerSettingsNotifier, TunerSettings>(
        TunerSettingsNotifier.new);
