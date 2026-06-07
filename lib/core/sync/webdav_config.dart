/// Pure helpers + value type for WebDAV single-user sync (Phase 8). The user
/// supplies their own Nextcloud/ownCloud/Synology/NAS endpoint, so this is
/// infra-free. Free of Flutter/network deps for unit-testing; the client IO
/// lives in `webdav_sync_provider.dart`.
library;

/// Connection details for a personal WebDAV endpoint. The password is *not*
/// stored here — it lives in secure storage and is passed to the service
/// separately.
class WebDavConfig {
  const WebDavConfig({this.url = '', this.username = '', this.remoteDir = ''});

  /// Base URL of the WebDAV root (already normalized), e.g.
  /// `https://cloud.example.com/remote.php/dav/files/me`.
  final String url;
  final String username;

  /// Folder under the WebDAV root to keep the backup in (normalized, no slashes).
  final String remoteDir;

  bool get isConfigured => url.isNotEmpty && username.isNotEmpty;

  WebDavConfig copyWith({String? url, String? username, String? remoteDir}) =>
      WebDavConfig(
        url: url ?? this.url,
        username: username ?? this.username,
        remoteDir: remoteDir ?? this.remoteDir,
      );

  @override
  bool operator ==(Object other) =>
      other is WebDavConfig &&
      other.url == url &&
      other.username == username &&
      other.remoteDir == remoteDir;

  @override
  int get hashCode => Object.hash(url, username, remoteDir);
}

/// Normalizes a user-entered WebDAV base URL: trims, assumes `https://` when no
/// scheme is given, and drops any trailing slashes. Returns `''` when blank.
String normalizeWebDavUrl(String raw) {
  var v = raw.trim();
  if (v.isEmpty) return '';
  if (!v.contains('://')) v = 'https://$v';
  while (v.endsWith('/')) {
    v = v.substring(0, v.length - 1);
  }
  return v;
}

/// Normalizes the remote directory: trims and strips leading/trailing slashes.
/// `''` means the WebDAV root.
String normalizeRemoteDir(String raw) {
  var v = raw.trim();
  while (v.startsWith('/')) {
    v = v.substring(1);
  }
  while (v.endsWith('/')) {
    v = v.substring(0, v.length - 1);
  }
  return v;
}

/// File name used for the synced whole-database backup.
const webDavBackupFile = 'songsetcentral-sync.json';

/// Remote path of the backup file (relative to the WebDAV root), inside
/// [remoteDir]. Always starts with `/`.
String webDavBackupPath(String remoteDir, {String filename = webDavBackupFile}) {
  final dir = normalizeRemoteDir(remoteDir);
  return dir.isEmpty ? '/$filename' : '/$dir/$filename';
}

/// Remote directory path (relative to the WebDAV root) to create before a push,
/// or null when the backup lives at the root.
String? webDavRemoteDirPath(String remoteDir) {
  final dir = normalizeRemoteDir(remoteDir);
  return dir.isEmpty ? null : '/$dir';
}
