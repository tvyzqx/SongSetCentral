import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/features/practice/data/range_history.dart';
import 'pitch_range.dart';

String _key(String profileId) => 'practice_range_$profileId';

/// The user's persisted [PitchRange] for one practice profile (voice/guitar/…),
/// keyed by profile id in shared_preferences. Exercises orient to this; updating
/// it (manually or by singing/playing in) takes effect immediately.
class PracticeRangeNotifier extends AsyncNotifier<PitchRange> {
  PracticeRangeNotifier(this.profileId);

  final String profileId;

  @override
  Future<PitchRange> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    final raw = prefs.getString(_key(profileId));
    if (raw == null) return PitchRange.defaultRange;
    try {
      return PitchRange.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } catch (_) {
      return PitchRange.defaultRange;
    }
  }

  Future<void> set(PitchRange range) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString(_key(profileId), jsonEncode(range.toJson()));
    state = AsyncData(range);
    // One dated snapshot per day feeds the range-progress view; coalescing in
    // [RangeHistoryNotifier] makes stepper tapping harmless.
    await ref.read(rangeHistoryProvider(profileId).notifier).record(range);
  }

  PitchRange get _current => state.value ?? PitchRange.defaultRange;

  Future<void> setLow(int midi) => set(_current.copyWith(
      lowMidi: midi.clamp(PitchRange.minPickMidi, _current.highMidi)));

  Future<void> setHigh(int midi) => set(_current.copyWith(
      highMidi: midi.clamp(_current.lowMidi, PitchRange.maxPickMidi)));
}

final practiceRangeProvider =
    AsyncNotifierProvider.family<PracticeRangeNotifier, PitchRange, String>(
  PracticeRangeNotifier.new,
);
