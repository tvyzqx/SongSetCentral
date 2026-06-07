import 'package:flutter_test/flutter_test.dart';

import 'package:songsetcentral/core/cache/attachment_cache.dart';

void main() {
  group('attachmentCacheState', () {
    test('picked local file with no remote', () {
      expect(
        attachmentCacheState(localPath: '/a/b.mp3', localExists: true),
        AttachmentCacheState.localFile,
      );
    });

    test('remote with an existing local copy is cached', () {
      expect(
        attachmentCacheState(
            localPath: '/a/b.mp3',
            remoteUrl: 'https://x/b.mp3',
            localExists: true),
        AttachmentCacheState.cached,
      );
    });

    test('remote with a missing local copy is downloadable again', () {
      expect(
        attachmentCacheState(
            localPath: '/a/b.mp3',
            remoteUrl: 'https://x/b.mp3',
            localExists: false),
        AttachmentCacheState.downloadable,
      );
    });

    test('remote-only is downloadable', () {
      expect(
        attachmentCacheState(remoteUrl: 'https://x/b.mp3', localExists: false),
        AttachmentCacheState.downloadable,
      );
    });

    test('nothing usable is unavailable', () {
      expect(
        attachmentCacheState(localPath: '   ', localExists: false),
        AttachmentCacheState.unavailable,
      );
      expect(
        attachmentCacheState(localExists: false),
        AttachmentCacheState.unavailable,
      );
    });
  });

  group('isCacheableUrl', () {
    test('accepts http/https', () {
      expect(isCacheableUrl('http://x/a.pdf'), isTrue);
      expect(isCacheableUrl('https://x/a.pdf'), isTrue);
    });
    test('rejects other schemes / garbage', () {
      expect(isCacheableUrl('ftp://x/a'), isFalse);
      expect(isCacheableUrl('mailto:a@b.c'), isFalse);
      expect(isCacheableUrl('not a url'), isFalse);
    });
  });

  group('cacheFileName', () {
    test('keeps the URL extension', () {
      expect(cacheFileName('abc', 'https://x/song.mp3'), 'abc.mp3');
    });
    test('sanitizes the id', () {
      expect(cacheFileName('a/b c', 'https://x/f.PDF'), 'a_b_c.pdf');
    });
    test('drops query strings and bad extensions', () {
      expect(cacheFileName('id', 'https://x/f.mp3?token=1'), 'id.mp3');
      expect(cacheFileName('id', 'https://x/noext'), 'id');
      expect(cacheFileName('id', 'https://x/f.verylongext'), 'id');
    });
  });

  group('formatCacheSize', () {
    test('bytes', () => expect(formatCacheSize(0), '0 B'));
    test('kilobytes', () => expect(formatCacheSize(1536), '1.5 KB'));
    test('megabytes', () => expect(formatCacheSize(5 * 1024 * 1024), '5.0 MB'));
    test('gigabytes', () =>
        expect(formatCacheSize(3 * 1024 * 1024 * 1024), '3.0 GB'));
  });
}
