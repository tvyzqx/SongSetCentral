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
import 'package:songsetcentral/features/legal/app_legal_card.dart';
import 'package:songsetcentral/features/legal/app_links.dart';
import 'package:songsetcentral/features/legal/legal_text.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

class _Api implements ServerApi {
  _Api(this.answer, [this.texts, this.calls = const []]);

  final ServerInfo? answer;
  final ServerLegal? texts;
  final List<String> calls;

  @override
  Future<ServerInfo> info() async =>
      answer ?? (throw const ServerException(SyncProblem.offline));

  @override
  Future<ServerLegal?> legal() async => texts;

  @override
  Future<ServerSession> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? invite,
  }) async {
    calls.add('signUp');
    // Enough for these tests: they end here.
    throw answer!.confirmsEmail
        ? const ServerException(SyncProblem.forbidden,
            status: 403, codes: {'email': 'email_not_verified'})
        : const ServerException(SyncProblem.offline);
  }

  @override
  void close() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ServerInfo _info({String? imprint, String? privacy, bool setup = false, bool open = false, bool confirms = false}) =>
    ServerInfo(
      inviteOnly: !open,
      minAppVersion: '0.0.0',
      needsSetup: setup,
      confirmsEmail: confirms,
      imprint: webLink(imprint),
      privacy: webLink(privacy),
    );

Widget _app(ServerInfo? answer, Widget child, {
        Locale locale = const Locale('de'),
        ServerLegal? texts,
        List<String>? calls,
      }) =>
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWith((ref) {
          final db = AppDatabase(NativeDatabase.memory());
          ref.onDispose(db.close);
          return db;
        }),
        apiFactoryProvider
            .overrideWithValue((url, [session]) async => _Api(answer, texts, calls ?? [])),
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

  const words = '# Regeln\nNur eigene Lieder.\n- keine Noten\n\n'
      'Fragen: chor@example.org';
  ServerLegal texts() => ServerLegal.fromJson(const {
        'terms': {
          'url': 'https://chor.example.org/legal/terms',
          'version': 'abc',
          'texts': {'de': words},
          'updated': '2026-12-31T10:00:00Z',
        },
        'imprint': {'url': 'https://example.org/i', 'version': 'x'},
        'privacy': 'kaputt',
      });

  test('the text of an operator, read like the server does', () {
    expect(legalLines(words), [
      (LegalLine.heading, 'Regeln'),
      (LegalLine.paragraph, 'Nur eigene Lieder.'),
      (LegalLine.entry, 'keine Noten'),
      (LegalLine.paragraph, 'Fragen: chor@example.org'),
    ]);
    expect([for (final d in texts().documents) d.kind],
        [LegalKind.imprint, LegalKind.terms]);
    // Another language is better than nothing.
    expect(texts()[LegalKind.terms]!.text('en'), words);
  });

  testWidgets('a new account needs the terms, shown as those of the operator',
      (tester) async {
    tester.view.physicalSize = const Size(500, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final calls = <String>[];
    await tester.pumpWidget(_app(_info(open: true), screen,
        texts: texts(), calls: calls));
    await tester.pumpAndSettle();
    // Who has an account is not asked here.
    expect(find.byType(CheckboxListTile), findsNothing);
    await tester.tap(find.text('Neu hier').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Konto anlegen'));
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    expect(find.textContaining('musst du den Nutzungsbedingungen'),
        findsOneWidget);
    await tester.tap(find.text('Lesen'));
    await tester.pumpAndSettle();
    expect(
        find.textContaining('chor.example.org. Sie stammen nicht vom Anbieter'),
        findsOneWidget);
    expect(find.text('Regeln'), findsOneWidget);
    expect(find.text('chor@example.org'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Konto anlegen'));
    await tester.pumpAndSettle();
    expect(calls, ['signUp']);
  });

  testWidgets('with a link in a mail the page behind it asks for the terms',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final calls = <String>[];
    await tester.pumpWidget(_app(_info(open: true, confirms: true), screen,
        texts: texts(), calls: calls));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Neu hier').hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(find.textContaining('eine E-Mail mit einem Link'), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextField, 'E-Mail'), 'neu@example.org');
    await tester.tap(find.widgetWithText(FilledButton, 'Konto anlegen'));
    await tester.pumpAndSettle();
    expect(calls, ['signUp']);
    // No error, but what to do; the next step is signing in.
    expect(find.text('Sieh in dein Postfach'), findsOneWidget);
    expect(find.textContaining('neu@example.org geschickt'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Anmelden'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsNothing);
  });

  testWidgets('without terms it says so', (tester) async {
    await tester.pumpWidget(_app(_info(), screen));
    await tester.pumpAndSettle();
    expect(find.text('Der Betreiber hat keine Nutzungsbedingungen angegeben.'),
        findsOneWidget);
  });

  testWidgets('the settings keep app and server apart', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        serverLegalProvider.overrideWith((ref) async => {
              'https://chor.example.org': texts(),
            }),
      ],
      child: _app(
          null,
          const Scaffold(
              body: SingleChildScrollView(
                  child: Column(
                      children: [AppLegalCard(), LegalLinksCard()])))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Datenschutz der App'), findsOneWidget);
    expect(find.text('Angaben des Betreibers'), findsOneWidget);
    expect(find.textContaining('nicht vom Anbieter der App'), findsOneWidget);
    // One of the app, one of the server.
    expect(find.text('Impressum'), findsNWidgets(2));
  });

  testWidgets('the pages of the app are fixed and follow its language',
      (tester) async {
    for (final (lang, want) in [
      ('de', 'https://t-velope.cc/de/songsetcentral/privacy/'),
      ('en', 'https://t-velope.cc/en/songsetcentral/privacy/'),
      ('fr', 'https://t-velope.cc/en/songsetcentral/privacy/'),
    ]) {
      late Uri got;
      await tester.pumpWidget(Localizations(
        key: ValueKey(lang),
        locale: Locale(lang),
        delegates: const [
          DefaultWidgetsLocalizations.delegate,
        ],
        child: Builder(builder: (context) {
          got = appPage(context, AppPage.privacy);
          return const SizedBox();
        }),
      ));
      await tester.pump();
      expect('$got', want);
    }
  });
}
