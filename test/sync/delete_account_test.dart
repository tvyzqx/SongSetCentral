// Deleting the own account from the app: password, the only admin, and what
// happens to the data on the device.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/sync/pocketbase_api.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/server_repository.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/files/file_store.dart';

import 'zentrale.dart';

/// No timers; syncs only when asked.
class _Manual extends SyncController {
  @override
  Map<String, SyncState> build() => const {};
}

void main() {
  if (skipReason case final reason?) {
    test('delete account', () {}, skip: reason);
    return;
  }

  late Zentrale z;
  setUpAll(() async => z = await Zentrale.start());
  tearDownAll(() => z.stop());

  SyncController controller(Device d) {
    final c = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(d.db),
      fileStoreProvider.overrideWithValue(d.files),
      sessionStoreProvider.overrideWithValue(d.sessions),
      serverRepositoryProvider.overrideWithValue(d.repo),
      syncControllerProvider.overrideWith(_Manual.new),
      apiFactoryProvider.overrideWithValue((url, [session]) async =>
          PocketBaseApi(url, appVersion: '1.0.0', session: session)),
    ]);
    addTearDown(c.dispose);
    return c.read(syncControllerProvider.notifier);
  }

  Matcher refused(String code) =>
      throwsA(isA<ServerException>().having((e) => e.has(code), code, isTrue));

  test('a wrong password deletes nothing', () async {
    final v = await Verein.found(z);
    await v.song('Lied');
    final (bert, id) = await v.join('Bert', groups: [v.a]);
    final sync = controller(bert);
    await expectLater(sync.deleteAccount(id, 'falsch', keepData: false),
        refused('invalid_password'));
    expect((await bert.repo.server(id))!.lastError, isNull);
    expect((await bert.allSongs()).map((s) => s.title), ['Lied']);
    expect((await sync.sync(id))!.ok, isTrue);
  });

  test('the data stays, also after the next sync', () async {
    final v = await Verein.found(z);
    await v.song('Lied');
    final (bert, id) = await v.join('Bert', groups: [v.a]);
    final sync = controller(bert);
    await sync.deleteAccount(id, 'passwort-123', keepData: true);
    expect((await bert.repo.server(id))!.lastError, accountDeletedError);
    expect(await sync.sync(id), isNull);
    expect((await bert.repo.server(id))!.lastError, accountDeletedError);
    expect((await bert.allSongs()).map((s) => s.title), ['Lied']);
    expect(await bert.sessions.read(id), isNull);
    // The account is gone for the others too.
    await v.anna.sync(v.annaId);
    final members = await v.anna.db.select(v.anna.db.workspaceMembers).get();
    expect(members.where((m) => m.displayName?.startsWith('Bert') ?? false),
        isEmpty);
  });

  test('the data goes when the person wants that; own songs stay', () async {
    final v = await Verein.found(z);
    await v.song('Lied');
    final (bert, id) = await v.join('Bert', groups: [v.a]);
    await bert.songs.createSong(title: 'Privat');
    await controller(bert).deleteAccount(id, 'passwort-123', keepData: false);
    expect(await bert.repo.server(id), isNull);
    expect((await bert.allSongs()).map((s) => s.title), ['Privat']);
  });

  test('the only admin hands over or closes the organization', () async {
    final v = await Verein.found(z);
    await v.song('Annas Lied');
    await v.join('Bert', groups: [v.a]);
    final sync = controller(v.anna);
    await expectLater(
        sync.deleteAccount(v.annaId, 'passwort-123', keepData: true),
        refused('last_admin'));
    final only = await sync.onlyAdminOf(v.annaId);
    expect(only, [(id: v.orgId, others: 1)]);
    await sync.deleteAccount(v.annaId, 'passwort-123',
        keepData: true, closeOrganizations: [v.orgId]);
    expect((await v.anna.allSongs()).map((s) => s.title), ['Annas Lied']);
    final org = await z.admin(
        'GET', '/api/collections/organizations/records/${v.orgId}');
    expect(org['deleted'], isTrue);
  });

  test('with a second admin nothing has to be closed', () async {
    final v = await Verein.found(z);
    await v.join('Bert', orgRole: 'admin');
    final sync = controller(v.anna);
    expect(await sync.onlyAdminOf(v.annaId), isEmpty);
    await sync.deleteAccount(v.annaId, 'passwort-123', keepData: true);
    final org = await z.admin(
        'GET', '/api/collections/organizations/records/${v.orgId}');
    expect(org['deleted'], isFalse);
  });
}
