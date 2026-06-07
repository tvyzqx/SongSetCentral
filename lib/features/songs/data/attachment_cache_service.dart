import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:songsetcentral/core/cache/attachment_cache.dart';
import 'package:songsetcentral/core/cache/bundle_prefetch.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

/// Downloads remote attachments to a local cache directory so they are usable
/// offline (Phase 8). The pure decisions (state, filenames, sizes) live in
/// `core/cache/attachment_cache.dart`; this handles the disk + network + DB IO.
class AttachmentCacheService {
  AttachmentCacheService(this._repo, {http.Client? client})
      : _client = client ?? http.Client();

  final SongRepository _repo;
  final http.Client _client;

  static const _dirName = 'attachment_cache';

  Future<Directory> cacheDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, _dirName));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Downloads [a]'s remote URL into the cache and records its local path.
  /// Returns true on success, false for a non-cacheable URL or any IO/network
  /// failure (callers surface a snackbar).
  Future<bool> cache(SongAttachment a) async {
    final url = a.remoteUrl;
    if (url == null || !isCacheableUrl(url)) return false;
    try {
      final res = await _client.get(Uri.parse(url.trim()));
      if (res.statusCode != 200 || res.bodyBytes.isEmpty) return false;
      final dir = await cacheDir();
      final file = File(p.join(dir.path, cacheFileName(a.id, url)));
      await file.writeAsBytes(res.bodyBytes);
      await _repo.setAttachmentCache(
        a.id,
        localPath: file.path,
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
      final path = a.localPath;
      final exists = path != null &&
          path.trim().isNotEmpty &&
          await File(path).exists();
      if (!exists) targets.add(a);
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

  /// Deletes the cached file and clears the DB pointer, keeping the remote URL
  /// so the attachment can be re-downloaded later.
  Future<void> evict(SongAttachment a) async {
    final path = a.localPath;
    if (path != null && path.trim().isNotEmpty) {
      try {
        final f = File(path);
        if (await f.exists()) await f.delete();
      } catch (_) {
        // Best-effort: still clear the pointer below.
      }
    }
    await _repo.setAttachmentCache(a.id, localPath: null);
  }

  /// Total bytes currently held in the cache directory.
  Future<int> totalSize() async {
    final dir = await cacheDir();
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final entity in dir.list()) {
      if (entity is File) {
        try {
          total += await entity.length();
        } catch (_) {
          // Skip unreadable entries.
        }
      }
    }
    return total;
  }

  /// Evicts the entire cache: clears the DB pointers of attachments cached under
  /// the cache dir, then removes the directory.
  Future<void> clearAll() async {
    final dir = await cacheDir();
    final cached = await _repo.cachedAttachmentsUnder(dir.path);
    for (final a in cached) {
      await _repo.setAttachmentCache(a.id, localPath: null);
    }
    if (await dir.exists()) {
      try {
        await dir.delete(recursive: true);
      } catch (_) {
        // Best-effort.
      }
    }
  }
}

final attachmentCacheServiceProvider = Provider<AttachmentCacheService>(
  (ref) => AttachmentCacheService(ref.watch(songRepositoryProvider)),
);
