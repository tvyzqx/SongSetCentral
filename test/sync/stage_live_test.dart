// Turning pages together: what the leader shows reaches the group at once,
// survives a server that is away for a while, and ends. Against a real server.
import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/sync/pocketbase_api.dart';
import 'package:songsetcentral/core/sync/stage_session.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';

import 'zentrale.dart';

class _Quiet extends SyncController {
  @override
  Map<String, SyncState> build() => const {};
}

void main() {
  final known = File(
          '$serverDir/server/pb_migrations/1800600000_group_work.js')
      .existsSync();
  if (skipReason != null || !known) {
    test('stage', () {}, skip: skipReason ?? 'the server does not know it');
    return;
  }

  late Zentrale z;
  setUp(() async => z = await Zentrale.start());
  tearDown(() => z.stop());

  ProviderContainer app(Device d) {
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
      c
          .read(syncControllerProvider.notifier)
          .didChangeAppLifecycleState(AppLifecycleState.paused);
      c.dispose();
    });
    return c;
  }

  Future<void> until(FutureOr<bool> Function() there, String what) async {
    for (var i = 0; i < 300; i++) {
      if (await there()) return;
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    fail('not in time: $what');
  }

  test('song and place follow, through a break of the connection', () async {
    final v = await Verein.found(z);
    final (bert, bertId) = await v.join('Bert', groups: [v.a]);
    final (carl, carlId) = await v.join('Carl', groups: [v.b]);
    await v.anna.sync(v.annaId);
    final group = (await v.anna.group('A')).id;

    final leads = app(v.anna), follows = app(bert), other = app(carl);
    for (final (c, id) in [(follows, bertId), (other, carlId)]) {
      final sync = c.read(syncControllerProvider.notifier);
      await sync.sync(id);
      await until(() => sync.settled(id), 'an open line');
    }
    StageSession? seen() => follows
        .read(stageSessionsProvider)
        .values
        .where((s) => s.band == v.a)
        .firstOrNull;

    final leader = leads.read(stageLeaderProvider.notifier);
    await leader.start(group);
    leader.show(song: 's1', place: const StagePlace(kind: 'notes', bar: 4, part: 0.2));
    final clock = Stopwatch()..start();
    await until(() => seen()?.place.bar == 4, 'the first place');
    expect(clock.elapsedMilliseconds, lessThan(3000));
    expect((seen()!.song, seen()!.active, seen()!.place.kind),
        ('s1', true, 'notes'));
    expect(seen()!.isLive(DateTime.now()), isTrue);

    // Quickly on: the last place counts.
    for (var i = 5; i < 25; i++) {
      leader.show(song: 's1', place: StagePlace(kind: 'notes', bar: i));
    }
    await until(() => seen()?.place.bar == 24, 'the last place');

    // Away and back: the leader goes on, the present place arrives.
    await z.halt();
    leader.show(song: 's2', set: 'set', item: 'i', place: const StagePlace(part: 0.5));
    await until(() => leads.read(stageLeaderProvider)?.offline ?? false,
        'says that there is no connection');
    expect(seen()!.song, 's1', reason: 'the page stays as it is');
    await z.resume();
    await follows.read(syncControllerProvider.notifier).sync(bertId);
    await until(() => seen()?.song == 's2', 'the place after the break');
    expect((seen()!.set, seen()!.item, seen()!.place.part), ('set', 'i', 0.5));
    // The page of the others may be there before the answer to the leader.
    await until(() => leads.read(stageLeaderProvider)?.offline == false,
        'the leader knows that the connection is back');

    // Another group hears nothing.
    expect(other.read(stageSessionsProvider), isEmpty);

    // From one song to the next without an end in between.
    leader.left();
    leader.show(song: 's3', place: const StagePlace());
    await until(() => seen()?.song == 's3', 'the next song');
    await Future<void>.delayed(const Duration(milliseconds: 2300));
    expect(seen()!.active, isTrue);
    leader.left();
    await until(() => !(seen()!.active), 'the end');
    expect(leads.read(stageLeaderProvider), isNull);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('a member cannot lead', () async {
    final v = await Verein.found(z);
    final (bert, _) = await v.join('Bert', groups: [v.a]);
    final c = app(bert);
    final leader = c.read(stageLeaderProvider.notifier);
    await leader.start((await bert.group('A')).id);
    leader.show(song: 's', place: const StagePlace());
    await until(() => c.read(stageLeaderProvider) == null, 'refused');
  });
}
