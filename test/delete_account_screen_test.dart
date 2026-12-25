// The page for deleting an account: warning, password, only admin.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/server_repository.dart';
import 'package:songsetcentral/core/sync/session_store.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/delete_account_screen.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

class _Manual extends SyncController {
  @override
  Map<String, SyncState> build() => const {};
}

class _Api implements ServerApi {
  final log = <String>[];
  bool onlyAdmin = false;

  @override
  ServerSession get session => const ServerSession(
      token: 't', userId: 'ich', name: 'Anna', email: 'a@example.test');

  @override
  Future<void> deleteAccount(String password) async {
    log.add('delete $password');
    if (password != 'richtig') {
      throw const ServerException(SyncProblem.invalid,
          codes: {'password': 'invalid_password'});
    }
    if (onlyAdmin && !log.contains('close o')) {
      throw const ServerException(SyncProblem.invalid,
          codes: {'organizations': 'last_admin'});
    }
  }

  @override
  Future<void> delete(String collection, String id) async => log.add('close $id');

  @override
  Future<List<Record>> list(String collection,
          {String? filter,
          Map<String, Object?> params = const {},
          String sort = 'revision',
          int perPage = 200,
          int page = 1}) async =>
      [
        {'user': 'ich', 'organization': 'o', 'role': 'admin'},
        {'user': 'du', 'organization': 'o', 'role': 'member'},
      ];

  @override
  void close() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late AppDatabase db;
  late _Api api;
  late MemorySessionStore sessions;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    api = _Api();
    sessions = MemorySessionStore()..sessions['z'] = api.session;
    await db.into(db.servers).insert(ServersCompanion.insert(
          id: 'z',
          url: 'https://chor.example.org',
          name: 'Chor',
          userId: const Value('ich'),
          addedAt: DateTime(2026),
        ));
    await db.into(db.organizations).insert(OrganizationsCompanion.insert(
          id: 'org',
          name: 'Kirchenchor',
          serverId: const Value('z'),
          remoteId: const Value('o'),
        ));
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final files = MemoryFileStore();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sessionStoreProvider.overrideWithValue(sessions),
        serverRepositoryProvider.overrideWithValue(ServerRepository(
            db, files, sessions, SongRepository(db, files: files))),
        syncControllerProvider.overrideWith(_Manual.new),
        apiFactoryProvider.overrideWithValue((url, [session]) async => api),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        locale: const Locale('de'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: GoRouter(initialLocation: '/konto', routes: [
          GoRoute(
              path: '/konto',
              builder: (_, _) => const DeleteAccountScreen(serverId: 'z')),
          GoRoute(
              path: '/collaborate',
              builder: (_, _) => const Scaffold(body: Text('Gruppen'))),
        ]),
      ),
    ));
    await settle(tester);
  }

  Future<void> delete(WidgetTester tester, String button) async {
    await tester.tap(find.widgetWithText(FilledButton, button));
    await settle(tester);
    // The question once more.
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, button)));
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  testWidgets('asks for the password and explains a wrong one',
      (tester) async {
    await start(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Konto löschen'));
    await settle(tester);
    expect(find.text('Bitte gib dein Passwort ein.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'falsch');
    await delete(tester, 'Konto löschen');
    expect(find.text('Das Passwort stimmt nicht. Es wurde nichts gelöscht.'),
        findsOneWidget);
    expect(api.log, ['delete falsch']);
    expect(sessions.sessions, isNotEmpty);
    await close(tester);
  });

  testWidgets('cancelling the question sends nothing', (tester) async {
    await start(tester);
    await tester.enterText(find.byType(TextField), 'richtig');
    await tester.tap(find.widgetWithText(FilledButton, 'Konto löschen'));
    await settle(tester);
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('Abbrechen')));
    await settle(tester);
    expect(api.log, isEmpty);
    await close(tester);
  });

  testWidgets('keeps the data unless switched off', (tester) async {
    await start(tester);
    await tester.enterText(find.byType(TextField), 'richtig');
    await delete(tester, 'Konto löschen');
    expect(find.text('Gruppen'), findsOneWidget);
    expect((await db.select(db.servers).getSingle()).lastError,
        accountDeletedError);
    await close(tester);
  });

  testWidgets('the only admin gets the choice', (tester) async {
    api.onlyAdmin = true;
    await start(tester);
    await tester.tap(find.byType(Switch));
    await tester.enterText(find.byType(TextField), 'richtig');
    await delete(tester, 'Konto löschen');
    expect(find.text('Kirchenchor'), findsOneWidget);
    expect(find.text('Jemand anderen zum Admin machen'), findsOneWidget);
    // Another password: the choice has to be offered anew.
    await tester.enterText(find.byType(TextField), 'richtig!');
    await settle(tester);
    expect(find.text('Kirchenchor'), findsNothing);
    await tester.enterText(find.byType(TextField), 'richtig');
    await delete(tester, 'Konto löschen');
    await delete(tester, 'Schließen und Konto löschen');
    expect(api.log.skip(2), ['close o', 'delete richtig']);
    expect(await db.select(db.servers).get(), isEmpty);
    await close(tester);
  });
}
