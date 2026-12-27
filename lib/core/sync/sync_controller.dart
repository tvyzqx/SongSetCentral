import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/storage/secure_store.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

import 'live_line.dart';
import 'pocketbase_api.dart';
import 'server_api.dart';
import 'server_repository.dart';
import 'private_library.dart';
import 'session_store.dart';
import 'stage_session.dart';
import 'sync_engine.dart';

final sessionStoreProvider = Provider<SessionStore>(
  (ref) => SecureSessionStore(ref.watch(secureStoreProvider)),
);

final serverRepositoryProvider = Provider<ServerRepository>(
  (ref) => ServerRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(fileStoreProvider),
    ref.watch(sessionStoreProvider),
    ref.watch(songRepositoryProvider),
  ),
);

/// All servers on this device, in the person's order.
final serversProvider = StreamProvider<List<Server>>(
  (ref) => ref.watch(serverRepositoryProvider).watchServers(),
);

final syncNoticesProvider = StreamProvider<List<AppNotification>>(
  (ref) => ref.watch(serverRepositoryProvider).watchNotices(),
);

final appVersionProvider = FutureProvider<String>(
  (ref) async => (await PackageInfo.fromPlatform()).version,
);

/// Opens the interface to a server address, without or with a session.
typedef ApiFactory = Future<ServerApi> Function(String url,
    [ServerSession? session]);

final apiFactoryProvider = Provider<ApiFactory>((ref) {
  return (url, [session]) async => PocketBaseApi(
        url,
        appVersion: await ref.read(appVersionProvider.future),
        session: session,
      );
});

/// What is going on with one server.
class SyncState {
  const SyncState({this.running = false, this.waiting = 0});

  final bool running;

  /// Changes that were not sent yet.
  final int waiting;
}

/// Runs the sync of every server on its own: one that is down does not hold
/// up the others. Triggers: app start, returning to the app, a new connection,
/// a change on this device (after a short pause), a change on the server that
/// it tells about at once, and every minute while the app is open, for the
/// case that the line to the server is cut.
class SyncController extends Notifier<Map<String, SyncState>>
    with WidgetsBindingObserver {
  Timer? _timer;
  Timer? _soon;
  final Set<String> _again = {};

  /// Servers that are not synced at the moment, see [deleteAccount].
  final Set<String> _held = {};

  /// The open lines, by server.
  final Map<String, LiveLine> _lines = {};
  bool _away = false;

  @override
  Map<String, SyncState> build() {
    final db = ref.watch(appDatabaseProvider);
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => syncAll());
    final connection = Connectivity().onConnectivityChanged.listen(
      (r) {
        if (!r.contains(ConnectivityResult.none)) syncAll();
      },
      onError: (Object _) {},
    );
    final changes = db
        .tableUpdates(TableUpdateQuery.onAllTables([
          db.songs, db.songVersions, db.songAttachments, db.songShares, //
          db.setlists, db.events, db.eventRsvps, db.rehearsals, //
          db.availabilityPolls, db.availabilityResponses, db.inkLayers, //
          db.posts, db.postReads, //
        ]))
        .listen((_) => _changed());
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
      _timer?.cancel();
      _soon?.cancel();
      connection.cancel();
      changes.cancel();
      _hangUp();
    });
    Future.microtask(syncAll);
    return const {};
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _away = false;
        syncAll();
      case AppLifecycleState.paused || AppLifecycleState.hidden:
        _away = true;
        _hangUp();
      case _:
    }
  }

  /// Whether the server tells about changes and nothing is under way.
  @visibleForTesting
  bool settled(String id) =>
      (_lines[id]?.isReady ?? false) && !(state[id]?.running ?? false);

  void _hangUp() {
    for (final line in _lines.values) {
      line.close();
    }
    _lines.clear();
  }

  /// Listens to the server when a sync has shown that it is there.
  void _listen(String id, String url, ServerSession session) {
    if (_away || !ref.mounted || _held.contains(id)) return;
    final old = _lines[id];
    if (old != null && old.isOpen && old.userId == session.userId) return;
    old?.close();
    _lines[id] = LiveLine(
      userId: session.userId,
      open: () async => ref.read(apiFactoryProvider)(url, session),
      onOpen: () => _receive(id),
      onChanges: (changes) => _announced(id, changes),
      onStage: (r) {
        if (ref.mounted) {
          ref.read(stageSessionsProvider.notifier).received(id, r);
        }
      },
      onLost: () {
        if (!_away) sync(id);
      },
    );
  }

  Future<void> _receive(String id, [Iterable<String>? changed]) => _exclusive(
      id,
      () => _run(id,
          receive: true,
          only: changed == null ? null : collectionsFor(changed)));

  /// The server said that something changed; true when it was dealt with.
  Future<bool> _announced(String id, List<LiveChange> changes) async {
    if (!ref.mounted) return true;
    // Its own changes are among them until the running sync is done.
    if (state[id]?.running ?? false) return false;
    final db = ref.read(appDatabaseProvider);
    final news = [
      for (final c in changes)
        if (!await SyncEngine.knows(db, id, c)) c,
    ];
    if (news.isEmpty || !ref.mounted) return true;
    if (news.every((c) => syncedContent.contains(c.collection))) {
      await _receive(id, {for (final c in news) c.collection});
    } else {
      await sync(id);
    }
    return true;
  }

  void _changed() {
    _soon?.cancel();
    _soon = Timer(const Duration(seconds: 2), () async {
      if (!ref.mounted) return;
      final db = ref.read(appDatabaseProvider);
      for (final s in await ref.read(serverRepositoryProvider).servers()) {
        final before = state[s.id]?.waiting ?? 0;
        final waiting = await pendingChanges(db, s.id);
        if (!ref.mounted) return;
        if (waiting != before) _set(s.id, waiting: waiting);
        // A run that changes nothing writes nothing here, so what the server
        // refuses does not make this go round in circles.
        if (waiting > 0 || await inkWaiting(db, s.id)) unawaited(sync(s.id));
      }
    });
  }

  void _set(String id, {bool? running, int? waiting}) {
    if (!ref.mounted) return;
    final old = state[id] ?? const SyncState();
    state = {
      ...state,
      id: SyncState(
        running: running ?? old.running,
        waiting: waiting ?? old.waiting,
      ),
    };
  }

  Future<void> syncAll() async {
    if (!ref.mounted) return;
    final servers = await ref.read(serverRepositoryProvider).servers();
    await Future.wait([for (final s in servers) sync(s.id)]);
  }

  /// Syncs one server; a second call while it runs makes it run once more.
  Future<SyncReport?> sync(String id) => _exclusive(id, () => _run(id));

  /// Runs [first] as the only sync of the server; what was asked for
  /// meanwhile follows as full syncs.
  Future<SyncReport?> _exclusive(
      String id, Future<SyncReport?> Function() first) async {
    if (!ref.mounted || _held.contains(id)) return null;
    if (state[id]?.running ?? false) {
      _again.add(id);
      return null;
    }
    _set(id, running: true);
    SyncReport? report;
    try {
      report = await first();
      while (_again.remove(id) && (report?.ok ?? false) && ref.mounted) {
        report = await _run(id);
      }
    } finally {
      if (ref.mounted) {
        final waiting = await pendingChanges(ref.read(appDatabaseProvider), id);
        _set(id, running: false, waiting: waiting);
      }
    }
    return report;
  }

  /// With [receive] only what others changed, see [SyncEngine.receive]; of it
  /// the collections [only].
  Future<SyncReport?> _run(String id,
      {bool receive = false, Set<String>? only}) async {
    final repo = ref.read(serverRepositoryProvider);
    final sessions = ref.read(sessionStoreProvider);
    final server = await repo.server(id);
    if (server == null) return null;
    final session = await sessions.read(id);
    if (session == null) {
      _lines.remove(id)?.close();
      if (!const {'signedOut', accountDeletedError}
          .contains(server.lastError)) {
        await repo.signOut(id);
      }
      return null;
    }
    final api = await ref.read(apiFactoryProvider)(server.url, session);
    try {
      final engine = SyncEngine(
        ref.read(appDatabaseProvider),
        ref.read(fileStoreProvider),
        api,
        id,
        onTransfer: (attachment, part) {
          if (ref.mounted) {
            ref.read(transfersProvider.notifier).set(attachment, part);
          }
        },
      );
      if (receive) return await engine.receive(only: only);
      final report = await engine.run();
      final renewed = api.session;
      if (renewed != null &&
          renewed.token != session.token &&
          // Not signed out or removed meanwhile.
          await sessions.read(id) != null) {
        await sessions.write(id, renewed);
      }
      if (report.ok) {
        final now = await sessions.read(id);
        if (now != null) _listen(id, server.url, now);
      } else {
        _lines.remove(id)?.close();
      }
      return report;
    } catch (e, st) {
      talker.handle(e, st, 'Sync failed');
      await repo.reportError(id);
      if (kDebugMode) rethrow;
      return null;
    } finally {
      api.close();
    }
  }

  /// Removes a server from this device, after a running sync has stopped: it
  /// would otherwise write its data once more.
  Future<void> remove(String id) async {
    await ref.read(sessionStoreProvider).write(id, null);
    await _stopped(id);
    await ref.read(serverRepositoryProvider).remove(id);
    ref.read(stageSessionsProvider.notifier).forget(id);
    state = {...state}..remove(id);
  }

  Future<void> _stopped(String id) async {
    _again.remove(id);
    _lines.remove(id)?.close();
    while (state[id]?.running ?? false) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  /// Runs [action] while this server is not synced, then syncs it: for work
  /// that a sync in between would undo. Unsent changes go out first.
  Future<void> alone(String id, Future<void> Function() action) async {
    await sync(id);
    _held.add(id);
    try {
      await _stopped(id);
      await action();
    } finally {
      _held.remove(id);
    }
    await sync(id);
  }

  /// Deletes the person's account on the server for good, closing
  /// [closeOrganizations] (remote ids) first. Throws [ServerException] when
  /// the server refuses it; then nothing changed on this device. With
  /// [keepData] what is on this device stays readable, otherwise the server
  /// is removed with its data.
  Future<void> deleteAccount(
    String id,
    String password, {
    required bool keepData,
    List<String> closeOrganizations = const [],
  }) async {
    // A sync in between would take the closed organizations' songs away.
    _held.add(id);
    try {
      await _stopped(id);
      await online(id, thenSync: false, (api) async {
        for (final org in closeOrganizations) {
          await api.delete('organizations', org);
        }
        await api.deleteAccount(password);
      });
      final repo = ref.read(serverRepositoryProvider);
      if (keepData) {
        await repo.accountDeleted(id);
      } else {
        await remove(id);
      }
    } finally {
      _held.remove(id);
    }
  }

  /// The organizations whose only admin the person is, with the number of
  /// other people in them.
  Future<List<({String id, int others})>> onlyAdminOf(String id) =>
      online(id, thenSync: false, (api) async {
        final me = api.session!.userId;
        final people = <Record>[];
        for (var page = 1;; page++) {
          final part = await api.list('org_memberships',
              filter: 'deleted = false && organization.deleted = false',
              sort: 'id',
              page: page);
          people.addAll(part);
          if (part.length < 200) break;
        }
        bool admin(Record p) => p['role'] == 'admin';
        // The private library goes with the account by itself.
        final own = await libraryOn(ref.read(appDatabaseProvider), id);
        people.removeWhere(
            (p) => p['organization'] == own?.organization.remoteId);
        return [
          for (final m in people)
            if (m['user'] == me && admin(m))
              if (people.where((p) => p['organization'] == m['organization'])
                  case final all
                  when all.where(admin).length == 1)
                (id: m['organization']! as String, others: all.length - 1),
        ];
      });

  /// Runs an action that needs the server (inviting, roles, groups), then
  /// syncs. Throws [ServerException].
  Future<T> online<T>(
    String id,
    Future<T> Function(ServerApi api) action, {
    bool thenSync = true,
  }) async {
    final server = (await ref.read(serverRepositoryProvider).server(id))!;
    final session = await ref.read(sessionStoreProvider).read(id);
    if (session == null) throw const ServerException(SyncProblem.signedOut);
    final api = await ref.read(apiFactoryProvider)(server.url, session);
    try {
      final result = await action(api);
      if (thenSync) await sync(id);
      return result;
    } finally {
      api.close();
    }
  }
}

/// Recordings on their way, by attachment: how much of it, 0..1.
class Transfers extends Notifier<Map<String, double>> {
  @override
  Map<String, double> build() => const {};

  /// Null = done.
  void set(String attachment, double? part) {
    final before = state[attachment];
    if (part == null) {
      if (before != null) state = {...state}..remove(attachment);
    } else if (before == null || part - before >= 0.02 || part < before) {
      state = {...state, attachment: part.clamp(0, 1)};
    }
  }
}

final transfersProvider =
    NotifierProvider<Transfers, Map<String, double>>(Transfers.new);

final syncControllerProvider =
    NotifierProvider<SyncController, Map<String, SyncState>>(
        SyncController.new);
