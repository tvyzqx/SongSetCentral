import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';

import 'chord_grips.dart';

/// The instrument chords are shown for, and whether it is strung for the left
/// hand; only on this device.
typedef ChordSettings = ({ChordInstrument instrument, bool left});

class ChordSettingsNotifier extends Notifier<ChordSettings> {
  static const _instrument = 'chord_instrument';
  static const _left = 'chord_left_handed';

  @override
  ChordSettings build() {
    final prefs = ref.watch(sharedPreferencesInstanceProvider);
    return (
      instrument:
          ChordInstrument.values.asNameMap()[prefs.getString(_instrument)] ??
              ChordInstrument.guitar,
      left: prefs.getBool(_left) ?? false,
    );
  }

  Future<void> set({ChordInstrument? instrument, bool? left}) async {
    state = (
      instrument: instrument ?? state.instrument,
      left: left ?? state.left,
    );
    final prefs = ref.read(sharedPreferencesInstanceProvider);
    await prefs.setString(_instrument, state.instrument.name);
    await prefs.setBool(_left, state.left);
  }
}

final chordSettingsProvider =
    NotifierProvider<ChordSettingsNotifier, ChordSettings>(
        ChordSettingsNotifier.new);
