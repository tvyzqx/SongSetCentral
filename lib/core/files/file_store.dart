import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/db/app_database.dart';

import 'file_store_io.dart' if (dart.library.js_interop) 'file_store_web.dart'
    as platform;

/// The app's own files (scores, PDFs, images, audio) under short keys
/// `<space>/<name>`. Every server has its own space, so removing a server
/// removes its files ([deleteSpace]) and nothing else.
///
/// Keys instead of paths: the app's folder moves with every update on iOS, and
/// browsers have none at all.
abstract class FileStore {
  /// Files that belong to no server.
  static const localSpace = 'local';

  /// A new key in [space] that keeps the extension of [fileName].
  static String newKey(String space, String fileName) =>
      '$space/${newId()}${_extension(fileName)}';

  Future<void> write(String key, Uint8List bytes);
  Future<Uint8List?> read(String key);
  Future<bool> exists(String key);
  Future<void> delete(String key);
  Future<void> deleteSpace(String space);

  /// Keys of all files in [space].
  Future<List<String>> list(String space);

  /// Bytes used by [space], or by everything.
  Future<int> size([String? space]);

  /// A path other libraries can open, or null in the browser.
  Future<String?> pathOf(String key);

  /// A file outside the store by its absolute path (attachments from before
  /// the store); null when it is gone, and always in the browser.
  Future<Uint8List?> readPath(String path);
  Future<bool> pathExists(String path);

  static String _extension(String name) {
    final m = RegExp(r'\.([A-Za-z0-9]{1,8})$').firstMatch(name);
    return m == null ? '' : '.${m.group(1)!.toLowerCase()}';
  }
}

/// Hex SHA-256, to check files after a download.
String sha256Hex(List<int> bytes) => sha256.convert(bytes).toString();

/// Files in the memory of the process (tests).
class MemoryFileStore implements FileStore {
  final Map<String, Uint8List> files = {};

  @override
  Future<void> write(String key, Uint8List bytes) async =>
      files[key] = Uint8List.fromList(bytes);
  @override
  Future<Uint8List?> read(String key) async => files[key];
  @override
  Future<bool> exists(String key) async => files.containsKey(key);
  @override
  Future<void> delete(String key) async => files.remove(key);
  @override
  Future<void> deleteSpace(String space) async =>
      files.removeWhere((k, _) => k.startsWith('$space/'));
  @override
  Future<List<String>> list(String space) async =>
      [for (final k in files.keys) if (k.startsWith('$space/')) k];
  @override
  Future<int> size([String? space]) async => files.entries
      .where((e) => space == null || e.key.startsWith('$space/'))
      .fold<int>(0, (n, e) => n + e.value.length);
  @override
  Future<String?> pathOf(String key) async => null;
  @override
  Future<Uint8List?> readPath(String path) async => null;
  @override
  Future<bool> pathExists(String path) async => false;
}

final fileStoreProvider = Provider<FileStore>(
  (ref) => platform.openFileStore(() => ref.read(appDatabaseProvider)),
);

/// Signature shared by the platform files.
typedef DatabaseGetter = AppDatabase Function();
