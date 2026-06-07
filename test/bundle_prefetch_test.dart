import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/cache/bundle_prefetch.dart';

class _Item {
  const _Item(this.url, this.cached);
  final String? url;
  final bool cached;
}

void main() {
  group('prefetchTargets', () {
    List<_Item> targets(List<_Item> items) => prefetchTargets<_Item>(
          items: items,
          remoteUrl: (i) => i.url,
          isCached: (i) => i.cached,
        );

    test('keeps cacheable, not-yet-cached remote files', () {
      final t = targets([
        const _Item('https://x/a.pdf', false),
        const _Item('http://x/b.pdf', false),
      ]);
      expect(t.length, 2);
    });

    test('skips already-cached files', () {
      final t = targets([const _Item('https://x/a.pdf', true)]);
      expect(t, isEmpty);
    });

    test('skips non-http URLs and nulls', () {
      final t = targets([
        const _Item(null, false),
        const _Item('', false),
        const _Item('file:///local/a.pdf', false),
      ]);
      expect(t, isEmpty);
    });

    test('preserves input order', () {
      final items = [
        const _Item('https://x/1.pdf', false),
        const _Item('https://x/2.pdf', true),
        const _Item('https://x/3.pdf', false),
      ];
      final t = targets(items);
      expect(t.map((i) => i.url), ['https://x/1.pdf', 'https://x/3.pdf']);
    });
  });

  group('BundlePrefetchResult', () {
    test('isEmpty when nothing requested', () {
      const r = BundlePrefetchResult(requested: 0, succeeded: 0, failed: 0);
      expect(r.isEmpty, isTrue);
      expect(r.allSucceeded, isFalse);
    });

    test('allSucceeded only when all of a non-empty batch worked', () {
      expect(
        const BundlePrefetchResult(requested: 3, succeeded: 3, failed: 0)
            .allSucceeded,
        isTrue,
      );
      expect(
        const BundlePrefetchResult(requested: 3, succeeded: 2, failed: 1)
            .allSucceeded,
        isFalse,
      );
    });
  });
}
