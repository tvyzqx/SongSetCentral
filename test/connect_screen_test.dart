// Connecting to a server: what goes wrong on the device must be visible.
import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/storage/secure_store.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_engine.dart' show SyncReport;
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/connect_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

const _session = ServerSession(
  token: 'geheim-token',
  userId: 'u1',
  name: 'Anna',
  email: 'anna@example.test',
);

class _Api implements ServerApi {
  _Api(this.calls);

  @override
  Future<ServerLegal?> legal() async => null;

  final List<String> calls;

  @override
  Future<ServerInfo> info() async {
    calls.add('info');
    return const ServerInfo(inviteOnly: true, minAppVersion: '0.0.0');
  }

  @override
  Future<InvitePreview> invitePreview(String token) async {
    calls.add('preview $token');
    return InvitePreview(
        organization: 'Verein $token',
        group: 'Chor',
        founds: false,
        valid: true,
        state: 'valid');
  }

  @override
  Future<ServerSession> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? invite,
  }) async {
    calls.add('signUp $invite');
    throw const ServerException(SyncProblem.forbidden,
        status: 403, codes: {'email': 'email_not_verified'});
  }

  @override
  Future<ServerSession> signIn(String email, String password) async {
    calls.add('signIn');
    return _session;
  }

  @override
  Future<void> redeemInvite(String token) async => calls.add('redeem $token');

  @override
  void close() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A key store that refuses the first [failures] writes.
class _Store implements SecureStore {
  _Store({this.failures = 0, this.keeps = true, this.answers = true});

  int failures;
  final bool keeps;
  final bool answers;
  final Map<String, String> values = {};
  int deletes = 0;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String? value) async {
    if (!answers) return Completer<void>().future;
    if (failures > 0) {
      failures--;
      throw PlatformException(
          code: 'Unexpected security result code',
          message: 'geheim-token',
          details: -25299);
    }
    if (value == null) {
      values.remove(key);
    } else if (keeps) {
      values[key] = value;
    }
  }

  @override
  Future<void> delete(String key) async {
    if (!answers) return Completer<void>().future;
    deletes++;
    values.remove(key);
  }
}

const _one = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _two = 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

String _link(String token) => Uri(
      path: '/collaborate/connect',
      queryParameters: {
        'link': 'songsetcentral://invite/$token?server=https%3A%2F%2Fa.example',
      },
    ).toString();

/// The database answers outside the test's own time.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late AppDatabase db;
  late List<String> calls;
  late GoRouter router;

  Future<void> open(WidgetTester tester, _Store store, String location) async {
    db = AppDatabase(NativeDatabase.memory());
    calls = [];
    router = GoRouter(initialLocation: location, routes: [
      GoRoute(
        path: '/collaborate',
        builder: (_, _) => const Scaffold(body: Text('Gruppen-Seite')),
        routes: [
          GoRoute(
            path: 'connect',
            builder: (_, s) => ConnectScreen(
              link: s.uri.queryParameters['link'],
              server: s.uri.queryParameters['server'],
            ),
          ),
        ],
      ),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        secureStoreProvider.overrideWithValue(store),
        syncControllerProvider.overrideWith(() => _Sync(calls)),
        apiFactoryProvider
            .overrideWithValue((url, [session]) async => _Api(calls)),
      ],
      child: MaterialApp.router(
        locale: const Locale('de'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    ));
    await _settle(tester);
  }

  Future<void> signIn(WidgetTester tester) async {
    if (find.text('Ich habe ein Konto').evaluate().isNotEmpty) {
      await tester.tap(find.text('Ich habe ein Konto'));
      await _settle(tester);
    }
    await tester.enterText(find.byType(TextField).at(0), 'anna@example.test');
    await tester.enterText(find.byType(TextField).at(1), 'passwort-123');
    final button = find.widgetWithText(FilledButton, 'Anmelden');
    await tester.ensureVisible(button);
    await tester.tap(button);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await db.close();
  }

  for (final location in [
    _link(_one),
    '/collaborate/connect?server=https%3A%2F%2Fa.example',
  ]) {
    final how = location.contains('invite') ? 'invitation' : 'address';

    testWidgets('$how: a sign-in that cannot be kept says so', (tester) async {
      await open(tester, _Store(failures: 99), location);
      await signIn(tester);
      await _settle(tester);
      expect(find.textContaining('konnte die Anmeldung nicht speichern'),
          findsOneWidget);
      expect(find.textContaining('-25299'), findsOneWidget);
      expect(find.textContaining('geheim'), findsNothing);
      expect(await db.select(db.servers).get(), isEmpty);
      // Trying again is possible.
      expect(
          tester
              .widget<FilledButton>(
                  find.widgetWithText(FilledButton, 'Anmelden'))
              .onPressed,
          isNotNull);
      await close(tester);
    });

    testWidgets('$how: an entry in the way is replaced', (tester) async {
      final store = _Store(failures: 1);
      await open(tester, store, location);
      await signIn(tester);
      await _settle(tester);
      expect(find.text('Gruppen-Seite'), findsOneWidget);
      expect(store.deletes, 1);
      expect(store.values, hasLength(1));
      expect(calls.last, 'sync');
      await close(tester);
    });
  }

  testWidgets('a store that forgets, and one that never answers',
      (tester) async {
    await open(tester, _Store(keeps: false), _link(_one));
    await signIn(tester);
    await _settle(tester);
    expect(find.textContaining('lost'), findsOneWidget);
    await close(tester);

    await open(tester, _Store(answers: false), _link(_one));
    await signIn(tester);
    await tester.pump(const Duration(seconds: 11));
    await tester.pump(const Duration(seconds: 11));
    await _settle(tester);
    expect(find.textContaining('timeout'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a second invitation while the page is open', (tester) async {
    await open(tester, _Store(), _link(_one));
    router.go(_link(_two));
    await _settle(tester);
    expect(find.textContaining('Verein $_two'), findsOneWidget);
    await signIn(tester);
    await _settle(tester);
    expect(calls, contains('redeem $_two'));
    expect(calls, isNot(contains('redeem $_one')));
    await close(tester);
  });

  testWidgets('after the link in the mail one joins with the same invitation',
      (tester) async {
    await open(tester, _Store(), _link(_one));
    final fields = find.byType(TextField);
    for (final (i, text) in [
      'Anna', 'Test', 'anna@example.test', 'passwort-123', //
    ].indexed) {
      await tester.enterText(fields.at(i), text);
    }
    final create = find.widgetWithText(FilledButton, 'Konto anlegen');
    await tester.ensureVisible(create);
    await tester.pump();
    await tester.tap(create);
    await _settle(tester);
    expect(find.text('Sieh in dein Postfach'), findsOneWidget);
    expect(calls, contains('signUp $_one'));
    expect(calls, isNot(contains('signIn')));
    // Address and password are still there.
    final signIn = find.widgetWithText(FilledButton, 'Anmelden');
    await tester.ensureVisible(signIn);
    await tester.pump();
    await tester.tap(signIn);
    await _settle(tester);
    expect(calls, containsAllInOrder(['signIn', 'redeem $_one']));
    expect(find.text('Gruppen-Seite'), findsOneWidget);
    await close(tester);
  });

  test('the platforms leave invitation links to app_links', () {
    expect(
        File('ios/Runner/Info.plist').readAsStringSync(),
        matches(RegExp(
            r'<key>FlutterDeepLinkingEnabled</key>\s*<false/>')));
    expect(
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
        matches(RegExp(
            r'"flutter_deeplinking_enabled"\s*android:value="false"')));
  });
}

class _Sync extends SyncController {
  _Sync(this.calls);

  final List<String> calls;

  @override
  Map<String, SyncState> build() => {};

  @override
  Future<SyncReport?> sync(String id) async {
    calls.add('sync');
    return null;
  }
}
