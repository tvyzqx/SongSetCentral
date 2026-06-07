/// Pure (de)serialization for a full-database backup (Phase 8).
///
/// The database layer (`db/db_backup.dart`) dumps every table as raw SQLite
/// rows (column → int/double/String/null, and — defensively — byte blobs) and
/// hands them here to become a single JSON document, and back. Keeping the
/// encoding pure makes the format unit-testable without a database.
library;

import 'dart:convert';
import 'dart:typed_data';

/// Bump when the on-disk envelope shape changes incompatibly.
const int dbBackupFormatVersion = 1;

/// A decoded full-DB backup: the app schema it came from and the raw rows keyed
/// by table name.
class DbBackup {
  const DbBackup({
    required this.formatVersion,
    required this.schemaVersion,
    required this.tables,
  });

  final int formatVersion;

  /// The drift `schemaVersion` the backup was taken at — restore should refuse a
  /// mismatch (raw rows assume the live column layout).
  final int schemaVersion;

  /// table name → list of rows (column → value).
  final Map<String, List<Map<String, Object?>>> tables;

  int get rowCount =>
      tables.values.fold(0, (sum, rows) => sum + rows.length);
}

/// Serializes [tables] (raw SQLite rows) to a pretty-printed JSON backup.
String encodeDbBackup({
  required int schemaVersion,
  required Map<String, List<Map<String, Object?>>> tables,
  DateTime? exportedAt,
}) {
  return const JsonEncoder.withIndent('  ').convert({
    'app': 'songsetcentral',
    'type': 'db-backup',
    'formatVersion': dbBackupFormatVersion,
    'schemaVersion': schemaVersion,
    'exportedAt': (exportedAt ?? DateTime.now()).toUtc().toIso8601String(),
    'tables': {
      for (final entry in tables.entries)
        entry.key: [
          for (final row in entry.value)
            {for (final c in row.entries) c.key: _encodeValue(c.value)},
        ],
    },
  });
}

/// Parses a full-DB backup [source]. Throws [FormatException] when it isn't a
/// recognisable SongSetCentral DB backup.
DbBackup decodeDbBackup(String source) {
  final dynamic root = json.decode(source);
  if (root is! Map || root['type'] != 'db-backup') {
    throw const FormatException('Not a SongSetCentral database backup');
  }
  final tablesRaw = root['tables'];
  final tables = <String, List<Map<String, Object?>>>{};
  if (tablesRaw is Map) {
    for (final entry in tablesRaw.entries) {
      final rows = <Map<String, Object?>>[];
      final list = entry.value;
      if (list is List) {
        for (final r in list) {
          if (r is Map) {
            rows.add({
              for (final c in r.entries) c.key.toString(): _decodeValue(c.value),
            });
          }
        }
      }
      tables[entry.key.toString()] = rows;
    }
  }
  return DbBackup(
    formatVersion: _int(root['formatVersion']) ?? 0,
    schemaVersion: _int(root['schemaVersion']) ?? 0,
    tables: tables,
  );
}

// SQLite values are int/double/String/null; byte blobs (none today, but
// future-proofed) are wrapped so JSON can carry them.
Object? _encodeValue(Object? v) {
  if (v is Uint8List) return {r'$bin': base64Encode(v)};
  return v;
}

Object? _decodeValue(Object? v) {
  if (v is Map && v[r'$bin'] is String) {
    return base64Decode(v[r'$bin'] as String);
  }
  return v;
}

int? _int(Object? v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}
