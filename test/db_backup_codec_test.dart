import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/backup/db_backup_codec.dart';

void main() {
  test('round-trips tables, schema version and primitive values', () {
    final tables = <String, List<Map<String, Object?>>>{
      'songs': [
        {'id': 'a', 'title': 'One', 'bpm': 120, 'isFavorite': 1, 'gain': 0.5},
        {'id': 'b', 'title': 'Two', 'bpm': null},
      ],
      'tags': [
        {'id': 't1', 'label': 'rock'},
      ],
    };
    final decoded = decodeDbBackup(
      encodeDbBackup(schemaVersion: 1, tables: tables),
    );

    expect(decoded.formatVersion, dbBackupFormatVersion);
    expect(decoded.schemaVersion, 1);
    expect(decoded.tables.keys, containsAll(['songs', 'tags']));
    expect(decoded.tables['songs'], hasLength(2));
    expect(decoded.tables['songs']!.first['title'], 'One');
    expect(decoded.tables['songs']!.first['bpm'], 120);
    expect(decoded.tables['songs']!.last['bpm'], isNull);
    expect(decoded.rowCount, 3);
  });

  test('byte blobs survive the round-trip via base64', () {
    final blob = Uint8List.fromList([0, 1, 2, 250, 255]);
    final tables = <String, List<Map<String, Object?>>>{
      'attachments': [
        {'id': 'x', 'bytes': blob},
      ],
    };
    final decoded = decodeDbBackup(
      encodeDbBackup(schemaVersion: 1, tables: tables),
    );
    final restored = decoded.tables['attachments']!.single['bytes'];
    expect(restored, isA<Uint8List>());
    expect(restored, equals(blob));
  });

  test('rejects files that are not a database backup', () {
    expect(() => decodeDbBackup('{"type":"library-backup"}'),
        throwsFormatException);
    expect(() => decodeDbBackup('nonsense'), throwsFormatException);
  });

  test('encoded document is valid, typed JSON', () {
    final out = encodeDbBackup(
      schemaVersion: 1,
      tables: const {'songs': []},
      exportedAt: DateTime.utc(2026, 6, 7),
    );
    final map = json.decode(out) as Map<String, dynamic>;
    expect(map['type'], 'db-backup');
    expect(map['schemaVersion'], 1);
    expect(map['exportedAt'], '2026-06-07T00:00:00.000Z');
  });
}
