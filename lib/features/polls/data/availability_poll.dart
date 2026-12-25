/// Pure availability-poll logic (Phase 7, Doodle-style), free of Flutter/drift
/// deps so it stays unit-testable.
///
/// A poll's candidate dates are persisted as `optionsJson` (a JSON array of
/// `{"id","at"}` objects); each member's vote map is persisted per response as
/// `answersJson` (`{optionId: "yes"|"maybe"|"no"}`). These helpers
/// serialise/parse both and tally responses into per-option counts plus the
/// best date(s).
library;

import 'dart:convert';

/// Vote values for a single option.
const pollYes = 'yes';
const pollMaybe = 'maybe';
const pollNo = 'no';

/// A candidate date/time for a poll, with a stable id so options survive
/// add/remove without shifting the vote keys.
class PollOption {
  const PollOption({required this.id, required this.at});

  final String id;
  final DateTime at;

  Map<String, dynamic> toJson() =>
      {'id': id, 'at': at.toUtc().toIso8601String()};

  static PollOption fromJson(Map<String, dynamic> json) => PollOption(
        id: json['id'] as String,
        at: DateTime.parse(json['at'] as String).toLocal(),
      );
}

/// Serialises [options] to the `optionsJson` column value.
String encodePollOptions(List<PollOption> options) =>
    jsonEncode([for (final o in options) o.toJson()]);

/// Parses an `optionsJson` column value. Returns an empty list for blank/invalid
/// input so a malformed row never crashes the UI.
List<PollOption> decodePollOptions(String? json) {
  if (json == null || json.trim().isEmpty) return const [];
  try {
    final raw = jsonDecode(json);
    if (raw is! List) return const [];
    return [
      for (final e in raw)
        if (e is Map<String, dynamic>) PollOption.fromJson(e),
    ];
  } catch (_) {
    return const [];
  }
}

/// Serialises an answer map (optionId -> vote) to the `answersJson` value.
String encodeAnswers(Map<String, String> answers) => jsonEncode(answers);

/// Parses an `answersJson` column value into an optionId -> vote map.
Map<String, String> decodeAnswers(String? json) {
  if (json == null || json.trim().isEmpty) return {};
  try {
    final raw = jsonDecode(json);
    if (raw is! Map) return {};
    return {
      for (final entry in raw.entries)
        if (entry.value is String) '${entry.key}': entry.value as String,
    };
  } catch (_) {
    return {};
  }
}

/// Per-option vote breakdown.
class OptionTally {
  const OptionTally({this.yes = 0, this.maybe = 0, this.no = 0});

  final int yes;
  final int maybe;
  final int no;

  int get responses => yes + maybe + no;

  /// Ranking score — a firm yes is worth two, a maybe one, a no nothing.
  int get score => yes * 2 + maybe;

  OptionTally _add(String vote) => switch (vote) {
        pollYes => OptionTally(yes: yes + 1, maybe: maybe, no: no),
        pollMaybe => OptionTally(yes: yes, maybe: maybe + 1, no: no),
        pollNo => OptionTally(yes: yes, maybe: maybe, no: no + 1),
        _ => this,
      };
}

/// Tallies [responses] (each an optionId -> vote map) across [options]. Every
/// option is present in the result, even with no votes.
Map<String, OptionTally> tallyPoll(
  List<PollOption> options,
  Iterable<Map<String, String>> responses,
) {
  final result = {for (final o in options) o.id: const OptionTally()};
  for (final answers in responses) {
    for (final entry in answers.entries) {
      final current = result[entry.key];
      if (current == null) continue; // ignore votes for removed options
      result[entry.key] = current._add(entry.value);
    }
  }
  return result;
}

/// The option id(s) with the highest [OptionTally.score]. Returns every id tied
/// for the top so the UI can highlight ties; empty when nothing has any votes.
List<String> bestOptionIds(Map<String, OptionTally> tallies) {
  var best = 0;
  for (final t in tallies.values) {
    if (t.score > best) best = t.score;
  }
  if (best == 0) return const [];
  return [
    for (final entry in tallies.entries)
      if (entry.value.score == best) entry.key,
  ];
}
