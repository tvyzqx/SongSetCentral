// Data of version 1.0.0 with schema 4 (servers 0.1.0 to 0.1.2) in this app.
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/sync/sync_engine.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/practice/data/practice_list.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  late AppDatabase db;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('ssc_v4');
    db = AppDatabase(NativeDatabase(File('test/data/bestand_v4.sqlite')
        .copySync('${dir.path}/db.sqlite')));
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  test('everything is still there, and nothing counts as changed', () async {
    final repo = SetlistRepository(db);
    final sets = await repo.watchSetlists().first;
    expect([for (final s in sets) s.name], ['Probe', 'Sommerkonzert']);
    expect(sets.every((s) => !s.archived && !s.pinned), isTrue);
    final items = await repo.watchItems(sets.last.id).first;
    expect([for (final i in items) isSetlistBreak(i)], [false, false, true]);
    expect((items.last.label, items.last.durationSeconds), ('Pause', 900));
    expect(await PracticeListRepository(db).watchSongIds().first,
        [items[1].songId, items[0].songId]);
    // The set of the server has no `archived` in what was received last.
    expect(await pendingChanges(db, 'z'), 0);
  });

  test('the new fields can be used', () async {
    final repo = SetlistRepository(db);
    final id = (await repo.watchSetlists().first).first.id;
    await repo.setPinned(id, true);
    expect(await pendingChanges(db, 'z'), 0);
    await repo.setArchived(id, true);
    expect(await pendingChanges(db, 'z'), 1);
  });
}
