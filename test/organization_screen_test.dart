// The page of an organization for its admins (organization_screen.dart), with
// a server that only notes what is asked of it.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/organization_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

class _Api extends Fake implements ServerApi {
  final List<(String, String, Object?)> asked = [];
  Map<String, Object?> config = {
    'copies': 'organizations',
    'privateLibraries': 'on',
    'guestSets': 'off',
  };
  Record org = {'id': 'ro', 'name': 'Musikschule', 'copies': ''};

  /// An older server: no log, no storage.
  bool old = false;

  static const _later = '2099-01-01 00:00:00.000Z';

  @override
  Future<List<Record>> list(String collection,
      {String? filter,
      Map<String, Object?> params = const {},
      String sort = 'revision',
      int perPage = 200,
      int page = 1}) async {
    if (old && collection == 'audit_log') {
      throw const ServerException(SyncProblem.notFound, status: 404);
    }
    return switch (collection) {
      'org_memberships' => [
          {'id': 'm1', 'user': 'u1', 'role': 'admin'},
          {'id': 'm2', 'user': 'u2', 'role': 'member'},
        ],
      'users' => [
          {'id': 'u1', 'name': 'Anna Test'},
          {'id': 'u2', 'name': 'Bert Test'},
        ],
      'bands' => [
          {'id': 'rg', 'name': 'Bläser', 'kind': 'orchestra'},
          {'id': 'rh', 'name': 'Chor', 'kind': 'choir'},
          {'id': 'rx', 'name': 'Alte Gruppe', 'kind': 'band', 'deleted': true},
          {
            'id': 'ry', 'name': '', 'deleted': true, 'purged': true, //
          },
        ],
      'memberships' => [
          {'id': 'b1', 'user': 'u2', 'band': 'rg', 'role': 'planner'},
          {
            'id': 'b2', 'user': 'u2', 'band': 'rh', 'role': 'member', //
            'deleted': true,
          },
        ],
      'invites' => [
          {'id': 'i1', 'band': 'rg', 'expires': _later, 'uses': 2, 'max_uses': 5},
          {'id': 'i2', 'band': '', 'expires': '2001-01-01 00:00:00.000Z'},
          {'id': 'i3', 'band': '', 'expires': _later, 'uses': 1, 'max_uses': 1},
        ],
      'audit_log' => [
          {
            'action': 'role_changed', 'person_name': 'Bert Test', //
            'details': {
              'scope': 'group', 'from': 'member', 'to': 'planner', //
              'operator': true,
            },
            'created': '2026-12-29 10:00:00.000Z',
          },
          {
            'action': 'something_new', 'actor_name': '', //
            'created': '2026-12-29 09:00:00.000Z',
          },
        ],
      _ => throw StateError(collection),
    };
  }

  @override
  Future<Record> view(String collection, String id) async => org;

  @override
  Future<Record> call(String method, String path, [Record? body]) async {
    if (path.endsWith('/config')) return config;
    if (path.endsWith('/storage/groups')) {
      if (old) throw const ServerException(SyncProblem.notFound, status: 404);
      return {
        'used_bytes': 3 << 20, 'limit_bytes': 10 << 20, 'trash_bytes': 0, //
        'groups': [
          {'id': 'rg', 'songs': 7},
        ],
      };
    }
    asked.add((method, path, body));
    return {'url': 'https://example.test/invite/abc'};
  }

  @override
  Future<Record> update(String collection, String id, Record body) async {
    asked.add(('update', '$collection/$id', body));
    if (collection == 'organizations') org = {...org, ...body};
    return {};
  }

  @override
  Future<Record> create(String collection, Record body,
      {UploadFile? file, void Function(double part)? onProgress}) async {
    asked.add(('create', collection, body));
    return {};
  }

  @override
  Future<void> delete(String collection, String id) async =>
      asked.add(('delete', '$collection/$id', null));
}

class _Sync extends SyncController {
  _Sync(this.api);

  final _Api api;

  @override
  Map<String, SyncState> build() => const {};

  @override
  Future<T> online<T>(String id, Future<T> Function(ServerApi api) action,
          {bool thenSync = true}) =>
      action(api);
}

void main() {
  late AppDatabase db;
  late _Api api;

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> open(WidgetTester t,
      {String role = 'admin', Size size = const Size(390, 800), double text = 1}) async {
    t.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await db.into(db.servers).insert(ServersCompanion.insert(
        id: 's', url: 'https://example.test', name: 'Zentrale', addedAt: DateTime(2026)));
    await db.into(db.organizations).insert(OrganizationsCompanion.insert(
        id: 'o', name: 'Musikschule', myRole: Value(role),
        copies: const Value('groups'),
        privateLibraries: const Value(false),
        serverId: const Value('s'), remoteId: const Value('ro')));
    for (final (id, name) in [('rg', 'Bläser'), ('rh', 'Chor')]) {
      await db.into(db.workspaces).insert(WorkspacesCompanion.insert(
          id: id, name: name, organizationId: const Value('o'),
          serverId: const Value('s'), remoteId: Value(id)));
    }
    final router = GoRouter(initialLocation: '/collaborate/organization', routes: [
      GoRoute(
        path: '/collaborate',
        builder: (_, _) => const Scaffold(body: Text('Overview')),
        routes: [
          GoRoute(
              path: 'organization',
              builder: (_, _) => const OrganizationScreen(organizationId: 'o')),
          GoRoute(
              path: 'group/:id',
              builder: (_, s) => Scaffold(body: Text('Group ${s.pathParameters['id']}'))),
        ],
      ),
    ]);
    addTearDown(router.dispose);
    await t.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesInstanceProvider.overrideWithValue(prefs),
        syncControllerProvider.overrideWith(() => _Sync(api)),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ));
    await settle(t);
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  }

  Future<void> tab(WidgetTester t, String name) async {
    await t.ensureVisible(find.textContaining(name).first);
    await t.tap(find.textContaining(name).first);
    await settle(t);
  }

  setUp(() => api = _Api());

  testWidgets('groups: space, numbers, deleting and restoring', (t) async {
    await open(t);
    expect(find.text('Musikschule'), findsOneWidget);
    expect(find.textContaining('3.0 MB'), findsOneWidget);
    expect(find.textContaining('7 songs'), findsOneWidget);
    expect(find.text('Alte Gruppe'), findsOneWidget);
    await t.tap(find.text('Restore'));
    await settle(t);
    expect(api.asked.last.$2, 'bands/rx');
    expect(api.asked.last.$3, {'deleted': false});
    await t.tap(find.byTooltip('Chor: More actions'));
    await settle(t);
    await t.tap(find.text('Delete group'));
    await settle(t);
    await t.tap(find.widgetWithText(FilledButton, 'Delete group'));
    await settle(t);
    expect((api.asked.last.$1, api.asked.last.$2), ('delete', 'bands/rh'));
    await t.tap(find.text('Bläser'));
    await settle(t);
    expect(find.text('Group rg'), findsOneWidget);
    await close(t);
  });

  testWidgets('people: roles, groups, and the last admin stays', (t) async {
    await open(t);
    await tab(t, 'People');
    expect(find.textContaining('Bläser (Set planner)').evaluate().length +
        find.textContaining('Bläser (').evaluate().length, greaterThan(0));
    await t.tap(find.byTooltip('Anna Test: Change role'));
    await settle(t);
    expect(find.text('Remove from the organization'), findsNothing);
    await t.tap(find.text('Member').last);
    await settle(t);
    expect(api.asked, isEmpty, reason: 'the last admin');
    await t.tapAt(const Offset(5, 5));
    await settle(t);
    await t.tap(find.byTooltip('Bert Test: Change role'));
    await settle(t);
    await t.tap(find.textContaining('Librarian').last);
    await settle(t);
    expect(api.asked.last, isA<(String, String, Object?)>());
    expect(api.asked.last.$2, 'org_memberships/m2');
    expect(api.asked.last.$3, {'role': 'librarian'});

    // Into a group he was in before: the record is woken up, not made twice.
    await t.tap(find.byTooltip('Bert Test: Change role'));
    await settle(t);
    await t.tap(find.text('Groups and roles …'));
    await settle(t);
    await t.tap(find.text('Not in it'));
    await settle(t);
    await t.tap(find.text('Member').last);
    await settle(t);
    await t.tap(find.text('Save'));
    await settle(t);
    expect(api.asked.last.$2, 'memberships/b2');
    expect(api.asked.last.$3, {'role': 'member', 'deleted': false});
    await close(t);
  });

  testWidgets('invitations that still work, and taking one back', (t) async {
    await open(t);
    await tab(t, 'Invitations');
    expect(find.textContaining('2 of 5 used'), findsOneWidget);
    expect(find.byTooltip('Bläser: Take back invitation'), findsOneWidget);
    expect(find.byTooltip('Musikschule: Take back invitation'), findsNothing,
        reason: 'one is over, the other used up');
    await t.tap(find.byTooltip('Bläser: Take back invitation'));
    await settle(t);
    await t.tap(find.widgetWithText(FilledButton, 'Take back invitation'));
    await settle(t);
    expect(api.asked.last.$2, 'invites/i1');
    expect(api.asked.last.$3, {'revoked': true});
    await close(t);
  });

  testWidgets('rules: only what the server leaves to the organization',
      (t) async {
    await open(t);
    await tab(t, 'Rules');
    final switches = t.widgetList<SwitchListTile>(find.byType(SwitchListTile));
    expect([for (final s in switches) (s.value, s.onChanged == null)],
        [(true, true), (false, true)]);
    await t.tap(find.text('Each group decides'));
    await settle(t);
    await t.tap(find.textContaining('Allowed nowhere').last);
    await settle(t);
    expect(api.asked.last.$3, {'copies': 'no'});
    expect(find.textContaining('Allowed nowhere'), findsOneWidget);
    await close(t);
  });

  testWidgets('closing needs the name', (t) async {
    await open(t);
    await tab(t, 'Rules');
    await t.scrollUntilVisible(find.text('Close organization'), 200,
        scrollable: find.byType(Scrollable).last);
    await t.tap(find.text('Close organization'));
    await settle(t);
    final button = find.widgetWithText(FilledButton, 'Close organization');
    expect(t.widget<FilledButton>(button).onPressed, isNull);
    await t.enterText(find.byType(TextField), 'Musikschule');
    await settle(t);
    await t.tap(button);
    await settle(t);
    expect((api.asked.last.$1, api.asked.last.$2), ('delete', 'organizations/ro'));
    expect(find.text('Overview'), findsOneWidget);
    await close(t);
  });

  testWidgets('the log in words, also what this app does not know', (t) async {
    await open(t);
    await tab(t, 'Log');
    expect(find.textContaining('Role of Bert Test'), findsOneWidget);
    expect(find.textContaining('Operator of the server'), findsOneWidget);
    expect(find.text('something_new'), findsOneWidget);
    await close(t);
  });

  testWidgets('an older server, a narrow screen and large letters', (t) async {
    api
      ..old = true
      ..config = {};
    await open(t, size: const Size(320, 640), text: 2);
    for (final name in ['People', 'Invitations', 'Rules', 'Log']) {
      await tab(t, name);
      expect(t.takeException(), isNull, reason: name);
    }
    expect(find.byType(SwitchListTile), findsNothing);
    await close(t);
  });

  testWidgets('not for members', (t) async {
    await open(t, role: 'member');
    expect(find.textContaining('for admins'), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
    await close(t);
  });
}
