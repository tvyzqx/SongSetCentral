// Versions per group and sets (KONZEPT E8, E9) with a real server and
// simulated devices.
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/same_song.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';

import 'zentrale.dart';

void main() {
  if (skipReason case final reason?) {
    test('sync', () {}, skip: reason);
    return;
  }
  late Zentrale z;
  setUpAll(() async => z = await Zentrale.start());
  tearDownAll(() => z.stop());

  Future<SongVersion> only(Device d) async =>
      (await d.allVersions()).where((v) => v.serverId != null).single;

  /// Anna's version in group A of a shared song, on both devices.
  Future<({Verein v, Device bert, String bertId, String song, String version})>
      setup({
    String kind = 'band',
    String? policy,
    SongVersionsCompanion patch = const SongVersionsCompanion(),
  }) async {
    final v = await Verein.found(z, kindA: kind);
    final song = await v.song('Lied', text: '{key: G}\n[G]Eins\n\n[C]Zwei');
    final version = await v.anna.songs.createVersion(
      songId: song,
      name: 'Konzert',
      workspaceId: (await v.anna.group('A')).id,
      editPolicy: policy ?? (kind == 'band' ? 'all' : 'leaders'),
    );
    await v.anna.songs.updateVersion(version, patch);
    expect((await v.anna.sync(v.annaId)).ok, isTrue);
    final (bert, bertId) = await v.join('Bert', groups: [v.a]);
    return (v: v, bert: bert, bertId: bertId, song: song, version: version);
  }

  group('versions', () {
    test('band: two members change different things, both arrive', () async {
      final s = await setup(
          patch: const SongVersionsCompanion(transpose: Value(-2)));
      final mine = await only(s.bert);
      expect((mine.transpose, mine.isDefault, mine.editPolicy), (-2, true, 'all'));
      // The group's default is what Bert sees.
      final song = (await s.bert.allSongs()).single;
      expect(chooseVersion(song, await s.bert.allVersions())!.id, mine.id);

      await s.v.anna.songs.updateVersion(
          s.version, const SongVersionsCompanion(bpm: Value(120)));
      await s.bert.songs.updateVersion(
          mine.id, const SongVersionsCompanion(style: Value('Swing')));
      await s.v.anna.sync(s.v.annaId);
      expect((await s.bert.sync(s.bertId)).conflicts, 0);
      await s.v.anna.sync(s.v.annaId);
      for (final d in [s.v.anna, s.bert]) {
        final x = await only(d);
        expect((x.bpm, x.style, x.dirty, x.conflictJson),
            (120, 'Swing', false, null));
      }
    });

    test('moved by octaves; a server before 0.1.15 keeps the key', () async {
      final now = File(
              '${Platform.environment['SSC_SERVER_DIR'] ?? '/opt/songsetcentral-server'}'
              '/server/pb_migrations/1801300000_octaves.js')
          .existsSync();
      final s = await setup(
          patch: const SongVersionsCompanion(transpose: Value(26)));
      expect((await only(s.bert)).transpose, now ? 26 : 2);
      await s.v.anna.songs.updateVersion(
          s.version, const SongVersionsCompanion(transpose: Value(-36)));
      expect((await s.v.anna.sync(s.v.annaId)).ok, isTrue);
      await s.bert.sync(s.bertId);
      for (final d in [s.v.anna, s.bert]) {
        final x = await only(d);
        expect((x.transpose, x.dirty, x.conflictJson),
            (now ? -36 : 0, false, null));
      }
    });

    test('the same field changed by both: both states, then a choice',
        () async {
      final s = await setup();
      final mine = await only(s.bert);
      await s.v.anna.songs
          .updateVersion(s.version, const SongVersionsCompanion(bpm: Value(100)));
      await s.bert.songs.updateVersion(
          mine.id, const SongVersionsCompanion(bpm: Value(80), notes: Value('n')));
      await s.v.anna.sync(s.v.annaId);
      expect((await s.bert.sync(s.bertId)).conflicts, greaterThan(0));
      final open = await only(s.bert);
      expect((open.bpm, open.conflictJson), (80, '{"tempo":100}'));
      await s.bert.repo.resolveVersion(mine.id, {'tempo'});
      await s.bert.sync(s.bertId);
      await s.v.anna.sync(s.v.annaId);
      for (final d in [s.v.anna, s.bert]) {
        final x = await only(d);
        expect((x.bpm, x.notes, x.conflictJson, x.dirty), (100, 'n', null, false));
      }
    });

    test('orchestra: a member can change nothing, the work stays private',
        () async {
      final s = await setup(kind: 'orchestra');
      final mine = await only(s.bert);
      await s.bert.songs.updateVersion(
          mine.id, const SongVersionsCompanion(bpm: Value(66)));
      expect((await s.bert.sync(s.bertId)).ok, isTrue);
      expect((await only(s.bert)).bpm, isNull);
      final copy =
          (await s.bert.allVersions()).singleWhere((v) => v.serverId == null);
      expect((copy.bpm, copy.workspaceId), (66, null));
      expect(await s.bert.notices(), ['versionKeptAsCopy']);
      // Neither straight at the server.
      final api = await s.bert.api(s.bertId);
      for (final body in [
        {'tempo': 66, 'revision': 999999},
        {'edit_policy': 'all'},
        {'deleted': true},
        {'is_default': false},
      ]) {
        await expectLater(
          api.update('song_versions', mine.remoteId!, body),
          throwsA(isA<ServerException>()
              .having((e) => e.problem, 'problem', SyncProblem.forbidden)),
        );
      }
      await expectLater(
        api.create('song_versions', {
          'band': s.v.a,
          'song': (await s.bert.allSongs()).single.remoteId,
          'name': 'Berts',
        }),
        throwsA(isA<ServerException>()),
      );
      await s.v.anna.sync(s.v.annaId);
      expect((await only(s.v.anna)).bpm, isNull);
    });

    test('locked while someone changes it offline', () async {
      final s = await setup();
      final mine = await only(s.bert);
      await s.bert.songs.updateVersion(mine.id,
          const SongVersionsCompanion(bodyChordPro: Value('[G]Berts Text')));
      await s.v.anna.songs.updateVersion(
          s.version, const SongVersionsCompanion(editPolicy: Value('locked')));
      await s.v.anna.sync(s.v.annaId);
      await s.bert.sync(s.bertId);
      final now = await only(s.bert);
      expect((now.editPolicy, now.bodyChordPro, now.dirty), ('locked', '', false));
      final copy =
          (await s.bert.allVersions()).singleWhere((v) => v.serverId == null);
      expect(copy.bodyChordPro, '[G]Berts Text');
      expect(await s.bert.notices(), ['versionKeptAsCopy']);
      // Unlocked again and changed in one go by the leader: works, in order.
      await s.v.anna.songs.updateVersion(
          s.version,
          const SongVersionsCompanion(
              editPolicy: Value('leaders'), bpm: Value(70)));
      await s.v.anna.sync(s.v.annaId);
      await s.v.anna.songs.updateVersion(
          s.version,
          const SongVersionsCompanion(
              editPolicy: Value('locked'), bpm: Value(71)));
      expect((await s.v.anna.sync(s.v.annaId)).waiting, 0);
      await s.bert.sync(s.bertId);
      final end = await only(s.bert);
      expect((end.bpm, end.editPolicy), (71, 'locked'));
    });

    test('several versions, one default, order of parts, own notes', () async {
      final s = await setup();
      final group = await s.v.anna.group('A');
      final score = File('test/data/choral.musicxml').readAsBytesSync();
      final second = await s.v.anna.songs.createVersion(
          songId: s.song, name: 'Zweite', workspaceId: group.id);
      await s.v.anna.songs.updateVersion(
          second,
          SongVersionsCompanion(
            sequenceJson: Value(encodeSequence(const [
              SequenceStep(label: 'Zwei', section: 1, repeat: 2),
              SequenceStep(label: 'Eins', section: 0),
            ])),
            sequenceBase: const Value('text:verse,verse'),
          ));
      await s.v.anna.songs
          .saveVersionScore(second, MusicXmlScoreImport.fromBytes(score)!);
      await s.v.anna.songs.setDefaultVersion(
          songId: s.song, workspaceId: group.id, versionId: second);
      expect((await s.v.anna.sync(s.v.annaId)).waiting, 0);
      final r = await s.bert.sync(s.bertId);
      expect((r.ok, r.files), (true, 1));
      final versions = await s.bert.allVersions();
      expect(versions.where((v) => v.isDefault).single.name, 'Zweite');
      final got = versions.singleWhere((v) => v.name == 'Zweite');
      expect(decodeSequence(got.sequenceJson)!.first.repeat, 2);
      expect(got.scoreDoc, isNotNull);
      final annas = (await s.v.anna.songs.getVersion(second))!;
      expect(await s.bert.files.read(got.scoreFileKey!),
          await s.v.anna.files.read(annas.scoreFileKey!));
      final song = (await s.bert.allSongs()).single;
      final view = viewSong(song, got);
      expect(view.sequenceOutdated, isFalse);
      expect(view.song.bodyChordPro.indexOf('Zwei'),
          lessThan(view.song.bodyChordPro.indexOf('Eins')));
      // Bert picks the other one for the band.
      await s.bert.songs.setDefaultVersion(
          songId: song.id,
          workspaceId: got.workspaceId!,
          versionId: versions.singleWhere((v) => v.name == 'Konzert').id);
      expect((await s.bert.sync(s.bertId)).waiting, 0);
      await s.v.anna.sync(s.v.annaId);
      expect((await s.v.anna.allVersions()).where((v) => v.isDefault).single.name,
          'Konzert');
    });

    test('withdrawing the song takes the versions of that group', () async {
      final s = await setup();
      final song = await s.v.song('Beide', groups: ['A', 'B']);
      for (final g in ['A', 'B']) {
        await s.v.anna.songs.createVersion(
            songId: song,
            name: 'von $g',
            workspaceId: (await s.v.anna.group(g)).id);
      }
      await s.v.anna.sync(s.v.annaId);
      final (berta, id) = await s.v.join('Berta', groups: [s.v.a, s.v.b]);
      Future<Set<String>> names() async => {
            for (final v in await berta.allVersions())
              if (v.name.startsWith('von')) v.name,
          };
      expect(await names(), {'von A', 'von B'});
      await s.v.share(song, groups: ['B']);
      await berta.sync(id);
      expect(await names(), {'von B'});
      await s.v.share(song, groups: ['A', 'B']);
      await berta.sync(id);
      expect(await names(), {'von A', 'von B'});
    });

    test('deleted while someone changes it: kept as an own version', () async {
      final s = await setup();
      final mine = await only(s.bert);
      await s.bert.songs.updateVersion(
          mine.id, const SongVersionsCompanion(notes: Value('wichtig')));
      await s.v.anna.songs.deleteVersion(s.version);
      await s.v.anna.sync(s.v.annaId);
      await s.bert.sync(s.bertId);
      final left = (await s.bert.allVersions()).single;
      expect((left.serverId, left.notes), (null, 'wichtig'));
    });

    test('old states are on the server and can be brought back', () async {
      final s = await setup();
      for (final t in [90, 100, 110]) {
        await s.v.anna.songs.updateVersion(
            s.version, SongVersionsCompanion(bpm: Value(t)));
        await s.v.anna.sync(s.v.annaId);
      }
      final api = await s.bert.api(s.bertId);
      final history = await api.list('song_version_history',
          filter: 'version = {:v}',
          params: {'v': (await only(s.bert)).remoteId},
          sort: '-revision');
      expect([for (final h in history) (h['data'] as Map)['tempo']],
          [110, 100, 90, 0]);
    });
  });

  group('sets', () {
    Future<({Verein v, Device bert, String bertId, String song, String set})>
        withSet() async {
      final v = await Verein.found(z);
      final song = await v.song('Lied');
      final group = await v.anna.group('A');
      final set =
          await v.anna.sets.createSetlist(name: 'Konzert', workspaceId: group.id);
      await v.anna.sets.addSong(set, song);
      expect((await v.anna.sync(v.annaId)).waiting, 0);
      final (bert, id) = await v.join('Paul', groups: [v.a], role: 'planner');
      return (v: v, bert: bert, bertId: id, song: song, set: set);
    }

    test('arrive with version, key and order', () async {
      final s = await withSet();
      final version = await s.v.anna.songs.createVersion(
          songId: s.song,
          name: 'Tief',
          workspaceId: (await s.v.anna.group('A')).id);
      final item = (await s.v.anna.sets.watchItems(s.set).first).single;
      await s.v.anna.sets.updateItem(
          item.id,
          SetlistItemsCompanion(
              versionId: Value(version), keyOverride: const Value('D')));
      await s.v.anna.sets.updateSetlist(
          s.set,
          SetlistsCompanion(
              gigDate: Value(DateTime(2027, 3, 1, 19, 30)),
              venue: const Value('Halle')));
      expect((await s.v.anna.sync(s.v.annaId)).waiting, 0);
      await s.bert.sync(s.bertId);
      final set = (await s.bert.sets.watchSetlists().first).single;
      expect((set.name, set.venue, set.gigDate),
          ('Konzert', 'Halle', DateTime(2027, 3, 1, 19, 30)));
      final got = (await s.bert.sets.watchItems(set.id).first).single;
      expect(got.songId, (await s.bert.allSongs()).single.id);
      expect(got.keyOverride, 'D');
      expect((await s.bert.songs.getVersion(got.versionId!))!.name, 'Tief');
      // Looking at it changes nothing.
      expect((await s.bert.sync(s.bertId)).sent, 0);
    });

    test('the version of a song in a set is the same for everyone', () async {
      final s = await withSet();
      SongVersion mine(List<SongVersion> all) => all.singleWhere((v) => v.inSet);
      final hers = mine(await s.v.anna.songs.getVersions(s.song));
      expect((hers.name, hers.isDefault), ('Konzert', false));
      expect(hers.revision, greaterThan(0));

      // The planner may not make versions of the group, but changes this one.
      final his = mine(await s.bert.allVersions());
      final set = (await s.bert.sets.watchSetlists().first).single;
      expect((await s.bert.sets.items(set.id)).single.versionId, his.id);
      final song = (await s.bert.allSongs()).single;
      expect(chooseVersion(song, await s.bert.allVersions()), isNull);
      await s.bert.songs.moveVersion(song, his.id, 2);
      await s.bert.songs
          .updateVersion(his.id, const SongVersionsCompanion(capo: Value(3)));
      expect((await s.bert.sync(s.bertId)).waiting, 0);
      await s.v.anna.sync(s.v.annaId);
      final got = mine(await s.v.anna.songs.getVersions(s.song));
      expect((got.transpose, got.capo, got.syncError), (2, 3, null));

      // He adds a song, too, and takes the first one out.
      await s.bert.sets.addSong(set.id, song.id);
      await s.bert.sets.removeItem((await s.bert.sets.items(set.id)).first.id);
      final report = await s.bert.sync(s.bertId);
      expect((report.waiting, report.conflicts), (0, 0));
      await s.v.anna.sync(s.v.annaId);
      final left = mine(await s.v.anna.songs.getVersions(s.song));
      expect((left.id == got.id, left.capo), (false, 0));
      printOnFailure('got ${got.id}/${got.remoteId} left ${left.id}/${left.remoteId} '
          'bert ${[for (final v in await s.bert.allVersions()) '${v.id}/${v.remoteId}/${v.deleted}']} '
          'items ${[for (final i in await s.bert.sets.items(set.id)) '${i.id} ${i.versionId}']} '
          'anna ${[for (final i in await s.v.anna.sets.items(s.set)) '${i.id} ${i.versionId}']}');
      expect((await s.v.anna.sets.items(s.set)).single.versionId, left.id);
      expect((await s.v.anna.sync(s.v.annaId)).sent, 0);
      expect((await s.bert.sync(s.bertId)).sent, 0);
    });

    for (final move in [true, false]) {
      test('a personal set is given to a group: ${move ? 'moved' : 'copied'}',
          () async {
        final v = await Verein.found(z);
        final anna = v.anna;
        final group = await anna.group('A');
        final shared = await v.song('Da', text: '{key: G}\n[G]Da');
        final own = await anna.songs
            .createSong(title: 'Eigen', bodyChordPro: '{key: C}\n[C]Eigen');
        final set = await anna.sets.createSetlist(
            name: 'Probe', gigDate: DateTime(2027, 3, 1, 19, 30));
        await anna.sets.addSong(set, own);
        await anna.sets
            .addBreak(set, kind: talkKind, label: 'Hallo', seconds: 60);
        await anna.sets.addSong(set, shared);
        final first = (await anna.sets.items(set)).first;
        await anna.songs.moveVersion(
            (await anna.songs.getSong(own))!, first.versionId!, 2);
        await anna.songs.updateVersion(
            first.versionId!, const SongVersionsCompanion(capo: Value(3)));
        // Personal: nothing of it goes to the server.
        expect((await anna.sync(v.annaId)).waiting, 0);
        final (bert, bertId) = await v.join('Bert', groups: [v.a]);
        expect(await bert.sets.watchSetlists().first, isEmpty);

        await anna.repo.shareSong(own,
            organization: await anna.org(), groups: [group], allGroups: false);
        final given = await anna.sets.giveToGroup(set, group.id, move: move);
        expect(given == set, move);
        final report = await anna.sync(v.annaId);
        expect((report.ok, report.waiting, report.conflicts), (true, 0, 0));
        expect(await anna.notices(), isEmpty);

        await bert.sync(bertId);
        final got = (await bert.sets.watchSetlists().first).single;
        expect((got.name, got.gigDate), ('Probe', DateTime(2027, 3, 1, 19, 30)));
        final items = await bert.sets.items(got.id);
        expect([for (final i in items) i.label], [null, 'Hallo', null]);
        final his = (await bert.songs.getVersion(items.first.versionId!))!;
        expect((his.transpose, his.capo, his.inSet), (2, 3, true));
        expect((await bert.songs.getSong(items.first.songId!))!.title, 'Eigen');
        expect(items.last.songId, isNotNull);

        // A change arrives, and an own set that stayed is not touched by it.
        await anna.songs.updateVersion((await anna.sets.items(given))
            .first
            .versionId!, const SongVersionsCompanion(capo: Value(1)));
        await anna.sync(v.annaId);
        await bert.sync(bertId);
        expect((await bert.songs.getVersion(items.first.versionId!))!.capo, 1);
        final sets = await anna.sets.watchSetlists().first;
        expect(sets.length, move ? 1 : 2);
        if (!move) {
          final mine = sets.singleWhere((s) => s.serverId == null);
          expect(mine.id, set);
          final old = await anna.songs
              .getVersion((await anna.sets.items(set)).first.versionId!);
          expect((old!.capo, old.transpose, old.serverId), (3, 2, null));
        }
        expect((await anna.sync(v.annaId)).sent, 0);
        expect((await bert.sync(bertId)).sent, 0);
        expect(
            () => anna.sets.giveToGroup(given, group.id, move: true),
            throwsStateError);
      });
    }

    test('the group has the song already: the set plays that one', () async {
      final v = await Verein.found(z);
      final anna = v.anna;
      final group = await anna.group('A');
      final theirs = await v.song('Oh! Susanna', text: '{key: G}\n[G]Oh');
      await (anna.db.update(anna.db.songs)..where((t) => t.id.equals(theirs)))
          .write(const SongsCompanion(songKey: Value('G'), dirty: Value(true)));
      final mine = await anna.songs
          .createSong(title: 'oh susanna', bodyChordPro: '{key: C}\n[C]Oh');
      await (anna.db.update(anna.db.songs)..where((t) => t.id.equals(mine)))
          .write(const SongsCompanion(songKey: Value('C')));
      final own = (await anna.songs.getSong(mine))!;
      expect(
          (await sameSongsInGroup(anna.db, group, [own]))[mine]?.id, theirs);
      expect(await sameSongsInGroup(anna.db, await anna.group('B'), [own]),
          isEmpty);
      expect(
          await sameSongsInGroup(
              anna.db, group, [(await anna.songs.getSong(theirs))!]),
          isEmpty,
          reason: 'it is not twice itself');

      final set = await anna.sets.createSetlist(name: 'Probe');
      await anna.sets.addSong(set, mine);
      final version = (await anna.sets.items(set)).single.versionId!;
      await anna.songs.moveVersion(own, version, 2); // in D
      await anna.songs.updateVersion(
          version,
          const SongVersionsCompanion(
              capo: Value(2), bodyChordPro: Value('[D]Oh, anders')));
      await anna.sets.giveToGroup(set, group.id,
          move: true, instead: {mine: theirs});
      expect((await anna.sync(v.annaId)).waiting, 0);
      expect(await anna.notices(), isEmpty);

      final (bert, bertId) = await v.join('Bert', groups: [v.a]);
      await bert.sync(bertId);
      expect((await bert.allSongs()).length, 1);
      final got = (await bert.sets.watchSetlists().first).single;
      final item = (await bert.sets.items(got.id)).single;
      final his = (await bert.songs.getVersion(item.versionId!))!;
      expect((his.transpose, his.capo), (-5, 2), reason: 'G down to D');
      // Hers is still there and personal, with what she wrote for the set.
      expect((await anna.songs.getSong(mine))!.serverId, isNull);
      final kept = (await anna.songs.getVersion(version))!;
      expect((kept.inSet, kept.deleted, kept.bodyChordPro),
          (false, false, '[D]Oh, anders'));
    });

    test('breaks and announcements arrive, move and change', () async {
      final s = await withSet();
      final song = (await s.v.anna.sets.watchItems(s.set).first).single.id;
      final talk = await s.v.anna.sets.addBreak(s.set,
          kind: talkKind, label: 'Begrüßung', note: 'Guten Abend');
      final pause = await s.v.anna.sets
          .addBreak(s.set, kind: breakKind, label: 'Pause', seconds: 900);
      await s.v.anna.sets.reorderItems([talk, song, pause]);
      expect((await s.v.anna.sync(s.v.annaId)).waiting, 0);
      await s.bert.sync(s.bertId);
      final set = (await s.bert.sets.watchSetlists().first).single;
      Future<List<(String?, String?, String?, int?)>> his() async => [
            for (final i in await s.bert.sets.watchItems(set.id).first)
              (i.kind, i.label, i.note, i.durationSeconds),
          ];
      expect(await his(), [
        ('talk', 'Begrüßung', 'Guten Abend', null),
        (null, null, null, null),
        ('pause', 'Pause', null, 900),
      ]);
      expect((await s.bert.sync(s.bertId)).sent, 0);

      final last = (await s.bert.sets.watchItems(set.id).first).last;
      await s.bert.sets.updateItem(last.id,
          const SetlistItemsCompanion(durationSeconds: Value(1200)));
      await s.bert.sets.addBreak(set.id,
          kind: talkKind, label: 'Dank', after: last.id);
      await s.bert.sync(s.bertId);
      await s.v.anna.sync(s.v.annaId);
      final hers = await s.v.anna.sets.watchItems(s.set).first;
      expect([for (final i in hers) i.label], ['Begrüßung', null, 'Pause', 'Dank']);
      expect(hers[2].durationSeconds, 1200);
      expect(hers.where(isSetlistBreak), hasLength(3));
    });

    test('the archive is the group\'s, a pin only one\'s own', () async {
      final s = await withSet();
      final set = (await s.bert.sets.watchSetlists().first).single;
      final before = set.updatedAt;
      await s.bert.sets.setPinned(set.id, true);
      expect((await s.bert.sync(s.bertId)).sent, 0);
      await s.bert.sets.setArchived(set.id, true);
      final report = await s.bert.sync(s.bertId);
      expect((report.sent, report.waiting), (1, 0));
      await s.v.anna.sync(s.v.annaId);
      var hers = (await s.v.anna.sets.watchSetlists().first).single;
      expect((hers.archived, hers.pinned), (true, false));
      expect(before, isNotNull);

      // Taken back there while the name changes here: both arrive, the pin
      // stays.
      await s.v.anna.sets.setArchived(s.set, false);
      await s.v.anna.sync(s.v.annaId);
      await s.bert.sets.renameSetlist(set.id, 'Sommer');
      expect((await s.bert.sync(s.bertId)).conflicts, 0);
      final his = (await s.bert.sets.watchSetlists().first).single;
      expect((his.name, his.archived, his.pinned), ('Sommer', false, true));
      await s.v.anna.sync(s.v.annaId);
      hers = (await s.v.anna.sets.watchSetlists().first).single;
      expect((hers.name, hers.archived), ('Sommer', false));
    });

    test('a member cannot archive: the set stays, the wish becomes a copy',
        () async {
      final s = await withSet();
      final (eva, id) = await s.v.join('Eva', groups: [s.v.a]);
      await eva.sets.setArchived(
          (await eva.sets.watchSetlists().first).single.id, true);
      await eva.sync(id);
      final sets = await eva.sets.watchSetlists().first;
      expect(sets.singleWhere((x) => x.serverId != null).archived, isFalse);
      await s.v.anna.sync(s.v.annaId);
      expect((await s.v.anna.sets.watchSetlists().first).single.archived,
          isFalse);
    });

    test('changed by both at once: merged, or asked, never lost', () async {
      final s = await withSet();
      final two = await s.v.song('Zwei');
      final three = await s.v.song('Drei');
      await s.bert.sync(s.bertId);
      final set = (await s.bert.sets.watchSetlists().first).single;
      // Different fields.
      await s.v.anna.sets.renameSetlist(s.set, 'Neuer Name');
      await s.bert.sets.addSong(set.id, two);
      await s.v.anna.sync(s.v.annaId);
      expect((await s.bert.sync(s.bertId)).conflicts, 0);
      await s.v.anna.sync(s.v.annaId);
      for (final d in [s.v.anna, s.bert]) {
        final x = (await d.sets.watchSetlists().first).single;
        expect(x.name, 'Neuer Name');
        expect(await d.sets.watchItems(x.id).first, hasLength(2));
      }
      // The entries on both sides.
      await s.v.anna.sets.addSong(s.set, three);
      final first = (await s.bert.sets.watchItems(set.id).first).first;
      await s.bert.sets.removeItem(first.id);
      await s.v.anna.sync(s.v.annaId);
      expect((await s.bert.sync(s.bertId)).conflicts, greaterThan(0));
      expect(await s.bert.sets.watchItems(set.id).first, hasLength(1));
      await s.v.anna.sync(s.v.annaId);
      expect(await s.v.anna.sets.watchItems(s.set).first, hasLength(3));
      await s.bert.repo.resolveSetlist(set.id, {'items'});
      await s.bert.sync(s.bertId);
      expect(await s.bert.sets.watchItems(set.id).first, hasLength(3));
      expect((await s.bert.sets.watchSetlist(set.id).first)!.conflictJson, isNull);
    });

    test('a member may not change them: the change becomes an own set',
        () async {
      final s = await withSet();
      final (bert, id) = await s.v.join('Bert', groups: [s.v.a]);
      final set = (await bert.sets.watchSetlists().first).single;
      await bert.sets.renameSetlist(set.id, 'Meins');
      expect((await bert.sync(id)).ok, isTrue);
      final all = await bert.sets.watchSetlists().first;
      expect({for (final x in all) x.name: x.serverId == null},
          {'Konzert': false, 'Meins': true});
      expect(await bert.sets.watchItems(all.singleWhere((x) => x.name == 'Meins').id).first,
          hasLength(1));
      expect(await bert.notices(), ['setKeptAsCopy']);
    });

    test('deleted by one, changed by the other', () async {
      final s = await withSet();
      final set = (await s.bert.sets.watchSetlists().first).single;
      await s.bert.sets.renameSetlist(set.id, 'Pauls Fassung');
      await s.v.anna.sets.deleteSetlist(s.set);
      await s.v.anna.sync(s.v.annaId);
      await s.bert.sync(s.bertId);
      final kept = (await s.bert.sets.watchSetlists().first).single;
      expect((kept.name, kept.serverId), ('Pauls Fassung', null));
      expect(await s.bert.sets.watchItems(kept.id).first, hasLength(1));
      // The other order: the deletion gives way.
      final t = await withSet();
      final other = (await t.bert.sets.watchSetlists().first).single;
      await t.bert.sets.renameSetlist(other.id, 'Neu');
      await t.bert.sync(t.bertId);
      await t.v.anna.sets.deleteSetlist(t.set);
      await t.v.anna.sync(t.v.annaId);
      expect((await t.v.anna.sets.watchSetlists().first).single.name, 'Neu');
      expect(await t.v.anna.sets.watchItems(t.set).first, hasLength(1));
      expect(await t.v.anna.notices(), ['deletionUndone']);
    });

    test('leaving the group takes its sets; unsent work stays', () async {
      final s = await withSet();
      final set = (await s.bert.sets.watchSetlists().first).single;
      await s.v.leave(s.bert, s.bertId, s.v.a);
      await s.bert.sets.renameSetlist(set.id, 'Pauls Plan');
      await s.bert.sync(s.bertId);
      final kept = (await s.bert.sets.watchSetlists().first).single;
      expect((kept.name, kept.serverId, kept.workspaceId),
          ('Pauls Plan', null, 'local'));
      expect(await s.bert.allSongs(), isEmpty);
      expect((await s.bert.sets.watchItems(kept.id).first).single.songId, isNull);
    });
  });
}
