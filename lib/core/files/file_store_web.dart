import 'package:drift/drift.dart';

import 'package:songsetcentral/db/app_database.dart';

import 'file_store.dart';

FileStore openFileStore(DatabaseGetter database) =>
    DatabaseFileStore(database);

/// Files in the app's database (browser).
class DatabaseFileStore implements FileStore {
  DatabaseFileStore(this._get);

  final DatabaseGetter _get;
  AppDatabase get _db => _get();

  @override
  Future<void> write(String key, Uint8List bytes) =>
      _db.into(_db.storedFiles).insertOnConflictUpdate(
            StoredFilesCompanion.insert(key: key, bytes: bytes),
          );

  @override
  Future<Uint8List?> read(String key) async =>
      (await (_db.select(_db.storedFiles)..where((t) => t.key.equals(key)))
              .getSingleOrNull())
          ?.bytes;

  @override
  Future<bool> exists(String key) async =>
      (await list(key.split('/').first)).contains(key);

  @override
  Future<void> delete(String key) =>
      (_db.delete(_db.storedFiles)..where((t) => t.key.equals(key))).go();

  @override
  Future<void> deleteSpace(String space) =>
      (_db.delete(_db.storedFiles)..where((t) => t.key.like('$space/%'))).go();

  @override
  Future<List<String>> list(String space) async {
    final q = _db.selectOnly(_db.storedFiles)
      ..addColumns([_db.storedFiles.key])
      ..where(_db.storedFiles.key.like('$space/%'));
    return [for (final r in await q.get()) r.read(_db.storedFiles.key)!];
  }

  @override
  Future<int> size([String? space]) async {
    final length = _db.storedFiles.bytes.length.sum();
    final q = _db.selectOnly(_db.storedFiles)..addColumns([length]);
    if (space != null) q.where(_db.storedFiles.key.like('$space/%'));
    return (await q.getSingle()).read(length) ?? 0;
  }

  @override
  Future<String?> pathOf(String key) async => null;

  @override
  Future<Uint8List?> readPath(String path) async => null;

  @override
  Future<bool> pathExists(String path) async => false;
}
