import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:songsetcentral/core/backup/db_backup_codec.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/music/mxl.dart' show isZip;
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';

typedef _Row = Map<String, Object?>;

/// A backup that was read, not restored yet.
class OpenBackup {
  const OpenBackup({
    required this.data,
    required this.files,
    required this.settings,
    required this.at,
  });

  final DbBackup data;

  /// Files by their key in the store they come from.
  final Map<String, Uint8List> files;
  final Map<String, Object?> settings;
  final DateTime? at;
}

/// What restoring did or would do, by table.
class BackupResult {
  final Map<String, int> added = {};
  final Map<String, int> there = {};
  int files = 0;

  int get total => added.values.fold(0, (a, b) => a + b);
}

class _Preview implements Exception {
  const _Preview();
}

/// Everything on this device in one ZIP file, and back. Restoring adds what is
/// missing and changes nothing that is there: a second time it does nothing.
///
/// Files of a server are not in it, they come from there again; those the
/// server never got are.
class FullBackup {
  FullBackup(this._db, this._files, this._prefs);

  final AppDatabase _db;
  final FileStore _files;
  final Future<SharedPreferences> Function() _prefs;

  static const _data = 'backup.json';
  static const _settings = 'settings.json';
  static const _folder = 'files/';

  /// Settings that are the person's, by the beginning of their name. Never
  /// passwords, keys or addresses of services.
  static const _mine = [
    'song_view_', 'reading_', 'read_pitch', 'ink_show_', 'stage_', 'sing_', 'keep_copies', //
    'reminders_', 'a11y_', 'theme_mode', 'app_locale', 'syllables_own',
    'recent_songs', 'practice_range_', 'text_reviews', 'profile_', //
  ];

  Future<Uint8List> export() async {
    final tables = <String, List<_Row>>{};
    for (final t in _db.allTables) {
      final name = t.actualTableName;
      if (name == 'stored_files') continue;
      tables[name] = [
        for (final r in await _db.customSelect('SELECT * FROM "$name"').get())
          {...r.data},
      ];
    }
    final archive = Archive();
    final done = <String>{};
    void add(String key, Uint8List bytes) {
      if (done.add(key)) {
        archive.addFile(ArchiveFile.bytes('$_folder$key', bytes));
      }
    }

    for (final key in await _files.list(FileStore.localSpace)) {
      if (await _files.read(key) case final bytes?) add(key, bytes);
    }
    for (final a in tables['song_attachments']!) {
      // Kept by their path, by an early version of the app.
      if (a['file_key'] == null && a['local_path'] is String) {
        final bytes = await _files.readPath(a['local_path']! as String);
        if (bytes != null) {
          final key = FileStore.newKey(
              FileStore.localSpace, '${a['title'] ?? a['local_path']}');
          a['file_key'] = key;
          a['local_path'] = null;
          add(key, bytes);
        }
      }
      await _unsent(a['file_key'], a['revision'], add);
    }
    for (final v in tables['song_versions']!) {
      final own = v['score_file_remote_id'] == null ? 0 : 1;
      await _unsent(v['score_file_key'], own, add);
    }
    final prefs = await _prefs();
    archive
      ..addFile(ArchiveFile.string(
          _data,
          encodeDbBackup(
              schemaVersion: _db.schemaVersion, tables: tables)))
      ..addFile(ArchiveFile.string(
          _settings,
          jsonEncode({
            for (final k in prefs.getKeys())
              if (_mine.any(k.startsWith)) k: prefs.get(k),
          })));
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  /// A file in the space of a server that the server does not have.
  Future<void> _unsent(Object? key, Object? revision,
      void Function(String key, Uint8List bytes) add) async {
    if (key is! String || revision != 0) return;
    if (await _files.read(key) case final bytes?) add(key, bytes);
  }

  /// Reads a backup of any version of the app: the ZIP file, or the JSON file
  /// of earlier ones. Throws [FormatException] for anything else.
  OpenBackup open(Uint8List bytes) {
    if (!isZip(bytes)) {
      final text = utf8.decode(bytes);
      final data = decodeDbBackup(text);
      return OpenBackup(
        data: data,
        files: {
          for (final r in data.tables['stored_files'] ?? const <_Row>[])
            if (r['key'] is String && r['bytes'] is List<int>)
              r['key']! as String:
                  Uint8List.fromList(r['bytes']! as List<int>),
        },
        settings: const {},
        at: _time(text),
      );
    }
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const FormatException('Damaged archive');
    }
    final data = archive.findFile(_data);
    if (data == null) throw const FormatException('Not a backup');
    final text = utf8.decode(data.content);
    Map<String, Object?> settings = const {};
    if (archive.findFile(_settings) case final s?) {
      settings = (jsonDecode(utf8.decode(s.content)) as Map)
          .cast<String, Object?>();
    }
    return OpenBackup(
      data: decodeDbBackup(text),
      files: {
        for (final f in archive.files)
          if (f.isFile &&
              f.name.startsWith(_folder) &&
              !f.name.contains('..') &&
              f.name.substring(_folder.length).split('/').length == 2)
            f.name.substring(_folder.length): Uint8List.fromList(f.content),
      },
      settings: settings,
      at: _time(text),
    );
  }

  static DateTime? _time(String json) {
    final m = RegExp(r'"exportedAt":\s*"([^"]+)"').firstMatch(json);
    return DateTime.tryParse(m?[1] ?? '')?.toLocal();
  }

  bool isCompatible(OpenBackup b) =>
      b.data.schemaVersion >= 1 && b.data.schemaVersion <= _db.schemaVersion;

  /// What [add] would do; changes nothing.
  Future<BackupResult> preview(OpenBackup backup) async {
    final result = BackupResult();
    try {
      await _db.transaction(() async {
        await _merge(backup, result);
        throw const _Preview();
      });
    } on _Preview {
      // Everything is as it was.
    }
    result.files = 0;
    for (final k in backup.files.keys) {
      if (!await _files.exists(k)) result.files++;
    }
    return result;
  }

  /// Adds what is missing. Runs as a whole or not at all.
  Future<BackupResult> add(OpenBackup backup) async {
    final result = BackupResult();
    // The files first: rows must not point to nothing when this is
    // interrupted.
    for (final e in backup.files.entries) {
      if (await _files.exists(e.key)) continue;
      await _files.write(e.key, e.value);
      result.files++;
    }
    await _db.transaction(() => _merge(backup, result));
    await _restoreSettings(backup, overwrite: false);
    _db.markTablesUpdated(_db.allTables);
    return result;
  }

  /// Deletes everything and loads the backup.
  Future<BackupResult> replace(OpenBackup backup) async {
    final result = BackupResult();
    for (final e in backup.files.entries) {
      await _files.write(e.key, e.value);
      result.files++;
    }
    await _db.transaction(() async {
      for (final t in _db.allTables) {
        if (t.actualTableName == 'stored_files') continue;
        await _db.customStatement('DELETE FROM "${t.actualTableName}"');
      }
      await _merge(backup, result);
    });
    await _restoreSettings(backup, overwrite: true);
    _db.markTablesUpdated(_db.allTables);
    return result;
  }

  Future<void> _restoreSettings(OpenBackup b, {required bool overwrite}) async {
    final prefs = await _prefs();
    for (final e in b.settings.entries) {
      if (!_mine.any(e.key.startsWith)) continue;
      if (!overwrite && prefs.containsKey(e.key)) continue;
      switch (e.value) {
        case final bool v:
          await prefs.setBool(e.key, v);
        case final int v:
          await prefs.setInt(e.key, v);
        case final double v:
          await prefs.setDouble(e.key, v);
        case final String v:
          await prefs.setString(e.key, v);
        case final List<Object?> v:
          await prefs.setStringList(e.key, [for (final x in v) '$x']);
      }
    }
  }

  /// Rows that make up one thing with another row: they only come with it. The
  /// songs of a set that is here already must not get more.
  static const _partOf = {
    'setlist_items': ('setlist_id', 'setlists'),
    'song_sections': ('song_id', 'songs'),
    'song_parts': ('song_id', 'songs'),
    'song_tags': ('song_id', 'songs'),
    'workspace_tasks': ('rehearsal_id', 'rehearsals'),
    'event_documents': ('event_id', 'events'),
    'local_group_items': ('group_id', 'local_groups'),
  };

  /// What is restored first, because others point to it.
  static const _first = [
    'servers', 'organizations', 'workspaces', 'songs', 'song_versions', //
    'song_attachments', 'events', 'rehearsals', 'setlists',
    'availability_polls', 'posts', 'tags', 'practice_plans', 'song_voices',
    'local_groups', //
  ];

  /// Columns that point to a row of another table by its id.
  static const _pointers = {
    'song_id', 'version_id', 'active_version_id', 'setlist_id', 'event_id', //
    'rehearsal_id', 'poll_id', 'post_id', 'workspace_id', 'organization_id',
    'attachment_id', 'voice_id', 'parent_id', 'tag_id', 'plan_id',
    'channel_id', 'ref_id', 'item_id', //
  };

  Future<void> _merge(OpenBackup backup, BackupResult result) async {
    final tables = {for (final t in _db.allTables) t.actualTableName: t};
    // Servers that are here under another id, and rows of theirs.
    final ids = <String, String>{};
    final servers = <String, String>{};
    final fresh = <String, Set<Object?>>{};
    final practice = {
      for (final r in await _db
          .customSelect('SELECT song_id FROM practice_plan_items')
          .get())
        r.data['song_id'],
    };
    final names = [
      for (final n in _first) if (backup.data.tables.containsKey(n)) n,
      for (final n in backup.data.tables.keys)
        if (!_first.contains(n)) n,
    ];
    for (final name in names) {
      final table = tables[name];
      if (table == null || name == 'stored_files') continue;
      final columns = {for (final c in table.$columns) c.name};
      final keys = [for (final c in table.$primaryKey) c.name];
      for (final raw in backup.data.tables[name]!) {
        final row = {
          for (final e in raw.entries)
            if (columns.contains(e.key)) e.key: e.value,
        };
        if (row.isEmpty) continue;
        final id = row[keys.first];
        if (name == 'servers') {
          final same = await _db.customSelect(
            'SELECT id FROM servers WHERE url = ?',
            variables: [Variable(row['url'])],
          ).getSingleOrNull();
          row['cursors_json'] = '{}';
          row['last_error'] = 'signedOut';
          if (same != null && same.data['id'] != id) {
            servers['$id'] = same.data['id'] as String;
          }
          if (same != null) {
            // Look at everything there once more.
            await _db.customStatement(
              "UPDATE servers SET cursors_json = '{}' WHERE id = ?",
              [same.data['id']],
            );
            _count(result.there, name);
            continue;
          }
        }
        _translate(name, row, servers, ids);
        if (_partOf[name] case (final column, final parent)?
            when row[column] != null &&
                !(fresh[parent]?.contains(row[column]) ?? false)) {
          _count(result.there, name);
          continue;
        }
        if (name == 'practice_plan_items' &&
            row['song_id'] != null &&
            practice.contains(row['song_id'])) {
          _count(result.there, name);
          continue;
        }
        // Here under another id: from the same server.
        if (columns.contains('remote_id') &&
            row['server_id'] != null &&
            row['remote_id'] != null &&
            keys.length == 1) {
          final same = await _db.customSelect(
            'SELECT ${keys.first} AS k FROM "$name" '
            'WHERE server_id = ? AND remote_id = ? LIMIT 1',
            variables: [Variable(row['server_id']), Variable(row['remote_id'])],
          ).getSingleOrNull();
          if (same != null && name != 'ink_layers') {
            if (same.data['k'] != row[keys.first]) {
              ids['${row[keys.first]}'] = '${same.data['k']}';
            }
            _count(result.there, name);
            continue;
          }
        }
        final cols = row.keys.toList();
        final n = await _db.customUpdate(
          'INSERT OR IGNORE INTO "$name" '
          '(${cols.map((c) => '"$c"').join(', ')}) '
          'VALUES (${List.filled(cols.length, '?').join(', ')})',
          variables: [for (final c in cols) Variable(row[c])],
        );
        if (n > 0) {
          _count(result.added, name);
          fresh.putIfAbsent(name, () => {}).add(row[keys.first]);
        } else {
          _count(result.there, name);
        }
      }
    }
  }

  static void _count(Map<String, int> into, String name) =>
      into[name] = (into[name] ?? 0) + 1;

  static void _translate(String table, _Row row, Map<String, String> servers,
      Map<String, String> ids) {
    if (servers[row['server_id']] case final s?) row['server_id'] = s;
    if (ids.isEmpty) return;
    for (final c in _pointers) {
      if (ids[row[c]] case final id?) row[c] = id;
    }
    if (table == 'ink_layers') {
      // The key names what is drawn on.
      row['id'] = '${row['id']}'.split('/').map((p) => ids[p] ?? p).join('/');
    }
  }
}

final fullBackupProvider = Provider<FullBackup>((ref) => FullBackup(
      ref.watch(appDatabaseProvider),
      ref.watch(fileStoreProvider),
      () => ref.read(sharedPreferencesProvider.future),
    ));
