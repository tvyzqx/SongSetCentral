import 'package:flutter/foundation.dart';

import 'package:songsetcentral/db/app_database.dart';

/// When the person wants to be reminded. Off until they switch it on.
@immutable
class ReminderSettings {
  const ReminderSettings({
    this.on = false,
    this.eventHours = 24,
    this.rehearsalHours = 3,
    this.replies = true,
  });

  final bool on;

  /// Hours before a date; null = not at all.
  final int? eventHours;
  final int? rehearsalHours;

  /// Also when their reply is missing.
  final bool replies;

  static const choices = [1, 2, 3, 12, 24, 48, 168];

  ReminderSettings copyWith({
    bool? on,
    int? Function()? eventHours,
    int? Function()? rehearsalHours,
    bool? replies,
  }) =>
      ReminderSettings(
        on: on ?? this.on,
        eventHours: eventHours == null ? this.eventHours : eventHours(),
        rehearsalHours:
            rehearsalHours == null ? this.rehearsalHours : rehearsalHours(),
        replies: replies ?? this.replies,
      );
}

enum ReminderKind { event, rehearsal, reply, poll }

@immutable
class Reminder {
  const Reminder({
    required this.kind,
    required this.title,
    required this.at,
    required this.route,
    this.start,
  });

  final ReminderKind kind;
  final String title;
  final DateTime at;

  /// What opens when it is tapped.
  final String route;
  final DateTime? start;

  @override
  String toString() => '$kind $title $at';
}

/// iOS keeps 64 at most.
const int maxReminders = 50;

/// What is to be planned, the next ones first. [replied] has what the person
/// replied to dates and rehearsals, by id; [answered] the polls they answered.
List<Reminder> planReminders({
  required ReminderSettings settings,
  required DateTime now,
  required List<Event> events,
  required List<Rehearsal> rehearsals,
  required List<AvailabilityPoll> polls,
  required Map<String, String> replied,
  required Set<String> answered,

  /// Groups in which nobody asks this person: admins see all of them.
  Set<String> notAsked = const {},
}) {
  if (!settings.on) return const [];
  final out = <Reminder>[];
  void date(ReminderKind kind, String id, String title, String workspace,
      DateTime start, int? hours, String route) {
    if (!start.isAfter(now) || notAsked.contains(workspace)) return;
    final reply = replied[id];
    // Who is not coming does not have to be told.
    if (reply == 'no') return;
    if (hours != null) {
      out.add(Reminder(
        kind: kind,
        title: title,
        at: start.subtract(Duration(hours: hours)),
        route: route,
        start: start,
      ));
    }
    if (settings.replies && reply == null && workspace != 'local') {
      out.add(Reminder(
        kind: ReminderKind.reply,
        title: title,
        // At a time when people look at their phone.
        at: DateTime(start.year, start.month, start.day - 3, 18),
        route: route,
        start: start,
      ));
    }
  }

  for (final e in events) {
    if (e.deleted) continue;
    date(ReminderKind.event, e.id, e.title, e.workspaceId, e.startsAt,
        settings.eventHours, '/collaborate/events/${e.id}');
  }
  for (final r in rehearsals) {
    if (r.deleted || r.startsAt == null) continue;
    date(ReminderKind.rehearsal, r.id, r.title, r.workspaceId, r.startsAt!,
        settings.rehearsalHours, '/collaborate/rehearsals/${r.id}');
  }
  if (settings.replies) {
    for (final p in polls) {
      final made = p.createdAt;
      if (p.deleted ||
          p.closed ||
          made == null ||
          p.workspaceId == 'local' ||
          notAsked.contains(p.workspaceId) ||
          answered.contains(p.id)) {
        continue;
      }
      out.add(Reminder(
        kind: ReminderKind.poll,
        title: p.title,
        at: DateTime(made.year, made.month, made.day + 2, 18),
        route: '/collaborate/polls/${p.id}',
      ));
    }
  }
  final due = [for (final r in out) if (r.at.isAfter(now)) r]
    ..sort((a, b) => a.at.compareTo(b.at));
  return due.take(maxReminders).toList();
}
