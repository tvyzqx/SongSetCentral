import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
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
    await ref.read(rangeHistoryProvider(profileId).notifier).add(range);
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

/// The voice, if the person has said how far it reaches.
final voiceRangeProvider = Provider<PitchRange?>((ref) {
  final range = ref.watch(practiceRangeProvider('voice')).value;
  return ref
          .watch(sharedPreferencesInstanceProvider)
          .containsKey(_key('voice'))
      ? range
      : null;
});

/// A range on one day.
typedef RangeDay = ({DateTime day, PitchRange range});

/// How a range has changed: one entry a day, the last one counts. Only on this
/// device and in its backup.
class RangeHistory extends Notifier<List<RangeDay>> {
  RangeHistory(this.profileId);

  final String profileId;

  static const _most = 400;

  String get _name => 'practice_range_history_$profileId';

  @override
  List<RangeDay> build() {
    final raw = ref.watch(sharedPreferencesInstanceProvider).getString(_name);
    if (raw == null) return const [];
    try {
      return [
        for (final e in (jsonDecode(raw) as List).cast<Map<String, Object?>>())
          (day: DateTime.parse(e['day'] as String), range: PitchRange.fromJson(e)),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> add(PitchRange range) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = [
      for (final d in state)
        if (d.day != today) d,
      (day: today, range: range),
    ];
    return _save(
        days.length > _most ? days.sublist(days.length - _most) : days);
  }

  Future<void> remove(DateTime day) => _save([
        for (final d in state)
          if (d.day != day) d,
      ]);

  Future<void> _save(List<RangeDay> days) async {
    state = days;
    await ref.read(sharedPreferencesInstanceProvider).setString(
        _name,
        jsonEncode([
          for (final d in days)
            {'day': d.day.toIso8601String(), ...d.range.toJson()},
        ]));
  }
}

final rangeHistoryProvider =
    NotifierProvider.family<RangeHistory, List<RangeDay>, String>(
        RangeHistory.new);
