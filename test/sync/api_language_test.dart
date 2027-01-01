import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/intl.dart';
import 'package:songsetcentral/core/sync/pocketbase_api.dart';

// The server writes its mails in the language the app asks for.
void main() {
  for (final (locale, expected) in [
    ('de', 'de'),
    ('es', 'es'),
    ('fr_FR', 'fr'),
    ('it', 'it'),
  ]) {
    test('the app asks the server for $expected', () async {
      http.BaseRequest? seen;
      final api = PocketBaseApi(
        'https://example.org',
        appVersion: '1.2.3',
        client: MockClient((request) async {
          seen = request;
          return http.Response('', 204);
        }),
      );
      await Intl.withLocale(
        locale,
        () => api.requestPasswordReset('a@example.org'),
      );
      expect(seen!.headers['Accept-Language'], expected);
      expect(seen!.headers['X-SSC-Version'], '1.2.3');
    });
  }
}
