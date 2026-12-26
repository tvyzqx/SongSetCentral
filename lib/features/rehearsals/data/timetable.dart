import 'dart:convert';

import 'package:flutter/foundation.dart';

/// In which order a rehearsal goes, how long each song takes and what is on
/// now. Kept apart from the list of songs, which earlier versions of the app
/// write whole.
@immutable
class RehearsalPlan {
  const RehearsalPlan({
    this.order = const [],
    this.minutes = const {},
    this.now,
    this.since,
  });

  /// Ids of tasks; songs that are not in it come after them.
  final List<String> order;
  final Map<String, int> minutes;
  final String? now;
  final DateTime? since;

  RehearsalPlan copyWith({
    List<String>? order,
    Map<String, int>? minutes,
    String? Function()? now,
    DateTime? Function()? since,
  }) =>
      RehearsalPlan(
        order: order ?? this.order,
        minutes: minutes ?? this.minutes,
        now: now == null ? this.now : now(),
        since: since == null ? this.since : since(),
      );

  /// [ids] in the order of the plan.
  List<String> arrange(Iterable<String> ids) {
    final all = ids.toList();
    return [
      for (final id in order)
        if (all.contains(id)) id,
      for (final id in all)
        if (!order.contains(id)) id,
    ];
  }

  /// When each of [ids], in order, begins. Null from where a time is missing:
  /// a guess would only look exact.
  Map<String, DateTime> starts(List<String> ids, DateTime? begin) {
    final out = <String, DateTime>{};
    var at = begin;
    for (final id in ids) {
      if (at == null) break;
      out[id] = at;
      final m = minutes[id];
      at = m == null ? null : at.add(Duration(minutes: m));
    }
    return out;
  }

  int total(Iterable<String> ids) =>
      ids.fold(0, (sum, id) => sum + (minutes[id] ?? 0));

  String? encode() => order.isEmpty && minutes.isEmpty && now == null
      ? null
      : jsonEncode({
          if (order.isNotEmpty) 'order': order,
          if (minutes.isNotEmpty) 'minutes': minutes,
          'now': ?now,
          'since': ?since?.toUtc().toIso8601String(),
        });

  static RehearsalPlan decode(String? json) {
    if (json == null || json.isEmpty) return const RehearsalPlan();
    try {
      final map = jsonDecode(json);
      if (map is! Map) return const RehearsalPlan();
      return RehearsalPlan(
        order: [...?(map['order'] as List?)?.whereType<String>()],
        minutes: {
          for (final e in (map['minutes'] as Map? ?? const {}).entries)
            if (e.value is num) '${e.key}': (e.value as num).toInt(),
        },
        now: map['now'] is String ? map['now'] as String : null,
        since: DateTime.tryParse('${map['since']}')?.toLocal(),
      );
    } catch (_) {
      return const RehearsalPlan();
    }
  }
}
