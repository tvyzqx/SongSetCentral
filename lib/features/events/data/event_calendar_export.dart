import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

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
  final dir = await getTemporaryDirectory();
  final file = File(p.join(dir.path, '$filename.ics'));
  await file.writeAsString(text);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'text/calendar')],
      subject: subject,
    ),
  );
}
