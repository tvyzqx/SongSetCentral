// The app of server 0.1.3 had database version 6, that of 0.1.4 version 7, those
// of 0.1.5 and 0.1.6 version 8, those of 0.1.7 to 0.1.9 version 9, those of 0.1.10 to 0.1.14
// version 10, those of 0.1.15 to 0.1.17 version 11. What
// people have in there must be the same after the update, in every table and
// column.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/db/app_database.dart';

typedef Row = Map<String, Object?>;

void main() {
  Future<List<Row>> all(AppDatabase db, String sql) async =>
      [for (final r in await db.customSelect(sql).get()) r.data];
  const tables = "SELECT name FROM sqlite_master WHERE type = 'table' "
      "AND name NOT LIKE 'sqlite_%' ORDER BY name";

  for (final version in [6, 7, 8, 9, 10, 11]) {
  test('version $version with something in every table', () async {
    final before = <String, List<Row>>{};
    final db = AppDatabase(NativeDatabase.memory(setup: (raw) {
      raw.execute(File('test/support/schema_v$version.sql').readAsStringSync());
      for (final t in raw.select(tables)) {
        final name = t['name'] as String;
        final columns = raw.select('PRAGMA table_info("$name")');
        for (var i = 0; i < 2; i++) {
          raw.execute(
            'INSERT INTO "$name" (${columns.map((c) => '"${c['name']}"').join(', ')}) '
            'VALUES (${columns.map((_) => '?').join(', ')})',
            [
              for (final c in columns)
                switch (c['type'] as String) {
                  'INTEGER' => c['pk'] == 1 ? i + 1 : i,
                  'REAL' => i + 0.5,
                  'BLOB' => [i, 2, 3],
                  _ => '${c['name']} $i ä',
                },
            ],
          );
        }
        before[name] = [
          for (final r in raw.select('SELECT * FROM "$name" ORDER BY rowid'))
            {...r},
        ];
      }
    }));
    addTearDown(db.close);
    expect((await all(db, 'PRAGMA user_version')).single['user_version'],
        db.schemaVersion);
    expect(before, hasLength(greaterThan(25)));
    for (final e in before.entries) {
      final after = await all(db, 'SELECT * FROM "${e.key}" ORDER BY rowid');
      expect(after, hasLength(2), reason: e.key);
      for (final (i, row) in after.indexed) {
        expect({for (final c in e.value[i].keys) c: row[c]}, e.value[i],
            reason: e.key);
      }
    }

    // The same database as one made new.
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    Future<Map<String, Object?>> shape(AppDatabase d) async => {
          for (final t in await all(d, tables))
            '${t['name']}': {
              for (final c in await all(d, 'PRAGMA table_info("${t['name']}")'))
                '${c['name']}': (c['type'], c['notnull'], c['dflt_value'], c['pk']),
            },
          'indexes': {
            for (final i in await all(d,
                "SELECT name FROM sqlite_master WHERE type = 'index' AND sql IS NOT NULL"))
              i['name'],
          },
        };
    expect(await shape(db), await shape(fresh));

    // And it can be used: every table can be read by the app.
    for (final t in db.allTables) {
      await db.select(t).get();
    }
  });
  }
}
