/// Pure helpers for offline attachment caching (Phase 8). Dependency-free so the
/// state machine, cache filenames and size formatting are unit-testable; the IO
/// (download, disk, DB) lives in `features/songs/data/attachment_cache_service.dart`.
library;

/// How an attachment is available offline.
enum AttachmentCacheState {
  /// A user-picked local file (no remote source) — always offline.
  localFile,

  /// A remote attachment whose bytes are cached on disk — offline-ready.
  cached,

  /// A remote attachment not yet cached (or whose cached file vanished).
  downloadable,

  /// Neither a usable local file nor a remote URL — nothing to show.
  unavailable,
}

/// Classifies an attachment from the three facts a widget can cheaply gather:
/// its stored [localPath]/[remoteUrl] and whether the local file actually
/// exists on disk ([localExists], an IO check the caller performs).
AttachmentCacheState attachmentCacheState({
  String? localPath,
  String? remoteUrl,
  required bool localExists,
}) {
  final hasLocal = localPath != null && localPath.trim().isNotEmpty && localExists;
  final hasRemote = remoteUrl != null && remoteUrl.trim().isNotEmpty;
  if (hasLocal && hasRemote) return AttachmentCacheState.cached;
  if (hasLocal) return AttachmentCacheState.localFile;
  if (hasRemote) return AttachmentCacheState.downloadable;
  return AttachmentCacheState.unavailable;
}

/// Whether a URL can be downloaded for offline use (http/https only).
bool isCacheableUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
}

/// A safe, collision-free cache filename for an attachment: its id (sanitized)
/// plus the URL's file extension when recognisable.
String cacheFileName(String attachmentId, String url) {
  final safeId = attachmentId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
  final ext = _extensionFromUrl(url);
  return ext.isEmpty ? safeId : '$safeId.$ext';
}

/// Extracts a short (≤5 char), alphanumeric file extension from a URL's path,
/// ignoring query strings. Returns '' when there is none.
String _extensionFromUrl(String url) {
  final path = Uri.tryParse(url.trim())?.path ?? '';
  final dot = path.lastIndexOf('.');
  if (dot < 0 || dot == path.length - 1) return '';
  final ext = path.substring(dot + 1);
  if (ext.length > 5 || !RegExp(r'^[A-Za-z0-9]+$').hasMatch(ext)) return '';
  return ext.toLowerCase();
}

/// Human-readable byte size, e.g. 0 → "0 B", 1536 → "1.5 KB", 5 MiB → "5.0 MB".
String formatCacheSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var value = bytes / 1024;
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return '${value.toStringAsFixed(1)} ${units[unit]}';
}
