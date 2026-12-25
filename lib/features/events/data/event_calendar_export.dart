import 'package:songsetcentral/core/files/share_file.dart';
import 'package:songsetcentral/core/calendar/ics.dart';
import 'package:songsetcentral/db/app_database.dart';

/// Maps a drift [Event] to an [IcsEvent]. [description] holds the localised,
/// pre-assembled logistics text (built by the caller, which has l10n).
IcsEvent eventToIcsEvent(Event e, {String description = ''}) {
  return IcsEvent(
    uid: '${e.id}@songsetcentral',
    summary: e.title,
    start: e.startsAt,
    end: e.endsAt,
    location: e.location,
    description: description.isEmpty ? null : description,
  );
}

/// Writes the events to a temporary `.ics` file and opens the share sheet so
/// the user can add them to any calendar app (Phase 7 calendar integration).
Future<void> shareIcsCalendar(
  List<IcsEvent> events, {
  required String filename,
  String? subject,
}) async {
  final text = buildIcsCalendar(events);
  await shareText(
    text,
    name: '$filename.ics',
    mimeType: 'text/calendar',
    subject: subject,
  );
}
