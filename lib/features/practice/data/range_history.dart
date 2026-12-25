import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart';

String _key(String profileId) => 'practice_range_history_$profileId';

/// One dated snapshot of the user's stored range — the raw material for the
/// "how has my range grown" progress view.
class RangeHistoryEntry {
  const RangeHistoryEntry({
    required this.date,
    required this.lowMidi,
    required this.highMidi,
  });

  final DateTime date;
  final int lowMidi;
  final int highMidi;

  Map<String, Object?> toJson() => {
        'date': date.toIso8601String(),
        'low': lowMidi,
        'high': highMidi,
      };

  factory RangeHistoryEntry.fromJson(Map<String, Object?> json) =>
      RangeHistoryEntry(
        date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
        lowMidi: (json['low'] as num?)?.toInt() ?? 48,
        highMidi: (json['high'] as num?)?.toInt() ?? 72,
      );

  /// Same calendar day (local time) as [other]?
  bool sameDay(DateTime other) =>
      date.year == other.year &&
      date.month == other.month &&
      date.day == other.day;
}

/// Per-profile range history, appended whenever the stored range changes —
/// at most one entry per calendar day (the latest wins), capped at [_cap].
/// Stored as a shared_preferences JSON list next to the range itself; move to
/// a Drift table (with SyncColumns) if range history should ever sync.
class RangeHistoryNotifier extends AsyncNotifier<List<RangeHistoryEntry>> {
  RangeHistoryNotifier(this.profileId);

  final String profileId;

  static const _cap = 180;

  @override
  Future<List<RangeHistoryEntry>> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    final raw = prefs.getString(_key(profileId));
    if (raw == null) return const [];
    try {
      return [
        for (final e in jsonDecode(raw) as List)
          RangeHistoryEntry.fromJson(e as Map<String, Object?>),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> record(PitchRange range) async {
    final now = DateTime.now();
    final entries = [
      for (final e in state.value ?? await future)
        if (!e.sameDay(now)) e,
      RangeHistoryEntry(
          date: now, lowMidi: range.lowMidi, highMidi: range.highMidi),
    ];
    final trimmed = entries.length > _cap
        ? entries.sublist(entries.length - _cap)
        : entries;
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString(
        _key(profileId), jsonEncode([for (final e in trimmed) e.toJson()]));
    state = AsyncData(trimmed);
  }
}

final rangeHistoryProvider = AsyncNotifierProvider.family<RangeHistoryNotifier,
    List<RangeHistoryEntry>, String>(
  RangeHistoryNotifier.new,
);
