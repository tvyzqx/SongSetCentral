// One file with everything: on a new device all is back, on a used one nothing
// is overwritten, and a second time nothing happens.
import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/db/db_backup.dart';
import 'package:songsetcentral/db/full_backup.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';

typedef Row = Map<String, Object?>;

void main() {
  AppDatabase open() {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  Future<SharedPreferences> prefs() => SharedPreferences.getInstance();
  Future<List<Row>> all(AppDatabase db, String table) async => [
        for (final r in await db
            .customSelect('SELECT * FROM "$table" ORDER BY rowid')
            .get())
          r.data,
      ];

  /// Two rows in every table, with every column filled.
  Future<void> fill(AppDatabase db, [String mark = '']) async {
    for (final t in db.allTables) {
      final name = t.actualTableName;
      if (name == 'stored_files') continue;
      for (var i = 0; i < 2; i++) {
        final cols = t.$columns;
        await db.customStatement(
          'INSERT INTO "$name" (${cols.map((c) => '"${c.name}"').join(', ')}) '
          'VALUES (${cols.map((_) => '?').join(', ')})',
          [
            for (final c in cols)
              switch (c.name) {
                // Belongs together, as in life.
                'song_id' => 'songs-$i$mark',
                'setlist_id' => 'setlists-$i$mark',
                'rehearsal_id' => 'rehearsals-$i$mark',
                'event_id' => 'events-$i$mark',
                'group_id' => 'local_groups-$i$mark',
                'server_id' => 'servers-$i$mark',
                'url' => 'https://$i.example.org$mark',
                'id' || 'remote_id' => '$name-$i$mark',
                _ => switch (c.type.toString()) {
                    _ when c.$name.endsWith('_json') => '{}',
                    'DriftSqlType.int' || 'DriftSqlType.dateTime' => 1000 + i,
                    'DriftSqlType.bool' => i,
                    'DriftSqlType.double' => i + 0.5,
                    _ => '${c.name} $i$mark ä',
                  },
              },
          ],
        );
      }
    }
  }

  test('every table and column comes back on a new device', () async {
    SharedPreferences.setMockInitialValues({});
    final old = open(), files = MemoryFileStore();
    await fill(old);
    final bytes = await FullBackup(old, files, prefs).export();
    final fresh = open();
    final service = FullBackup(fresh, MemoryFileStore(), prefs);
    final backup = service.open(bytes);
    expect(service.isCompatible(backup), isTrue);
    final preview = await service.preview(backup);
    for (final t in fresh.allTables) {
      expect(await fresh.select(t).get(), isEmpty, reason: 'only looked');
    }
    final done = await service.add(backup);
    expect(done.added, preview.added);
    for (final t in old.allTables) {
      final name = t.actualTableName;
      if (name == 'stored_files') continue;
      final before = await all(old, name), after = await all(fresh, name);
      expect(after, hasLength(2), reason: name);
      for (final (i, row) in before.indexed) {
        expect(after[i], name == 'servers'
            // The session is not in it, and everything is received anew.
            ? {...row, 'cursors_json': '{}', 'last_error': 'signedOut'}
            : row, reason: name);
      }
    }
    // Once more: nothing.
    expect((await service.add(backup)).total, 0);
  });

  test('what is on the device stays as it is', () async {
    SharedPreferences.setMockInitialValues({'read_pitch': 'bFlat'});
    final old = open();
    await fill(old);
    final backup = FullBackup(old, MemoryFileStore(), prefs);
    final bytes = await backup.export();

    final used = open();
    await fill(used, 'x');
    // One song is in both, changed here; one set has fewer songs by now.
    final songs = SongRepository(used), sets = SetlistRepository(used);
    await used.into(used.songs).insert(
        SongsCompanion.insert(id: 'songs-0', title: 'Hier geändert'));
    await used.into(used.setlists).insert(SetlistsCompanion.insert(
        id: 'setlists-0', workspaceId: 'local', name: 'Hier'));
    final before = {
      for (final t in used.allTables) t.actualTableName: await all(used, t.actualTableName),
    };
    final service = FullBackup(used, MemoryFileStore(), prefs);
    await service.add(service.open(bytes));
    for (final e in before.entries) {
      final after = await all(used, e.key);
      for (final row in e.value) {
        expect(after, contains(e.key == 'servers' ? anything : equals(row)), reason: e.key);
      }
    }
    expect((await songs.getSong('songs-0'))!.title, 'Hier geändert');
    expect(await sets.items('setlists-0'), isEmpty);
    expect((await songs.getSong('songs-1'))!.title, 'title 1 ä');
    expect((await prefs()).getString('read_pitch'), 'bFlat');
  });

  test('files: own ones and those a server never got, not those of a server',
      () async {
    SharedPreferences.setMockInitialValues({'song_view_1': 'x', 'ai_token': 'geheim'});
    final db = open(), files = MemoryFileStore();
    final songs = SongRepository(db, files: files);
    final id = await songs.createSong(title: 'Lied');
    await songs.addFile(id, kind: 'pdf', title: 'a.pdf', bytes: Uint8List.fromList([1, 2]));
    Future<void> of(String key, int revision) async {
      await files.write(key, Uint8List.fromList([9]));
      await db.into(db.songAttachments).insert(SongAttachmentsCompanion.insert(
          id: key, songId: id, kind: 'audio', serverId: const Value('z'),
          remoteId: Value(key), revision: Value(revision), fileKey: Value(key)));
    }
    await of('z/nur-hier.m4a', 0);
    await of('z/vom-server.pdf', 7);
    final bytes = await FullBackup(db, files, prefs).export();
    expect(latin1.decode(bytes), isNot(contains('geheim')));

    SharedPreferences.setMockInitialValues({});
    final fresh = open(), store = MemoryFileStore();
    final service = FullBackup(fresh, store, prefs);
    final backup = service.open(bytes);
    expect(backup.settings, {'song_view_1': 'x'});
    expect((await service.add(backup)).files, 2);
    expect(store.files.keys, containsAll(['z/nur-hier.m4a']));
    expect(store.files.keys, isNot(contains('z/vom-server.pdf')));
    expect((await prefs()).getString('song_view_1'), 'x');
  });

  test('the same server under another id: its rows join it', () async {
    SharedPreferences.setMockInitialValues({});
    Future<AppDatabase> device(String server, String song) async {
      final db = open();
      await db.into(db.servers).insert(ServersCompanion.insert(
          id: server, url: 'https://chor.example.org', name: 'Chor', addedAt: DateTime(2026)));
      await db.into(db.songs).insert(SongsCompanion.insert(
          id: song, title: song, serverId: Value(server), remoteId: const Value('r1')));
      return db;
    }
    final old = await device('alt', 'lokal-alt');
    await old.into(old.songVersions).insert(SongVersionsCompanion.insert(
        id: 'v', songId: 'lokal-alt', name: 'Meine'));
    await old.into(old.inkLayers).insert(InkLayersCompanion.insert(
        id: 'score/lokal-alt//P1', songId: 'lokal-alt', strokesJson: '[]', updatedAt: DateTime(2026)));
    final now = await device('neu', 'lokal-neu');
    final service = FullBackup(now, MemoryFileStore(), prefs);
    await service.add(service.open(await FullBackup(old, MemoryFileStore(), prefs).export()));
    expect(await now.select(now.servers).get(), hasLength(1));
    expect((await now.select(now.songs).get()).single.title, 'lokal-neu');
    expect((await now.select(now.songVersions).get()).single.songId, 'lokal-neu');
    expect((await now.select(now.inkLayers).get()).single.id, 'score/lokal-neu//P1');
  });

  test('backups of earlier versions are read, others are refused', () async {
    SharedPreferences.setMockInitialValues({});
    final db = open(), files = MemoryFileStore();
    final songs = SongRepository(db, files: files);
    final id = await songs.createSong(title: 'Alt');
    await songs.addFile(id, kind: 'pdf', title: 'a.pdf', bytes: Uint8List.fromList([5]));
    final json = await DatabaseBackup(db, files: files).exportToJson();
    final fresh = open(), store = MemoryFileStore();
    final service = FullBackup(fresh, store, prefs);
    await service.add(service.open(Uint8List.fromList(utf8.encode(json))));
    expect((await fresh.select(fresh.songs).get()).single.title, 'Alt');
    expect(store.files.values.single, [5]);
    for (final bad in ['{}', 'x', 'PK\x03\x04kaputt']) {
      expect(() => service.open(Uint8List.fromList(utf8.encode(bad))),
          throwsFormatException);
    }
    final newer = json.replaceFirst(
        '"schemaVersion": ${db.schemaVersion}', '"schemaVersion": 99');
    expect(service.isCompatible(service.open(Uint8List.fromList(utf8.encode(newer)))), isFalse);
  });

  test('replacing leaves only the backup', () async {
    SharedPreferences.setMockInitialValues({});
    final old = open();
    await fill(old);
    final bytes = await FullBackup(old, MemoryFileStore(), prefs).export();
    final used = open();
    await fill(used, 'x');
    final service = FullBackup(used, MemoryFileStore(), prefs);
    await service.replace(service.open(bytes));
    for (final t in used.allTables) {
      if (t.actualTableName == 'stored_files') continue;
      expect(await all(used, t.actualTableName), hasLength(2), reason: t.actualTableName);
    }
  });
}
