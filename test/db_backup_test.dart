import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/backup/db_backup_codec.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/db/db_backup.dart';

void main() {
  late AppDatabase db;
  late DatabaseBackup backup;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    backup = DatabaseBackup(db);
  });

  tearDown(() => db.close());

  test('export → wipe → restore round-trips real rows across tables', () async {
    await db.into(db.songs).insert(SongsCompanion.insert(
          id: 's1',
          title: 'Wonderwall',
          artist: const Value('Oasis'),
          bpm: const Value(87),
          isFavorite: const Value(true),
        ));
    await db.into(db.tags).insert(TagsCompanion.insert(id: 't1', label: 'rock'));

    final json = await backup.exportToJson();

    // Simulate a fresh install.
    await db.delete(db.songs).go();
    await db.delete(db.tags).go();
    expect(await db.select(db.songs).get(), isEmpty);

    final restored = await backup.restore(decodeDbBackup(json));
    expect(restored, 2);

    final songs = await db.select(db.songs).get();
    expect(songs, hasLength(1));
    expect(songs.single.title, 'Wonderwall');
    expect(songs.single.artist, 'Oasis');
    expect(songs.single.bpm, 87);
    expect(songs.single.isFavorite, isTrue);
    expect((await db.select(db.tags).get()).single.label, 'rock');
  });

  test('restore replaces existing data rather than merging', () async {
    await db.into(db.songs).insert(
        SongsCompanion.insert(id: 'old', title: 'Old song'));
    final json = await backup.exportToJson(); // contains "old"

    // Different state, then restore the earlier snapshot.
    await db.delete(db.songs).go();
    await db.into(db.songs).insert(
        SongsCompanion.insert(id: 'new', title: 'New song'));

    await backup.restore(decodeDbBackup(json));

    final ids = (await db.select(db.songs).get()).map((s) => s.id).toList();
    expect(ids, ['old']); // "new" was cleared
  });

  test('isCompatible matches the live schema version', () async {
    final json = await backup.exportToJson();
    expect(backup.isCompatible(decodeDbBackup(json)), isTrue);
  });
}
