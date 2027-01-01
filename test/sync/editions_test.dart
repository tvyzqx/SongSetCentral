@Timeout(Duration(minutes: 2))
library;

// The person's own song and its edition in a group: nothing is lost, nothing
// has to be kept up twice, and nobody else overwrites the own one.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/sync/editions_sync.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/leave_group.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/songs/data/editions.dart';
import 'package:songsetcentral/features/songs/data/library_merge.dart';

import 'zentrale.dart';

void main() {
  group('field by field', () {
    Together run(
      Map<String, Object?> mine,
      Map<String, Object?> theirs, {
      Map<String, Object?> base = const {'t': 'a'},
      Set<String> byMe = const {},
      bool apply = true,
    }) => keepTogether(
      mine: mine,
      theirs: theirs,
      base: base,
      byMe: byMe,
      apply: apply,
    );

    test('what I change counts for both', () {
      final r = run({'t': 'b'}, {'t': 'a'});
      expect(
        [r.theirs, r.base, r.news],
        [
          {'t': 'b'},
          {'t': 'b'},
          isEmpty,
        ],
      );
    });
    test('unless kept apart; then it waits and is no news', () {
      final r = run({'t': 'b'}, {'t': 'a'}, apply: false);
      expect(
        [r.theirs, r.base, r.news],
        [
          {'t': 'a'},
          {'t': 'a'},
          isEmpty,
        ],
      );
    });
    test('what I change in the group comes back to mine', () {
      final r = run({'t': 'a'}, {'t': 'b'}, byMe: {'t'});
      expect(
        [r.mine, r.base, r.news],
        [
          {'t': 'b'},
          {'t': 'b'},
          isEmpty,
        ],
      );
    });
    test('what others change is only offered', () {
      final r = run({'t': 'a'}, {'t': 'b'});
      expect(
        [r.mine, r.base, r.news],
        [
          {'t': 'a'},
          {'t': 'a'},
          {'t': 'b'},
        ],
      );
    });
    test('both changed: nothing is overwritten', () {
      final r = run({'t': 'b'}, {'t': 'c'});
      expect(
        [r.mine, r.theirs, r.news],
        [
          {'t': 'b'},
          {'t': 'c'},
          {'t': 'c'},
        ],
      );
    });
    test('different on purpose stays different', () {
      final r = run({'t': 'b'}, {'t': 'c'}, base: const {});
      expect(
        [r.mine, r.theirs, r.base, r.news],
        [
          {'t': 'b'},
          {'t': 'c'},
          isEmpty,
          isEmpty,
        ],
      );
    });
  });

  if (skipReason case final reason?) {
    test('sync', () {}, skip: reason);
    return;
  }
  group('with a server', () {
    late Zentrale z;
    late Verein v;
    late Device anna, tablet, bert;
    late String id, tabletId, bertId;
    setUp(() async {
      z = await Zentrale.start();
      await z.admin('POST', '/api/ssc/operator/private-libraries', {
        'mode': 'on',
      });
      v = await Verein.found(z);
      anna = v.anna;
      id = v.annaId;
      (bert, bertId) = await v.join(
        'Bert',
        groups: [v.a],
        orgRole: 'librarian',
      );
      final mail = (await anna.repo.server(id))!.userEmail!;
      tablet = Device();
      tabletId = await tablet.signIn(z, mail);
      await (await anna.api(id)).startPrivateLibrary();
      await anna.repo.useLibrary(id, on: true);
      await anna.songs.createSong(title: 'Lied', bodyChordPro: '[C]Eins');
      await anna.sync(id);
    });
    tearDown(() => z.stop());

    Future<Organization> verein(Device d) async =>
        (await d.db.select(d.db.organizations).get()).singleWhere(
          (o) => !o.personal,
        );
    Future<Song> own(Device d) async =>
        (await d.allSongs()).singleWhere((s) => s.inLibrary && !s.deleted);
    Future<Song> given(Device d) async => (await d.allSongs()).singleWhere(
      (s) => s.serverId != null && !s.inLibrary && !s.deleted,
    );
    Future<void> write(Device d, Song s, String text) =>
        d.songs.updateSong(s.id, textPatch(text));
    Future<void> all() async {
      for (final (d, i) in [
        (anna, id),
        (bert, bertId),
        (tablet, tabletId),
        (anna, id),
      ]) {
        final r = await d.sync(i);
        expect((r.ok, r.conflicts, r.waiting), (true, 0, 0), reason: '$r');
      }
    }

    Future<void> give() async {
      await anna.repo.giveSong(
        (await own(anna)).id,
        organization: await verein(anna),
        groups: [await anna.group('A')],
        allGroups: false,
      );
      await all();
    }

    /// What others changed, as the page shows it.
    Future<Set<String>> news(Device d) async {
      final (o, e, s) = (await editionsHere(d.db)).single;
      return keepTogether(
        mine: editionFields(o),
        theirs: editionFields(s),
        base: editionBase(o, e),
        byMe: changedHere(s),
        apply: false,
      ).news.keys.toSet();
    }

    test('given to a group: both are there, bundled on every device', () async {
      await give();
      expect((await given(bert)).bodyChordPro, '[C]Eins');
      expect(await bert.allSongs(), hasLength(1));
      for (final d in [anna, tablet]) {
        expect(await d.allSongs(), hasLength(2));
        final (o, e, s) = (await editionsHere(d.db)).single;
        expect(
          (o.id, s.id, e.together),
          ((await own(d)).id, (await given(d)).id, true),
        );
      }
      // Giving it to another group is no third edition.
      await anna.repo.giveSong(
        (await own(anna)).id,
        organization: await verein(anna),
        groups: [await anna.group('B')],
        allGroups: false,
      );
      expect(await anna.allSongs(), hasLength(2));
      expect(await anna.repo.sharesOf(await given(anna)), hasLength(2));
    });

    test(
      'my changes count for both, from either and from either device',
      () async {
        await give();
        await write(anna, await own(anna), '[C]Zwei');
        await all();
        expect((await given(bert)).bodyChordPro, '[C]Zwei');
        await write(anna, await given(anna), '[C]Drei');
        await all();
        for (final d in [anna, tablet]) {
          expect((await own(d)).bodyChordPro, '[C]Drei');
          expect(await news(d), isEmpty);
        }
        await write(tablet, await own(tablet), '[C]Vier');
        await tablet.sync(tabletId);
        await all();
        expect((await given(bert)).bodyChordPro, '[C]Vier');
        expect((await own(anna)).bodyChordPro, '[C]Vier');
        // Settled: no device goes on sending.
        for (final (d, i) in [(anna, id), (tablet, tabletId), (anna, id)]) {
          expect((await d.sync(i)).sent, 0);
        }
      },
    );

    test('what others change is offered, taken or left', () async {
      await give();
      await write(bert, await given(bert), '[C]Von Bert');
      await bert.sync(bertId);
      await all();
      expect((await own(anna)).bodyChordPro, '[C]Eins');
      expect(await news(anna), {'chordpro'});
      // Meanwhile another field still goes to both.
      await anna.songs.updateSong(
        (await own(anna)).id,
        const SongsCompanion(bpm: Value(99)),
      );
      await all();
      expect((await given(bert)).bpm, 99);
      expect((await given(bert)).bodyChordPro, '[C]Von Bert');

      final (o, e, _) = (await editionsHere(anna.db)).single;
      await settleEdition(anna.db, o.id, e, take: true);
      await all();
      expect((await own(anna)).bodyChordPro, '[C]Von Bert');
      expect((await own(tablet)).bodyChordPro, '[C]Von Bert');
      expect(await news(anna), isEmpty);

      await write(bert, await given(bert), '[C]Anders');
      await bert.sync(bertId);
      await all();
      await settleEdition(anna.db, o.id, e, take: false);
      expect(await news(anna), isEmpty);
      await write(anna, await own(anna), '[C]Meins');
      await all();
      expect((await given(bert)).bodyChordPro, '[C]Anders');
      expect((await own(anna)).bodyChordPro, '[C]Meins');
    });

    test('kept apart, and no longer bundled', () async {
      await give();
      final (o, e, _) = (await editionsHere(anna.db)).single;
      await anna.repo.setEdition(o.id, e, together: false);
      await write(anna, await own(anna), '[C]Nur ich');
      await all();
      expect((await given(bert)).bodyChordPro, '[C]Eins');
      expect((await editionsHere(tablet.db)).single.$2.together, isFalse);
      await anna.repo.setEdition(o.id, e);
      await all();
      expect(await editionsHere(tablet.db), isEmpty);
      expect(await tablet.allSongs(), hasLength(2));
    });

    test('without a private library the own song stays, too', () async {
      final (carla, carlaId) =
          await v.join('Carla', groups: [v.a], role: 'admin');
      final mine = await carla.songs
          .createSong(title: 'Carlas Lied', bodyChordPro: '[C]Eins');
      final set = await carla.sets.createSetlist(name: 'Abend');
      await carla.sets.addSong(set, mine);
      final version = (await carla.sets.items(set)).single.versionId!;
      await carla.songs.updateVersion(
          version,
          const SongVersionsCompanion(
              bodyChordPro: Value('[D]Nur heute'), capo: Value(3)));
      final a = await carla.group('A');
      final given = await carla.repo.giveSong(mine,
          organization: await verein(carla), groups: [a], allGroups: false);
      expect((await carla.songs.getSong(mine))!.serverId, isNull);
      // The group's set plays the group's edition, as it was changed for it.
      await carla.sets
          .giveToGroup(set, a.id, move: true, instead: {mine: given});
      expect((await carla.sync(carlaId)).ok, isTrue);
      await bert.sync(bertId);
      final there = (await bert.db.select(bert.db.setlists).get()).single;
      final item = (await bert.sets.items(there.id)).single;
      final played = (await bert.songs.getVersion(item.versionId!))!;
      expect([played.bodyChordPro, played.capo], ['[D]Nur heute', 3]);
      // Kept together all the same.
      await write(carla, (await carla.songs.getSong(mine))!, '[C]Zwei');
      await carla.sync(carlaId);
      await bert.sync(bertId);
      expect((await bert.songs.getSong(item.songId!))!.bodyChordPro, '[C]Zwei');
      // The group deletes it: the own one is still there.
      await bert.songs.deleteSong(item.songId!);
      await bert.sync(bertId);
      await carla.sync(carlaId);
      expect([
        for (final s in await carla.allSongs())
          if (!s.deleted) s.id,
      ], [mine]);
    });

    test('an own copy of a song of the group is bundled, and only one',
        () async {
      final song = await v.song('Vom Verein', text: '[C]Eins');
      await bert.sync(bertId);
      final there = (await bert.allSongs()).single;
      // Bert is a librarian; Carla, a plain member, as the group says.
      final (carla, carlaId) = await v.join('Carla', groups: [v.a]);
      final hers = (await carla.allSongs()).single.id;
      expect(await bert.repo.mayTakeCopy(there.id), isTrue);
      expect(await carla.repo.mayTakeCopy(hers), isTrue);
      final api = await anna.api(id);
      await api.update('bands', v.a, {'leave_copies': 'no'});
      await carla.sync(carlaId);
      expect(await carla.repo.mayTakeCopy(hers), isFalse);
      expect(await bert.repo.mayTakeCopy(there.id), isTrue);
      final copy = await bert.repo.takeCopy(there.id);
      expect(await bert.repo.mayTakeCopy(there.id), isFalse);
      expect(await bert.repo.mayTakeCopy(copy), isFalse);
      expect(await bert.repo.takeCopy(there.id), copy);
      expect(await bert.allSongs(), hasLength(2));
      final (own, e, s) = (await editionsHere(bert.db)).single;
      expect([own.id, s.id, e.together], [copy, there.id, true]);
      expect((await bert.sync(bertId)).sent, 0);
      await write(anna, (await anna.songs.getSong(song))!, '[C]Zwei');
      await anna.sync(id);
      await bert.sync(bertId);
      expect((await bert.songs.getSong(copy))!.bodyChordPro, '[C]Eins');
      expect(await news(bert), {'chordpro'});
      final plan = await GroupLeaver(bert.db, bert.files, bert.songs)
          .plan(await bert.group('A'));
      expect(plan.going, isEmpty);
    });

    test(
      'without the right to change it the own one is changed alone',
      () async {
        // Bert's own song, given by Anna's group to him as a plain member.
        final (carla, carlaId) = await v.join('Carla', groups: [v.a]);
        await give();
        await carla.sync(carlaId);
        await (await carla.api(carlaId)).startPrivateLibrary();
        await carla.repo.useLibrary(carlaId, on: true);
        final mine = await carla.songs.createSong(
          title: 'Lied',
          bodyChordPro: '[C]Eins',
        );
        await carla.sync(carlaId);
        await carla.repo.joinEdition(mine, (await given(carla)).id);
        await write(carla, await own(carla), '[C]Carla');
        final r = await carla.sync(carlaId);
        expect((r.ok, r.waiting), (true, 0));
        expect((await given(carla)).bodyChordPro, '[C]Eins');
        expect((await own(carla)).bodyChordPro, '[C]Carla');
        expect(await carla.notices(), isEmpty);
      },
    );

    test('the group or the library goes: the own song is there once', () async {
      await give();
      // Withdrawn from every group and deleted by somebody else.
      await bert.songs.deleteSong((await given(bert)).id);
      await bert.sync(bertId);
      await all();
      expect(
        [for (final s in await anna.allSongs()) (s.title, s.inLibrary)],
        [('Lied', true)],
      );
      await give();
      final a = await anna.group('A');
      final plan = await GroupLeaver(anna.db, anna.files, anna.songs).plan(a);
      expect(plan.going, isEmpty);

      // Without the library both still belong together.
      final local = LocalGroupRepository(anna.db);
      await local.add(await local.create('Band'), LocalKind.song,
          [(await editionsHere(anna.db)).single.$1.id]);
      await (await anna.api(id)).deletePrivateLibrary();
      await anna.sync(id);
      final (o, _, _) = (await editionsHere(anna.db)).single;
      expect((await local.watchItems().first).single.itemId, o.id);
      expect((o.serverId, o.inLibrary), (null, false));
      await write(anna, o, '[C]Danach');
      await anna.sync(id);
      await bert.sync(bertId);
      expect((await given(bert)).bodyChordPro, '[C]Danach');
    });

    test('a device with the same songs: merged, nothing lost', () async {
      await tablet.sync(tabletId);
      final here = await tablet.songs.createSong(
        title: 'Lied',
        bodyChordPro: '[C]Vom Tablet',
      );
      final set = await tablet.sets.createSetlist(name: 'Abend');
      await tablet.sets.addSong(set, here);
      await tablet.songs.createSong(title: 'Anderes');
      final twice = await songsInBoth(tablet.db, tabletId);
      expect([for (final (a, b) in twice) (a.id, b.inLibrary)], [(here, true)]);
      await mergeIntoLibrary(
        tablet.db,
        tablet.songs,
        here: twice.single.$1,
        there: twice.single.$2,
        versionName: 'Von hier',
      );
      await tablet.repo.useLibrary(tabletId, on: true);
      await tablet.sync(tabletId);
      await all();
      for (final d in [tablet, anna]) {
        final songs = [
          for (final s in await d.allSongs())
            if (!s.deleted) s,
        ];
        expect({for (final s in songs) s.title}, {'Lied', 'Anderes'});
        expect(songs, hasLength(2));
        final lied = songs.singleWhere((s) => s.title == 'Lied');
        expect(lied.bodyChordPro, '[C]Eins');
        expect(
          (await d.songs.getVersions(
            lied.id,
          )).singleWhere((x) => x.name == 'Von hier').bodyChordPro,
          '[C]Vom Tablet',
        );
        final s = (await d.db.select(d.db.setlists).get()).single;
        expect((await d.sets.items(s.id)).single.songId, lied.id);
      }
    });

    test('the list of editions survives being written and read', () {
      const e = Edition(
        server: 'https://a.example',
        song: 'x',
        together: false,
      );
      final back = Edition.parse(Edition.write([e])).single;
      expect((back.key, back.together), (e.key, false));
      expect(Edition.parse('kaputt'), isEmpty);
    });
  });
}
