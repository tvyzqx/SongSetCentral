import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/calendar/ics.dart';

void main() {
  group('formatIcsUtc', () {
    test('formats as basic UTC and pads fields', () {
      final dt = DateTime.utc(2026, 6, 6, 20, 5, 9);
      expect(formatIcsUtc(dt), '20260606T200509Z');
    });
    test('converts local time to UTC', () {
      final local = DateTime(2026, 1, 2, 3, 4, 5);
      expect(formatIcsUtc(local), formatIcsUtc(local.toUtc()));
      expect(formatIcsUtc(local).endsWith('Z'), isTrue);
    });
  });

  group('escapeIcsText', () {
    test('escapes backslash, comma, semicolon and newlines', () {
      expect(escapeIcsText('a,b;c\\d'), 'a\\,b\\;c\\\\d');
      expect(escapeIcsText('line1\nline2'), 'line1\\nline2');
      expect(escapeIcsText('crlf\r\nhere'), 'crlf\\nhere');
    });
    test('escapes backslash before other characters', () {
      // A literal backslash must not double-escape an introduced one.
      expect(escapeIcsText('\\;'), '\\\\\\;');
    });
  });

  group('foldIcsLine', () {
    test('short lines are untouched', () {
      expect(foldIcsLine('SUMMARY:Gig'), 'SUMMARY:Gig');
    });
    test('long lines fold to <=75 octets with leading space', () {
      final line = 'DESCRIPTION:${'x' * 200}';
      final folded = foldIcsLine(line);
      expect(folded.contains('\r\n '), isTrue);
      for (final physical in folded.split('\r\n')) {
        expect(utf8.encode(physical).length <= 75, isTrue);
      }
    });
    test('does not split multi-byte characters', () {
      final line = 'DESCRIPTION:${'ä' * 100}';
      final folded = foldIcsLine(line);
      // Unfolding (strip CRLF+space) must recover the original content.
      final unfolded = folded.replaceAll('\r\n ', '');
      expect(unfolded, line);
      for (final physical in folded.split('\r\n')) {
        expect(utf8.encode(physical).length <= 75, isTrue);
      }
    });
  });

  group('joinDescriptionLines', () {
    test('joins label/value pairs and skips blanks', () {
      final out = joinDescriptionLines([
        ('Type', 'Gig'),
        ('Contact', null),
        ('Parking', '   '),
        ('Notes', 'Bring cables'),
      ]);
      expect(out, 'Type: Gig\nNotes: Bring cables');
    });
    test('returns empty when nothing remains', () {
      expect(joinDescriptionLines([('A', null), ('B', '')]), '');
    });
  });

  group('buildIcsCalendar', () {
    final now = DateTime.utc(2026, 6, 6, 12);

    test('wraps events in a VCALENDAR with CRLF endings', () {
      final ics = buildIcsCalendar(
        [
          IcsEvent(
            uid: 'e1@songsetcentral',
            summary: 'Spring Concert',
            start: DateTime.utc(2026, 7, 1, 19),
            end: DateTime.utc(2026, 7, 1, 21),
            location: 'Town Hall',
            description: 'Type: Gig',
          ),
        ],
        now: now,
      );
      expect(ics.contains('\r\n'), isTrue);
      expect(ics.startsWith('BEGIN:VCALENDAR\r\n'), isTrue);
      expect(ics.contains('VERSION:2.0\r\n'), isTrue);
      expect(ics.contains('BEGIN:VEVENT\r\n'), isTrue);
      expect(ics.contains('UID:e1@songsetcentral\r\n'), isTrue);
      expect(ics.contains('DTSTAMP:20260606T120000Z\r\n'), isTrue);
      expect(ics.contains('DTSTART:20260701T190000Z\r\n'), isTrue);
      expect(ics.contains('DTEND:20260701T210000Z\r\n'), isTrue);
      expect(ics.contains('SUMMARY:Spring Concert\r\n'), isTrue);
      expect(ics.contains('LOCATION:Town Hall\r\n'), isTrue);
      expect(ics.contains('DESCRIPTION:Type: Gig\r\n'), isTrue);
      expect(ics.trimRight().endsWith('END:VCALENDAR'), isTrue);
    });

    test('defaults to a one-hour block when no end is given', () {
      final ics = buildIcsCalendar(
        [
          IcsEvent(
            uid: 'e2',
            summary: 'Rehearsal',
            start: DateTime.utc(2026, 7, 1, 19),
          ),
        ],
        now: now,
      );
      expect(ics.contains('DTSTART:20260701T190000Z\r\n'), isTrue);
      expect(ics.contains('DTEND:20260701T200000Z\r\n'), isTrue);
    });

    test('omits LOCATION and DESCRIPTION when blank', () {
      final ics = buildIcsCalendar(
        [
          IcsEvent(
            uid: 'e3',
            summary: 'Quiet',
            start: DateTime.utc(2026, 7, 1, 19),
            location: '   ',
            description: '',
          ),
        ],
        now: now,
      );
      expect(ics.contains('LOCATION:'), isFalse);
      expect(ics.contains('DESCRIPTION:'), isFalse);
    });

    test('escapes special characters in text fields', () {
      final ics = buildIcsCalendar(
        [
          IcsEvent(
            uid: 'e4',
            summary: 'Band, Choir; Night',
            start: DateTime.utc(2026, 7, 1, 19),
          ),
        ],
        now: now,
      );
      expect(ics.contains('SUMMARY:Band\\, Choir\\; Night\r\n'), isTrue);
    });
  });
}
