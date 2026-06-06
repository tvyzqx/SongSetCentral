/// Pure RFC 5545 (iCalendar) generation — no Flutter / drift dependencies so it
/// stays unit-testable. The events feature maps drift `Event` rows onto
/// [IcsEvent] and shares the resulting `.ics` text (Phase 7 calendar export).
library;

import 'dart:convert';

/// A calendar entry to serialise. Times are converted to UTC on output, so the
/// `.ics` is unambiguous regardless of the importing device's timezone.
class IcsEvent {
  const IcsEvent({
    required this.uid,
    required this.summary,
    required this.start,
    this.end,
    this.location,
    this.description,
  });

  final String uid;
  final String summary;
  final DateTime start;

  /// Optional end. When null, a one-hour default duration is written so the
  /// event shows as a block rather than a zero-length instant.
  final DateTime? end;
  final String? location;
  final String? description;
}

const _prodId = '-//SongSetCentral//Events//EN';

/// Serialises a single event to a complete `VCALENDAR` document.
String buildIcsCalendar(
  Iterable<IcsEvent> events, {
  DateTime? now,
  String prodId = _prodId,
}) {
  final stamp = formatIcsUtc(now ?? DateTime.now());
  final b = StringBuffer();
  _line(b, 'BEGIN:VCALENDAR');
  _line(b, 'VERSION:2.0');
  _line(b, 'PRODID:${escapeIcsText(prodId)}');
  _line(b, 'CALSCALE:GREGORIAN');
  for (final e in events) {
    _writeEvent(b, e, stamp);
  }
  _line(b, 'END:VCALENDAR');
  return b.toString();
}

void _writeEvent(StringBuffer b, IcsEvent e, String stamp) {
  final end = e.end ?? e.start.add(const Duration(hours: 1));
  _line(b, 'BEGIN:VEVENT');
  _line(b, 'UID:${escapeIcsText(e.uid)}');
  _line(b, 'DTSTAMP:$stamp');
  _line(b, 'DTSTART:${formatIcsUtc(e.start)}');
  _line(b, 'DTEND:${formatIcsUtc(end)}');
  _line(b, 'SUMMARY:${escapeIcsText(e.summary)}');
  final loc = e.location;
  if (loc != null && loc.trim().isNotEmpty) {
    _line(b, 'LOCATION:${escapeIcsText(loc)}');
  }
  final desc = e.description;
  if (desc != null && desc.trim().isNotEmpty) {
    _line(b, 'DESCRIPTION:${escapeIcsText(desc)}');
  }
  _line(b, 'END:VEVENT');
}

/// Writes one content line, folded to <=75 octets, terminated with CRLF.
void _line(StringBuffer b, String content) {
  b.write(foldIcsLine(content));
  b.write('\r\n');
}

/// Joins `label: value` lines for a multi-line DESCRIPTION, skipping entries
/// whose value is null or blank. Returns an empty string when nothing remains.
String joinDescriptionLines(List<(String, String?)> entries) {
  final lines = <String>[];
  for (final (label, value) in entries) {
    if (value != null && value.trim().isNotEmpty) {
      lines.add('$label: ${value.trim()}');
    }
  }
  return lines.join('\n');
}

/// `yyyyMMddTHHmmssZ` in UTC.
String formatIcsUtc(DateTime dt) {
  final u = dt.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  final y = u.year.toString().padLeft(4, '0');
  return '$y${two(u.month)}${two(u.day)}T${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
}

/// Escapes a TEXT value per RFC 5545 §3.3.11 (backslash first).
String escapeIcsText(String value) {
  return value
      .replaceAll('\\', '\\\\')
      .replaceAll(';', '\\;')
      .replaceAll(',', '\\,')
      .replaceAll('\r\n', '\\n')
      .replaceAll('\n', '\\n')
      .replaceAll('\r', '\\n');
}

/// Folds a content line so no physical line exceeds 75 octets (RFC 5545 §3.1).
/// Continuation lines start with a single space. Folding happens on code-point
/// boundaries (counting UTF-8 octets) so multi-byte characters never split.
String foldIcsLine(String line) {
  if (utf8.encode(line).length <= 75) return line;
  final sb = StringBuffer();
  var budget = 75;
  for (final rune in line.runes) {
    final ch = String.fromCharCode(rune);
    final n = utf8.encode(ch).length;
    if (budget - n < 0) {
      sb.write('\r\n ');
      budget = 75 - 1; // the continuation space occupies one octet
    }
    sb.write(ch);
    budget -= n;
  }
  return sb.toString();
}
