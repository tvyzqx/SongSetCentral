// The server says at once when something changes; the minute stays as a
// fallback. Against a real server, with the real controller.
import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/sync/pocketbase_api.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/sync/sync_engine.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';

import 'zentrale.dart';

/// Without the timers and triggers of the app; the live line is the real one.
class _Quiet extends SyncController {
  final log = <String>[];

  @override
  Map<String, SyncState> build() => const {};

  @override
  Future<SyncReport?> sync(String id) {
    log.add('full');
    return super.sync(id);
  }
}

void main() {
  if (skipReason case final reason?) {
    test('live', () {}, skip: reason);
    return;
  }

  late Zentrale z;
  setUp(() async => z = await Zentrale.start());
  tearDown(() => z.stop());

  _Quiet controller(Device d) {
    final c = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(d.db),
      fileStoreProvider.overrideWithValue(d.files),
      sessionStoreProvider.overrideWithValue(d.sessions),
      serverRepositoryProvider.overrideWithValue(d.repo),
      syncControllerProvider.overrideWith(_Quiet.new),
      apiFactoryProvider.overrideWithValue((url, [session]) async =>
          PocketBaseApi(url, appVersion: '1.0.0', session: session)),
    ]);
    addTearDown(() {
      (c.read(syncControllerProvider.notifier) as _Quiet)
          .didChangeAppLifecycleState(AppLifecycleState.paused);
      c.dispose();
    });
    return c.read(syncControllerProvider.notifier) as _Quiet;
  }

  Future<void> until(FutureOr<bool> Function() there, String what) async {
    for (var i = 0; i < 300; i++) {
      if (await there()) return;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    fail('not in time: $what');
  }

  Future<void> connected(_Quiet sync, String id) =>
      until(() => sync.settled(id), 'an open line');

  test('songs, versions and sets of others arrive without a full sync',
      () async {
    final v = await Verein.found(z);
    final song = await v.song('Lied');
    final (bert, id) = await v.join('Bert', groups: [v.a]);
    final sync = controller(bert);
    await sync.sync(id);
    await connected(sync, id);
    sync.log.clear();

    await v.song('Neu');
    await until(() async => (await bert.allSongs()).length == 2, 'new song');
    final group = await v.anna.group('A');
    await v.anna.songs
        .createVersion(songId: song, name: 'Tief', workspaceId: group.id);
    final set =
        await v.anna.sets.createSetlist(name: 'Konzert', workspaceId: group.id);
    await v.anna.sets.addSong(set, song);
    await v.anna.sync(v.annaId);
    await until(() async => (await bert.allVersions()).isNotEmpty, 'version');
    await until(() async {
      final sets = await bert.db.select(bert.db.setlists).get();
      if (sets.isEmpty) return false;
      final items = await SetlistRepository(bert.db).items(sets.single.id);
      return items.singleOrNull?.songId != null;
    }, 'set with its song');
    expect(sync.log, isEmpty);

    // Withdrawn: gone here too.
    await v.share(song, groups: ['B']);
    await until(
        () async =>
            (await bert.allSongs()).map((s) => s.title).join() == 'Neu',
        'withdrawn');
  });

  test('a change here and there at once is still a conflict to decide',
      () async {
    final v = await Verein.found(z);
    final song = await v.song('Lied');
    final (bert, id) =
        await v.join('Bert', groups: [v.a], orgRole: 'librarian');
    final sync = controller(bert);
    await sync.sync(id);
    await connected(sync, id);
    final his = (await bert.allSongs()).single.id;
    await bert.songs.updateSong(his, textPatch('von Bert'));
    await v.anna.songs.updateSong(song, textPatch('von Anna'));
    await v.anna.sync(v.annaId);
    await until(
        () async => (await bert.songs.getSong(his))!.conflictJson != null,
        'conflict');
    expect((await bert.songs.getSong(his))!.bodyChordPro, 'von Bert');
  });

  test('new groups and lost rights are seen at once, by a full sync',
      () async {
    final v = await Verein.found(z);
    await v.song('Nur B', groups: ['B']);
    await v.song('Nur A');
    final (bert, id) = await v.join('Bert', groups: [v.a]);
    final sync = controller(bert);
    await sync.sync(id);
    await connected(sync, id);
    sync.log.clear();
    await z.admin('POST', '/api/collections/memberships/records', {
      'user': bert.sessions.sessions[id]!.userId,
      'band': v.b,
      'role': 'member',
    });
    await until(() async => (await bert.allSongs()).length == 2, 'group B');
    expect(sync.log, contains('full'));
    // The songs come in the middle of a run; one asked for now would only
    // follow it.
    await connected(sync, id);
    await v.leave(bert, id, v.a);
    // Without the right to see it, the server may not say that it ended;
    // then the minute does.
    await sync.sync(id);
    await until(() async => (await bert.allSongs()).length == 1, 'only B left');
    expect((await bert.allSongs()).map((s) => s.title), ['Nur B']);
  });

  test("one's own changes ask for nothing", () async {
    final v = await Verein.found(z);
    final song = await v.song('Lied');
    final sync = controller(v.anna);
    await sync.sync(v.annaId);
    await connected(sync, v.annaId);
    await v.anna.songs.updateSong(song, textPatch('neu'));
    await sync.sync(v.annaId);
    final before =
        (await v.anna.repo.server(v.annaId))!.lastSyncAt!;
    final revision = (await v.anna.songs.getSong(song))!.revision;
    sync.log.clear();
    await Future<void>.delayed(const Duration(seconds: 3));
    expect(sync.log, isEmpty);
    expect((await v.anna.repo.server(v.annaId))!.lastSyncAt, before);
    expect(
        await SyncEngine.knows(v.anna.db, v.annaId, (
          collection: 'songs',
          id: song,
          revision: revision,
        )),
        isTrue);
    expect(
        await SyncEngine.knows(v.anna.db, v.annaId, (
          collection: 'songs',
          id: song,
          revision: revision + 1,
        )),
        isFalse);
  });

  test('a cut line is no error; the next sync catches up and listens again',
      () async {
    final v = await Verein.found(z);
    await v.song('Lied');
    final (bert, id) = await v.join('Bert', groups: [v.a]);
    final sync = controller(bert);
    await sync.sync(id);
    await connected(sync, id);
    await z.halt();
    await until(() => !sync.settled(id), 'the cut line');
    // Nothing is wrong until a sync says so.
    expect((await bert.repo.server(id))!.lastError, isNull);
    await sync.sync(id);
    expect((await bert.repo.server(id))!.lastError, 'offline');
    await z.resume();
    await v.song('Danach');
    // What the minute does.
    expect((await sync.sync(id))!.ok, isTrue);
    expect(await bert.allSongs(), hasLength(2));
    await connected(sync, id);
    await v.song('Live');
    await until(() async => (await bert.allSongs()).length == 3, 'live again');
  });

  test('what happens while the line is being opened is not missed',
      () async {
    final v = await Verein.found(z);
    final (bert, id) = await v.join('Bert', groups: [v.a]);
    final sync = controller(bert);
    // The line opens while Anna sends.
    final sent = v.song('Knapp');
    await sync.sync(id);
    await sent;
    await until(() async => (await bert.allSongs()).length == 1, 'the song');
  });

  test('in the background there is no line', () async {
    final v = await Verein.found(z);
    final (bert, id) = await v.join('Bert', groups: [v.a]);
    final sync = controller(bert);
    await sync.sync(id);
    await connected(sync, id);
    sync.didChangeAppLifecycleState(AppLifecycleState.paused);
    await v.song('Lied');
    await Future<void>.delayed(const Duration(seconds: 3));
    expect(await bert.allSongs(), isEmpty);
    sync.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await until(() async => (await bert.allSongs()).length == 1, 'resumed');
    await connected(sync, id);
  });

  test('a stranger and a guest hear nothing of the group', () async {
    final v = await Verein.found(z);
    final stranger = Device();
    final id = await stranger.signUp(z, 'Fremd');
    final guest = PocketBaseApi(z.url, appVersion: '1.0.0');
    final heard = <LiveChange>[];
    for (final api in [await stranger.api(id), guest]) {
      final feed = await api.live([...syncedContent, ...syncedStructure]);
      feed.changes.listen(heard.add);
      addTearDown(feed.close);
    }
    await v.song('Geheim', all: true);
    await Future<void>.delayed(const Duration(seconds: 1));
    expect(heard, isEmpty);
  });
}
