// Legal notice and privacy policy of the server's operator.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/connect_screen.dart';
import 'package:songsetcentral/features/groups/legal_links.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

class _Api implements ServerApi {
  _Api(this.answer);

  final ServerInfo? answer;

  @override
  Future<ServerInfo> info() async =>
      answer ?? (throw const ServerException(SyncProblem.offline));

  @override
  void close() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ServerInfo _info({String? imprint, String? privacy, bool setup = false}) =>
    ServerInfo(
      inviteOnly: true,
      minAppVersion: '0.0.0',
      needsSetup: setup,
      imprint: webLink(imprint),
      privacy: webLink(privacy),
    );

Widget _app(ServerInfo? answer, Widget child, {Locale locale = const Locale('de')}) =>
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWith((ref) {
          final db = AppDatabase(NativeDatabase.memory());
          ref.onDispose(db.close);
          return db;
        }),
        apiFactoryProvider
            .overrideWithValue((url, [session]) async => _Api(answer)),
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: child,
      ),
    );

void main() {
  test('only complete web addresses become links', () {
    expect(webLink('https://example.org/impressum')?.host, 'example.org');
    for (final bad in [
      null,
      1,
      '',
      'example.org',
      'javascript:alert(1)',
      'file:///etc/passwd',
      'https://',
      'https://anna:geheim@example.org',
    ]) {
      expect(webLink(bad), isNull, reason: '$bad');
    }
  });

  const screen = ConnectScreen(server: 'https://chor.example.org');

  testWidgets('sign-in shows the links the server names', (tester) async {
    await tester.pumpWidget(_app(
        _info(
            imprint: 'https://example.org/i', privacy: 'https://example.org/p'),
        screen));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextButton, 'Impressum'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Datenschutz'), findsOneWidget);
  });

  testWidgets('also before the server is set up', (tester) async {
    await tester.pumpWidget(_app(
        _info(privacy: 'https://example.org/p', setup: true), screen,
        locale: const Locale('en')));
    await tester.pumpAndSettle();
    expect(find.text('Privacy policy'), findsOneWidget);
    expect(find.text('Legal notice'), findsNothing);
  });

  testWidgets('nothing without links', (tester) async {
    await tester.pumpWidget(_app(_info(), screen));
    await tester.pumpAndSettle();
    expect(find.text('Impressum'), findsNothing);
    expect(find.text('Datenschutz'), findsNothing);
  });

  testWidgets('the settings show them per server', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        legalInfoProvider.overrideWith((ref) async => {
              'https://chor.example.org':
                  _info(imprint: 'https://example.org/i'),
            }),
      ],
      child: _app(null, const Scaffold(body: LegalLinksCard())),
    ));
    await tester.pumpAndSettle();
    expect(find.text('chor.example.org'), findsOneWidget);
    expect(find.text('Impressum'), findsOneWidget);
  });
}
