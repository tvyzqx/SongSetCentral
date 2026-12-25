import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/backup/db_backup_codec.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';

/// Whole-database export/restore (Phase 8). Dumps and reloads every table
/// generically via raw SQL over [AppDatabase.allTables], so it stays correct as
/// new tables are added (no per-table mapping to maintain). The pure JSON
/// encoding lives in `core/backup/db_backup_codec.dart`.
///
/// The files that exist only on this device (original scores, own PDFs) go
/// along as rows of `stored_files`; files of a server and downloads do not,
/// they come back from there.
class DatabaseBackup {
  DatabaseBackup(this._db, {FileStore? files})
      : _files = files ?? MemoryFileStore();

  final AppDatabase _db;
  final FileStore _files;

  static const _filesTable = 'stored_files';

  List<String> get _tableNames =>
      _db.allTables.map((t) => t.actualTableName).toList();

  /// Serializes the entire database to a JSON backup string.
  Future<String> exportToJson() async {
    final tables = <String, List<Map<String, Object?>>>{};
    for (final name in _tableNames) {
      if (name == _filesTable) continue;
      final rows = await _db.customSelect('SELECT * FROM "$name"').get();
      tables[name] = [for (final row in rows) Map.of(row.data)];
    }
    tables[_filesTable] = [
      for (final key in await _files.list(FileStore.localSpace))
        if (await _files.read(key) case final bytes?)
          {'key': key, 'bytes': bytes},
    ];
    return encodeDbBackup(schemaVersion: _db.schemaVersion, tables: tables);
  }

  /// Whether [backup] can be restored: taken at this schema version or an
  /// earlier one. Up to now every new version only added tables and columns
  /// that may be empty, so older rows still fit; newer ones may not.
  bool isCompatible(DbBackup backup) =>
      backup.schemaVersion >= 1 && backup.schemaVersion <= _db.schemaVersion;

  /// Replaces all data with [backup]'s — every existing row is cleared first.
  /// Runs in a single transaction (all-or-nothing) and returns the number of
  /// rows restored. Tables in the file that no longer exist are skipped.
  Future<int> restore(DbBackup backup) async {
    final valid = _tableNames.toSet();
    var restored = 0;
    await _db.transaction(() async {
      for (final name in _tableNames) {
        if (name == _filesTable) continue;
        await _db.customStatement('DELETE FROM "$name"');
      }
      for (final entry in backup.tables.entries) {
        if (!valid.contains(entry.key) || entry.key == _filesTable) continue;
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
      // The sign-in is not in a backup, and the files of servers are not
      // either: receive everything again after signing in.
      await _db.customStatement(
        "UPDATE servers SET cursors_json = '{}', last_error = 'signedOut'",
      );
    });
    for (final row in backup.tables[_filesTable] ?? const []) {
      final key = row['key'];
      final bytes = row['bytes'];
      if (key is String && bytes is List<int>) {
        await _files.write(key, Uint8List.fromList(bytes));
      }
    }
    return restored;
  }
}

final databaseBackupProvider = Provider<DatabaseBackup>(
  (ref) => DatabaseBackup(
    ref.watch(appDatabaseProvider),
    files: ref.watch(fileStoreProvider),
  ),
);
