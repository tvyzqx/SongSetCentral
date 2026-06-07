import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/sync/webdav_config.dart';

void main() {
  group('normalizeWebDavUrl', () {
    test('adds https:// when no scheme is given', () {
      expect(normalizeWebDavUrl('cloud.example.com/dav'),
          'https://cloud.example.com/dav');
    });

    test('keeps an explicit scheme', () {
      expect(normalizeWebDavUrl('http://nas.local/dav'), 'http://nas.local/dav');
    });

    test('strips trailing slashes and trims', () {
      expect(normalizeWebDavUrl('  https://x.com/dav//  '), 'https://x.com/dav');
    });

    test('blank stays blank', () {
      expect(normalizeWebDavUrl('   '), '');
    });
  });

  group('normalizeRemoteDir', () {
    test('strips leading and trailing slashes', () {
      expect(normalizeRemoteDir('/Music/SSC/'), 'Music/SSC');
    });

    test('root stays empty', () {
      expect(normalizeRemoteDir('  /  '), '');
    });
  });

  group('webDavBackupPath', () {
    test('lives at the root when no dir', () {
      expect(webDavBackupPath(''), '/songsetcentral-sync.json');
    });

    test('nests under the normalized dir', () {
      expect(webDavBackupPath('/Backups/SSC/'),
          '/Backups/SSC/songsetcentral-sync.json');
    });
  });

  group('webDavRemoteDirPath', () {
    test('null at root, else a leading-slash path', () {
      expect(webDavRemoteDirPath(''), isNull);
      expect(webDavRemoteDirPath('SSC'), '/SSC');
    });
  });

  group('WebDavConfig', () {
    test('isConfigured needs url and username', () {
      expect(const WebDavConfig().isConfigured, isFalse);
      expect(const WebDavConfig(url: 'https://x').isConfigured, isFalse);
      expect(
        const WebDavConfig(url: 'https://x', username: 'me').isConfigured,
        isTrue,
      );
    });

    test('copyWith + equality', () {
      const a = WebDavConfig(url: 'https://x', username: 'me');
      expect(a.copyWith(remoteDir: 'SSC'),
          const WebDavConfig(url: 'https://x', username: 'me', remoteDir: 'SSC'));
      expect(a, const WebDavConfig(url: 'https://x', username: 'me'));
    });
  });
}
