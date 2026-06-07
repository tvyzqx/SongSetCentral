import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:webdav_client/webdav_client.dart' as webdav;

import 'package:songsetcentral/core/backup/db_backup_codec.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/sync/webdav_config.dart';
import 'package:songsetcentral/db/db_backup.dart';

const _kUrl = 'webdav_url';
const _kUser = 'webdav_user';
const _kDir = 'webdav_dir';
const _kPasswordKey = 'webdav_password';

/// Outcome of pulling the remote backup.
enum WebDavPullResult { restored, incompatible, notFound, failed }

/// Persisted WebDAV connection config (URL/user/dir in prefs; the password is
/// kept in secure storage, see [webDavPasswordProvider]).
class WebDavConfigNotifier extends AsyncNotifier<WebDavConfig> {
  @override
  Future<WebDavConfig> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    return WebDavConfig(
      url: prefs.getString(_kUrl) ?? '',
      username: prefs.getString(_kUser) ?? '',
      remoteDir: prefs.getString(_kDir) ?? '',
    );
  }

  /// Stores a normalized config (URL and dir are cleaned up here).
  Future<void> save({
    required String url,
    required String username,
    required String remoteDir,
  }) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    final next = WebDavConfig(
      url: normalizeWebDavUrl(url),
      username: username.trim(),
      remoteDir: normalizeRemoteDir(remoteDir),
    );
    await prefs.setString(_kUrl, next.url);
    await prefs.setString(_kUser, next.username);
    await prefs.setString(_kDir, next.remoteDir);
    state = AsyncData(next);
  }

  Future<void> clear() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.remove(_kUrl);
    await prefs.remove(_kUser);
    await prefs.remove(_kDir);
    state = const AsyncData(WebDavConfig());
  }
}

final webDavConfigProvider =
    AsyncNotifierProvider<WebDavConfigNotifier, WebDavConfig>(
  WebDavConfigNotifier.new,
);

final _secureStorageProvider = Provider<FlutterSecureStorage>(
  (ref) => const FlutterSecureStorage(),
);

/// Secure-storage access to the WebDAV password.
class WebDavPassword {
  WebDavPassword(this._storage);
  final FlutterSecureStorage _storage;

  Future<String?> read() => _storage.read(key: _kPasswordKey);
  Future<void> write(String value) =>
      _storage.write(key: _kPasswordKey, value: value);
  Future<void> clear() => _storage.delete(key: _kPasswordKey);
}

final webDavPasswordProvider = Provider<WebDavPassword>(
  (ref) => WebDavPassword(ref.watch(_secureStorageProvider)),
);

/// Single-user sync over WebDAV: pushes/pulls the whole-database backup JSON to
/// a user-provided endpoint. All network calls are wrapped so failures surface
/// as a boolean / [WebDavPullResult] for the UI.
class WebDavSyncService {
  WebDavSyncService(this._backup);

  final DatabaseBackup _backup;

  webdav.Client _client(WebDavConfig cfg, String password) =>
      webdav.newClient(cfg.url, user: cfg.username, password: password);

  Future<bool> testConnection(WebDavConfig cfg, String password) async {
    if (!cfg.isConfigured) return false;
    try {
      await _client(cfg, password).ping();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Exports the database and uploads it to the remote backup path.
  Future<bool> push(WebDavConfig cfg, String password) async {
    if (!cfg.isConfigured) return false;
    try {
      final client = _client(cfg, password);
      final dirPath = webDavRemoteDirPath(cfg.remoteDir);
      if (dirPath != null) {
        try {
          await client.mkdirAll(dirPath);
        } catch (_) {
          // Directory may already exist; ignore and let the write surface real
          // failures.
        }
      }
      final json = await _backup.exportToJson();
      await client.write(
        webDavBackupPath(cfg.remoteDir),
        Uint8List.fromList(utf8.encode(json)),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Downloads the remote backup and restores it (destructive — replaces local
  /// data). Refuses a schema-version mismatch.
  Future<WebDavPullResult> pull(WebDavConfig cfg, String password) async {
    if (!cfg.isConfigured) return WebDavPullResult.failed;
    final List<int> bytes;
    try {
      bytes = await _client(cfg, password).read(webDavBackupPath(cfg.remoteDir));
    } catch (_) {
      return WebDavPullResult.notFound;
    }
    try {
      final backup = decodeDbBackup(utf8.decode(bytes));
      if (!_backup.isCompatible(backup)) return WebDavPullResult.incompatible;
      await _backup.restore(backup);
      return WebDavPullResult.restored;
    } catch (_) {
      return WebDavPullResult.failed;
    }
  }
}

final webDavSyncServiceProvider = Provider<WebDavSyncService>(
  (ref) => WebDavSyncService(ref.watch(databaseBackupProvider)),
);
