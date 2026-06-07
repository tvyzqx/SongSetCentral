/// Pure helpers for batch ("bundle") prefetch of attachments for offline use
/// (Phase 8) — caching every remote file of a setlist/event in one go. Free of
/// Flutter/drift deps; the actual download IO lives in the cache service.
library;

import 'package:songsetcentral/core/cache/attachment_cache.dart';

/// Of [items], the ones worth downloading for offline use: a cacheable remote
/// URL that isn't already cached. Input order is preserved.
List<A> prefetchTargets<A>({
  required List<A> items,
  required String? Function(A item) remoteUrl,
  required bool Function(A item) isCached,
}) =>
    [
      for (final a in items)
        if (!isCached(a) && isCacheableUrl(remoteUrl(a) ?? '')) a,
    ];

/// Outcome of a bundle prefetch run.
class BundlePrefetchResult {
  const BundlePrefetchResult({
    required this.requested,
    required this.succeeded,
    required this.failed,
  });

  /// How many files were attempted (cacheable + not already cached).
  final int requested;

  /// How many downloaded successfully.
  final int succeeded;

  /// How many failed (network/IO).
  final int failed;

  /// Nothing needed downloading.
  bool get isEmpty => requested == 0;

  bool get allSucceeded => requested > 0 && failed == 0;
}
