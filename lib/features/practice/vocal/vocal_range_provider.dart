import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'vocal_range.dart';

const String _key = 'vocal_range';

/// The singer's persisted [VocalRange] (shared_preferences). Exercises orient to
/// this; updating it (manually or by singing) takes effect immediately.
class VocalRangeNotifier extends AsyncNotifier<VocalRange> {
  @override
  Future<VocalRange> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    final raw = prefs.getString(_key);
    if (raw == null) return VocalRange.defaultRange;
    try {
      return VocalRange.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } catch (_) {
      return VocalRange.defaultRange;
    }
  }

  Future<void> set(VocalRange range) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString(_key, jsonEncode(range.toJson()));
    state = AsyncData(range);
  }

  VocalRange get _current => state.value ?? VocalRange.defaultRange;

  Future<void> setLow(int midi) =>
      set(_current.copyWith(lowMidi: midi.clamp(VocalRange.minPickMidi, _current.highMidi)));

  Future<void> setHigh(int midi) =>
      set(_current.copyWith(highMidi: midi.clamp(_current.lowMidi, VocalRange.maxPickMidi)));
}

final vocalRangeProvider =
    AsyncNotifierProvider<VocalRangeNotifier, VocalRange>(VocalRangeNotifier.new);
