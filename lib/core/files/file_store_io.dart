import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'file_store.dart';

FileStore openFileStore(DatabaseGetter _) => DirectoryFileStore(() async {
      final base = await getApplicationDocumentsDirectory();
      return Directory(p.join(base.path, 'dateien'));
    });

/// Files in a directory of the app, one folder per space.
class DirectoryFileStore implements FileStore {
  DirectoryFileStore(this._root);

  final Future<Directory> Function() _root;

  Future<File> _file(String key) async {
    if (key.contains('..') || key.startsWith('/') || key.contains(r'\')) {
      throw ArgumentError.value(key, 'key');
    }
    return File(p.joinAll([(await _root()).path, ...key.split('/')]));
  }

  @override
  Future<void> write(String key, Uint8List bytes) async {
    final file = await _file(key);
    await file.parent.create(recursive: true);
    // Complete or not at all: a crash must not leave half a file.
    final part = File('${file.path}.teil');
    await part.writeAsBytes(bytes, flush: true);
    await part.rename(file.path);
  }

  @override
  Future<Uint8List?> read(String key) async {
    final file = await _file(key);
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<bool> exists(String key) async => (await _file(key)).exists();

  @override
  Future<void> delete(String key) async {
    final file = await _file(key);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<void> deleteSpace(String space) async {
    final dir = Directory(p.join((await _root()).path, space));
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  @override
  Future<List<String>> list(String space) async {
    final dir = Directory(p.join((await _root()).path, space));
    if (!await dir.exists()) return const [];
    return [
      await for (final e in dir.list())
        if (e is File && !e.path.endsWith('.teil'))
          '$space/${p.basename(e.path)}',
    ];
  }

  @override
  Future<int> size([String? space]) async {
    final root = await _root();
    final dir = space == null ? root : Directory(p.join(root.path, space));
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final e in dir.list(recursive: true)) {
      if (e is File) total += await e.length();
    }
    return total;
  }

  @override
  Future<String?> pathOf(String key) async {
    final file = await _file(key);
    return await file.exists() ? file.path : null;
  }

  @override
  Future<Uint8List?> readPath(String path) async {
    final file = File(path);
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<bool> pathExists(String path) => File(path).exists();
}
