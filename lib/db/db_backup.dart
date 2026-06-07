import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/backup/db_backup_codec.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';

/// Whole-database export/restore (Phase 8). Dumps and reloads every table
/// generically via raw SQL over [AppDatabase.allTables], so it stays correct as
/// new tables are added (no per-table mapping to maintain). The pure JSON
/// encoding lives in `core/backup/db_backup_codec.dart`.
class DatabaseBackup {
  DatabaseBackup(this._db);

  final AppDatabase _db;

  List<String> get _tableNames =>
      _db.allTables.map((t) => t.actualTableName).toList();

  /// Serializes the entire database to a JSON backup string.
  Future<String> exportToJson() async {
    final tables = <String, List<Map<String, Object?>>>{};
    for (final name in _tableNames) {
      final rows = await _db.customSelect('SELECT * FROM "$name"').get();
      tables[name] = [for (final row in rows) Map.of(row.data)];
    }
    return encodeDbBackup(schemaVersion: _db.schemaVersion, tables: tables);
  }

  /// Whether [backup] was taken at the current schema version (raw rows assume
  /// the live column layout, so a mismatch must be refused).
  bool isCompatible(DbBackup backup) =>
      backup.schemaVersion == _db.schemaVersion;

  /// Replaces all data with [backup]'s — every existing row is cleared first.
  /// Runs in a single transaction (all-or-nothing) and returns the number of
  /// rows restored. Tables in the file that no longer exist are skipped.
  Future<int> restore(DbBackup backup) async {
    final valid = _tableNames.toSet();
    var restored = 0;
    await _db.transaction(() async {
      for (final name in _tableNames) {
        await _db.customStatement('DELETE FROM "$name"');
      }
      for (final entry in backup.tables.entries) {
        if (!valid.contains(entry.key)) continue;
        for (final row in entry.value) {
          if (row.isEmpty) continue;
          final cols = row.keys.toList();
          final colSql = cols.map((c) => '"$c"').join(', ');
          final placeholders = List.filled(cols.length, '?').join(', ');
          await _db.customStatement(
            'INSERT OR REPLACE INTO "${entry.key}" ($colSql) VALUES ($placeholders)',
            [for (final c in cols) row[c]],
          );
          restored++;
        }
      }
    });
    return restored;
  }
}

final databaseBackupProvider = Provider<DatabaseBackup>(
  (ref) => DatabaseBackup(ref.watch(appDatabaseProvider)),
);
