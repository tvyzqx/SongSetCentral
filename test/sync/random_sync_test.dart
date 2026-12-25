// Random work on several devices, with lost connections, until everything has
// settled (KONZEPT E12): all devices show the same, and nothing anybody typed
// has vanished without a trace.
import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/sync/pocketbase_api.dart';
import 'package:songsetcentral/core/sync/record_mapping.dart';
import 'package:songsetcentral/db/app_database.dart';

import 'zentrale.dart';

void main() {
  if (skipReason case final reason?) {
    test('random', () {}, skip: reason);
    return;
  }
  late Zentrale z;
  setUpAll(() async => z = await Zentrale.start());
  tearDownAll(() => z.stop());

  final seeds = [
    for (final s in const String.fromEnvironment('SEEDS', defaultValue: '1,2,3')
        .split(','))
      int.parse(s),
  ];
  for (final seed in seeds) {
    test('seed $seed', () async {
      final random = Random(seed);
      final v = await Verein.found(z);
      final lines = [FlakyClient(1 << 30), FlakyClient(1 << 30)];
      final (carl, carlId) = await v.join('Carl',
          groups: [v.a, v.b],
          orgRole: 'librarian',
          role: 'planner',
          device: Device(client: () => lines[0]));
      final (dora, doraId) = await v.join('Dora',
          groups: [v.a], device: Device(client: () => lines[1]));
      final devices = [(v.anna, v.annaId), (carl, carlId), (dora, doraId)];

      // Everything typed, by a mark that can be found again. A mark may
      // disappear only by a later edit of the same field on the same device
      // or by a decision for the other side.
      final written = <String>{};
      final given = <String>{};
      var n = 0;
      String mark() {
        final m = 'M${seed}x${n++}x';
        written.add(m);
        return m;
      }

      // What happened, printed when a mark is lost.
      final log = <String>[];
      String who(Device d) => ['Anna', 'Carl', 'Dora'][
          [v.anna, carl, dora].indexOf(d)];

      T pick<T>(List<T> list) => list[random.nextInt(list.length)];
      // An edit replaces what the person saw before, knowingly.
      void replaced(String? old) {
        for (final m in RegExp(r'M\d+x\d+x').allMatches(old ?? '')) {
          given.add(m.group(0)!);
        }
      }

      Future<void> step(Device d, bool mayEditSongs) async {
        final songs = [
          for (final s in await d.allSongs())
            if (!s.deleted && s.serverId != null) s,
        ];
        final versions = [
          for (final x in await d.allVersions())
            if (!x.deleted && x.serverId != null) x,
        ];
        final sets = [
          for (final s in await d.sets.watchSetlists().first)
            if (s.serverId != null) s,
        ];
        switch (random.nextInt(12)) {
          case 0 when mayEditSongs:
            final id = await d.songs
                .createSong(title: mark(), bodyChordPro: '[C]${mark()}');
            await d.repo.shareSong(id,
                organization: await d.org(),
                groups: [
                  for (final g in await (d.db.select(d.db.workspaces)).get())
                    if (random.nextBool()) g,
                ],
                allGroups: random.nextInt(4) == 0);
          case 1 || 2 when mayEditSongs && songs.isNotEmpty:
            final s = pick(songs);
            if (random.nextBool()) {
              replaced(s.bodyChordPro);
              await d.songs.updateSong(s.id, textPatch('[C]${mark()}'));
            } else {
              replaced(s.composer);
              await d.songs
                  .updateSong(s.id, SongsCompanion(composer: Value(mark())));
            }
          case 3 when mayEditSongs && songs.length > 3:
            final s = pick(songs);
            replaced('${s.title}${s.bodyChordPro}${s.composer}');
            for (final x in versions.where((x) => x.songId == s.id)) {
              replaced('${x.name}${x.notes}${x.style}${x.bodyChordPro}');
            }
            log.add('${who(d)} deletes song ${s.title}');
            await d.songs.deleteSong(s.id);
          case 4 when songs.isNotEmpty:
            final group = (await (d.db.select(d.db.workspaces)
                      ..where((t) => t.name.equals('A')))
                    .get())
                .firstOrNull;
            if (group == null) return;
            final song = pick(songs);
            final shares = await d.repo.sharesOf(song);
            if (!shares.any((x) => x.allGroups || x.workspaceId == group.id)) {
              return;
            }
            await d.songs.createVersion(
                songId: song.id, name: mark(), workspaceId: group.id);
          case 5 || 6 || 7 when versions.isNotEmpty:
            final x = pick(versions);
            switch (random.nextInt(3)) {
              case 0:
                replaced(x.notes);
                await d.songs.updateVersion(
                    x.id, SongVersionsCompanion(notes: Value(mark())));
              case 1:
                replaced(x.style);
                await d.songs.updateVersion(
                    x.id, SongVersionsCompanion(style: Value(mark())));
              default:
                replaced(x.bodyChordPro);
                await d.songs.updateVersion(x.id,
                    SongVersionsCompanion(bodyChordPro: Value('[C]${mark()}')));
            }
          case 8 when d == v.anna && versions.isNotEmpty:
            await d.songs.updateVersion(
                pick(versions).id,
                SongVersionsCompanion(
                    editPolicy: Value(pick(['locked', 'leaders', 'all']))));
          case 9 when mayEditSongs:
            await d.sets.createSetlist(
                name: mark(), workspaceId: (await d.group('A')).id);
          case 10 when mayEditSongs && sets.isNotEmpty:
            final s = pick(sets);
            replaced(s.venue);
            await d.sets
                .updateSetlist(s.id, SetlistsCompanion(venue: Value(mark())));
          case 11 when mayEditSongs && sets.isNotEmpty && songs.isNotEmpty:
            await d.sets.addSong(pick(sets).id, pick(songs).id);
          default:
        }
      }

      Future<void> decide(Device d) async {
        for (final s in await d.allSongs()) {
          if (s.conflictJson == null) continue;
          final theirs = random.nextBool();
          replaced(theirs
              ? '${s.title}${s.bodyChordPro}${s.composer}'
              : s.conflictJson);
          await d.repo.resolveSong(
              s.id, theirs ? decodeJsonMap(s.conflictJson!).keys.toSet() : {});
        }
        for (final x in await d.allVersions()) {
          if (x.conflictJson == null) continue;
          final theirs = random.nextBool();
          replaced(theirs
              ? '${x.name}${x.notes}${x.style}${x.bodyChordPro}'
              : x.conflictJson);
          await d.repo.resolveVersion(
              x.id, theirs ? decodeJsonMap(x.conflictJson!).keys.toSet() : {});
        }
        for (final s in await d.db.select(d.db.setlists).get()) {
          if (s.conflictJson == null) continue;
          final theirs = random.nextBool();
          replaced(theirs ? '${s.name}${s.venue}' : s.conflictJson);
          await d.repo.resolveSetlist(
              s.id, theirs ? decodeJsonMap(s.conflictJson!).keys.toSet() : {});
        }
      }

      for (var round = 0; round < 60; round++) {
        final (d, id) = pick(devices);
        final before = n;
        await step(d, d != dora);
        if (n > before) {
          log.add('$round ${who(d)} writes M${seed}x${before}x..M${seed}x${n - 1}x');
        }
        if (random.nextInt(3) == 0) {
          final (e, eid) = pick(devices);
          for (final l in lines) {
            l.budget = random.nextInt(3) == 0 ? random.nextInt(25) : 1 << 30;
          }
          log.add('$round ${who(e)} ${await e.sync(eid)}');
          if (random.nextBool()) await decide(e);
        }
        expect(id, isNotEmpty);
      }

      // Everybody online until nothing moves any more.
      for (final l in lines) {
        l.budget = 1 << 30;
      }
      for (var i = 0; i < 8; i++) {
        for (final (d, id) in devices) {
          final r = await d.sync(id);
          expect(r.ok, isTrue, reason: '$r');
          await decide(d);
        }
      }
      for (final (d, id) in devices) {
        final r = await d.sync(id);
        expect((r.sent, r.received, r.waiting), (0, 0, 0), reason: '$r');
      }

      // The same content everywhere, as far as each may see it.
      Future<Map<String, Object?>> content(Device d) async => {
            for (final s in await d.allSongs())
              if (s.serverId != null)
                's${s.remoteId}': songFieldsOf(s, const {}).toString(),
            for (final x in await d.allVersions())
              if (x.serverId != null) 'v${x.remoteId}': versionFieldsOf(x).toString(),
            for (final s in await d.sets.watchSetlists().first)
              if (s.serverId != null)
                'l${s.remoteId}':
                    '${s.name}|${s.venue}|${[for (final i in await d.sets.watchItems(s.id).first) i.songRemoteId]}',
          };
      final all = await content(v.anna);
      for (final d in [carl, dora]) {
        final part = await content(d);
        for (final e in part.entries) {
          expect(e.value, all[e.key], reason: e.key);
        }
      }
      expect((await content(carl)).keys.where((k) => k.startsWith('s')).toSet(),
          all.keys.where((k) => k.startsWith('s')).toSet());

      // Nothing vanished silently.
      final found = StringBuffer();
      for (final (d, _) in devices) {
        for (final t in ['songs', 'song_versions', 'setlists', 'app_notifications']) {
          for (final r in await d.db.customSelect('SELECT * FROM $t').get()) {
            found.write(r.data);
          }
        }
      }
      final text = found.toString();
      final server = StringBuffer();
      for (final c in ['songs', 'song_versions', 'setlists']) {
        for (final r in (await z.admin('GET',
            '/api/collections/$c/records?perPage=500'))['items'] as List) {
          server.writeln('$c $r');
        }
      }
      // What someone deleted together with its song is in the server's trash
      // for 30 days.
      final trash = server.toString();
      final lost = [
        for (final m in written.difference(given))
          if (!text.contains(m) && !trash.contains(m)) m,
      ];
      expect(lost, isEmpty, reason: log.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 4)));
  }
}
