// Showing a set to guests without the app, against a real server: they read
// what is played, follow the stage of the device that released it, also after
// a lost connection, and lose it with the end.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/sync/pocketbase_api.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/stage_session.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/guest_release.dart';

import '../support/abc.dart';
import 'zentrale.dart';

class _Quiet extends SyncController {
  @override
  Map<String, SyncState> build() => const {};
}

void main() {
  test('guests get words and chords, no remarks and no tablature', () {
    final sections = guestSections(ChordProDocument.parse('''
{title: X}
{c: Capo 2, langsam}
{soc: Refrain}
[C]Hallo [G]Welt
{eoc}
{sot}
e|--0--|
{eot}

{c: nur für die Band}
'''));
    expect(jsonEncode(sections), jsonEncode([
      {'kind': 'verse', 'label': '', 'lines': <Object>[]},
      {
        'kind': 'chorus', 'label': 'Refrain',
        'lines': [
          [['C', 'Hallo '], ['G', 'Welt']],
        ],
      },
      {'kind': 'verse', 'label': '', 'lines': <Object>[]},
    ].where((s) => (s['lines']! as List).isNotEmpty).toList()));
  });

  test('a song that is only there as notes is read from them', () async {
    final d = Device();
    final song = await d.songs.importSongScore(
        loadSongs().firstWhere((s) => s.title == 'Oh! Susanna').score,
        fallbackTitle: 'Oh! Susanna');
    final set = await d.sets.createSetlist(name: 'Fest');
    await d.sets.addSong(set, song);
    final guests = (await guestSongsOf(d.sets, d.songs, set)).single;
    expect(guests.hasText, isTrue);
    expect(guests.shared, isFalse);
    await d.close();
  });

  final known =
      File('$serverDir/server/pb_migrations/1801200000_guest_sets.js')
          .existsSync();
  if (skipReason != null || !known) {
    test('guests', () {}, skip: skipReason ?? 'the server does not know it');
    return;
  }

  late Zentrale z;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    z = await Zentrale.start(env: {'SSC_URL': 'https://chor.example.org'});
  });
  tearDown(() => z.stop());

  Future<void> mode(String value) =>
      z.admin('POST', '/api/ssc/operator/guest-sets', {'mode': value});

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

  Future<(int, Map<String, dynamic>)> guest(String url) async {
    final r = await http.get(Uri.parse('${z.url}/api/ssc/guest-set'),
        headers: {'x-ssc-guest': url.split('/setlist#').last});
    return (r.statusCode, (jsonDecode(r.body) as Map).cast<String, dynamic>());
  }

  Future<void> until(FutureOr<bool> Function() there, String what) async {
    for (var i = 0; i < 300; i++) {
      if (await there()) return;
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    fail('not in time: $what');
  }

  Matcher refused(String code) => throwsA(
      isA<ServerException>().having((e) => e.has(code), code, isTrue));

  test('release, follow, change and end', () async {
    final v = await Verein.found(z);
    final a = await v.song('Eins', text: '{artist: Trad.}\n[C]Hallo');
    final b = await v.song('Zwei', text: '[C]Du');
    final hidden = await v.song('Geheim', text: 'Geheimer Text');
    final group = await v.anna.group('A');
    final set =
        await v.anna.sets.createSetlist(name: 'Fest', workspaceId: group.id);
    for (final s in [a, b, hidden]) {
      await v.anna.sets.addSong(set, s);
    }
    final items = await v.anna.sets.items(set);
    // The second one two semitones higher.
    await v.anna.db.into(v.anna.db.songVersions).insertOnConflictUpdate(
        (await (v.anna.db.select(v.anna.db.songVersions)
                  ..where((t) => t.id.equals(items[1].versionId!)))
                .getSingle())
            .copyWith(transpose: 2, dirty: true));

    final c = app(v.anna);
    await c.read(sharedPreferencesProvider.future);
    final releases = c.read(guestReleasesProvider.notifier);
    Future<void> release() => releases.release(set,
        hours: 6, chords: true, left: {items[2].id.split('/').last});
    await expectLater(release(), refused('guests_not_allowed'));
    await mode('on');
    expect((await releases.ask(set))!.allowed, isTrue);
    // Never synced so far: releasing does that first.
    await release();
    final now = c.read(guestReleasesProvider)[set]!;
    expect(now.url, startsWith('https://chor.example.org/setlist#'));
    final (status, seen) = await guest(now.url);
    expect(status, 200);
    expect(seen['name'], 'Fest');
    expect([for (final s in seen['songs'] as List) (s as Map)['title']],
        ['Eins', 'Zwei']);
    expect(jsonEncode(seen['songs']), contains('["D","Du"]'));
    expect(jsonEncode(seen), isNot(contains('Geheim')));

    // On the stage while the server is away: they follow once it is back.
    await z.halt();
    await releases.lead(set);
    final leader = c.read(stageLeaderProvider.notifier);
    leader.show(
        song: 's', set: now.set, item: items[1].id.split('/').last,
        place: const StagePlace(part: 0.5));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(c.read(stageLeaderProvider)?.offline, isTrue);
    await z.resume();
    await until(() async => (await guest(now.url)).$2['now'] != null,
        'the place after the break');
    expect((await guest(now.url)).$2['now'],
        containsPair('item', items[1].id.split('/').last));
    expect(c.read(stageLeaderProvider)?.offline, isFalse);

    // Another device of the app, or a restart: the address is still known.
    final again = app(v.anna);
    await again.read(sharedPreferencesProvider.future);
    expect(again.read(guestReleasesProvider)[set]?.url, now.url);

    // A corrected text arrives, chords go.
    await (v.anna.db.update(v.anna.db.songs)..where((t) => t.id.equals(a)))
        .write(const SongsCompanion(bodyChordPro: Value('[C]Guten Tag')));
    await releases.change(set);
    expect(jsonEncode((await guest(now.url)).$2), contains('Guten Tag'));
    await releases.change(set, chords: false, hours: 12);
    final later = (await guest(now.url)).$2;
    expect(jsonEncode(later['songs']), isNot(contains('"D"')));
    expect(later['seconds'], greaterThan(11 * 3600));

    // Somebody else who leads the group ends it.
    final (carl, _) =
        await v.join('Carl', groups: [v.a], role: 'planner');
    final other = app(carl);
    final carls = (await carl.db.select(carl.db.setlists).get()).single.id;
    final state =
        (await other.read(guestReleasesProvider.notifier).ask(carls))!;
    expect(state.release, now.id);
    await other
        .read(guestReleasesProvider.notifier)
        .end(carls, state.release!);
    expect((await guest(now.url)).$1, 404);
    await releases.ask(set);
    expect(c.read(guestReleasesProvider), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('a set of the private library', () async {
    await z.admin(
        'POST', '/api/ssc/operator/private-libraries', {'mode': 'on'});
    await mode('on');
    final me = Device();
    final id = await me.signUp(z, 'Ich');
    await (await me.api(id)).startPrivateLibrary();
    await me.repo.useLibrary(id, on: true);
    final song = await me.songs.createSong(title: 'Meins', bodyChordPro: 'La');
    final set = await me.sets.createSetlist(name: 'Zuhause');
    await me.sets.addSong(set, song);
    await me.sync(id);
    final c = app(me);
    await c.read(sharedPreferencesProvider.future);
    final releases = c.read(guestReleasesProvider.notifier);
    await releases.release(set, hours: 3, chords: false, left: {});
    final now = c.read(guestReleasesProvider)[set]!;
    expect(jsonEncode((await guest(now.url)).$2['songs']), contains('Meins'));
    await releases.lead(set);
    c.read(stageLeaderProvider.notifier).show(
        song: '', set: now.set,
        item: (await me.sets.items(set)).single.id.split('/').last,
        place: const StagePlace());
    await until(() async => (await guest(now.url)).$2['now'] != null,
        'the place in the own set');
    await releases.end(set, now.id);
    expect((await guest(now.url)).$1, 404);
    expect(c.read(guestReleasesProvider), isEmpty);
  });

  test('a set on this device alone cannot be shown', () async {
    final me = Device();
    await me.signUp(z, 'Ich');
    final set = await me.sets.createSetlist(name: 'Lokal');
    expect(await app(me).read(guestReleasesProvider.notifier).ask(set), isNull);
  });
}
