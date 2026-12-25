import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'package:songsetcentral/core/cache/attachment_cache.dart';
import 'package:songsetcentral/core/cache/bundle_prefetch.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

/// The files behind attachments: reads them wherever they are, and downloads
/// linked files so they are usable offline. The pure decisions (state, names,
/// sizes) live in `core/cache/attachment_cache.dart`.
class AttachmentCacheService {
  AttachmentCacheService(this._repo, this._files, {http.Client? client})
      : _client = client ?? http.Client();

  final SongRepository _repo;
  final FileStore _files;
  final http.Client _client;

  /// Space of downloaded links; everything in it can be downloaded again.
  static const space = 'cache';

  /// The content of [a], or null when it is not on this device.
  Future<Uint8List?> bytesOf(SongAttachment a) async {
    if (a.fileKey case final key?) {
      final bytes = await _files.read(key);
      if (bytes != null) return bytes;
    }
    final path = a.localPath?.trim() ?? '';
    return path.isEmpty ? null : _files.readPath(path);
  }

  /// A path to [a] for players that need one; null in the browser or when the
  /// file is not on this device.
  Future<String?> pathOf(SongAttachment a) async {
    if (a.fileKey case final key?) {
      final path = await _files.pathOf(key);
      if (path != null) return path;
    }
    final path = a.localPath?.trim() ?? '';
    return path.isNotEmpty && await _files.pathExists(path) ? path : null;
  }

  Future<bool> isLocal(SongAttachment a) async {
    if (a.fileKey case final key?) {
      if (await _files.exists(key)) return true;
    }
    final path = a.localPath?.trim() ?? '';
    return path.isNotEmpty && await _files.pathExists(path);
  }

  /// Downloads [a]'s remote URL and records it. Returns true on success, false
  /// for a non-cacheable URL or any IO/network failure (callers surface a
  /// snackbar).
  Future<bool> cache(SongAttachment a) async {
    final url = a.remoteUrl;
    if (url == null || !isCacheableUrl(url)) return false;
    try {
      final res = await _client.get(Uri.parse(url.trim()));
      if (res.statusCode != 200 || res.bodyBytes.isEmpty) return false;
      final key = '$space/${cacheFileName(a.id, url)}';
      await _files.write(key, res.bodyBytes);
      await _repo.setAttachmentCache(
        a.id,
        fileKey: key,
        sizeBytes: res.bodyBytes.length,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Caches every remote, not-yet-cached attachment in [attachments] (a setlist
  /// or event "bundle") for offline use, reporting `(done, total)` after each.
  Future<BundlePrefetchResult> prefetch(
    List<SongAttachment> attachments, {
    void Function(int done, int total)? onProgress,
  }) async {
    final targets = <SongAttachment>[];
    for (final a in attachments) {
      final url = a.remoteUrl;
      if (url == null || !isCacheableUrl(url)) continue;
      if (!await isLocal(a)) targets.add(a);
    }
    var done = 0;
    var ok = 0;
    onProgress?.call(0, targets.length);
    for (final a in targets) {
      if (await cache(a)) ok++;
      done++;
      onProgress?.call(done, targets.length);
    }
    return BundlePrefetchResult(
      requested: targets.length,
      succeeded: ok,
      failed: done - ok,
    );
  }

  /// Deletes the downloaded file and clears the pointer, keeping the remote URL
  /// so the attachment can be downloaded again.
  Future<void> evict(SongAttachment a) async {
    final key = a.fileKey;
    if (key != null && key.startsWith('$space/')) await _files.delete(key);
    await _repo.setAttachmentCache(a.id, fileKey: null);
  }

  /// Bytes of all downloaded links.
  Future<int> totalSize() => _files.size(space);

  /// Removes all downloaded links from the device.
  Future<void> clearAll() async {
    for (final a in await _repo.cachedAttachmentsIn(space)) {
      await _repo.setAttachmentCache(a.id, fileKey: null);
    }
    await _files.deleteSpace(space);
  }
}

final attachmentCacheServiceProvider = Provider<AttachmentCacheService>(
  (ref) => AttachmentCacheService(
    ref.watch(songRepositoryProvider),
    ref.watch(fileStoreProvider),
  ),
);
