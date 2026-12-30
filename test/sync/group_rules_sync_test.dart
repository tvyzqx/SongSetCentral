// The switches of groups and organizations with a real server.
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/features/groups/data/group_rules.dart';

import 'zentrale.dart';

void main() {
  if (skipReason case final reason?) {
    test('sync', () {}, skip: reason);
    return;
  }
  late Zentrale z;
  setUpAll(() async => z = await Zentrale.start());
  tearDownAll(() => z.stop());

  test('what the lead decides reaches the others', () async {
    final v = await Verein.found(z);
    final (bert, id) = await v.join('Bert', groups: [v.a, v.b]);
    expect(copiesAllowed(await bert.group('A')), isTrue);
    expect(copiesAllowed(await bert.group('B')), isFalse);
    expect(asksRights(await bert.group('B')), isTrue);
    expect((await bert.group('A')).leaveCopies, '');
    final api = await v.anna.api(v.annaId);
    await api.update('bands', v.a, {'leave_copies': 'no', 'share_notice': 'yes'});
    await bert.sync(id);
    expect(copiesAllowed(await bert.group('A')), isFalse);
    expect(asksRights(await bert.group('A')), isTrue);
    // Not his to decide.
    await expectLater((await bert.api(id)).update('bands', v.a, {'leave_copies': 'yes'}),
        throwsA(isA<ServerException>()));
  });

  test('copies: the server first, then the organization, then the group',
      () async {
    final v = await Verein.found(z);
    await v.song('Frei', groups: ['A']);
    await v.song('Zu', groups: ['B']);
    final (bert, id) = await v.join('Bert', groups: [v.a, v.b]);
    Future<List<String>> free() async {
      await bert.sync(id);
      final plan = await bert.repo.planCopies([
        for (final s in await bert.allSongs())
          if (s.serverId != null) s.id,
      ]);
      expect(plan.free.length + plan.refused.length, 2);
      return [for (final s in plan.free) s.title];
    }

    final config = await (await bert.api(id)).call('GET', '/api/ssc/config');
    expect(await free(), ['Frei']);
    if (config['copies'] == null) {
      // A server before 0.1.15: only the groups decide.
      expect((await bert.org()).copies, isNull);
      return;
    }
    expect((await bert.org()).copies, 'groups');
    final anna = await v.anna.api(v.annaId);
    await anna.update('organizations', v.orgId, {'copies': 'yes'});
    expect(await free(), unorderedEquals(['Frei', 'Zu']));
    await z.admin('POST', '/api/ssc/operator/copies', {'mode': 'off'});
    expect(await free(), isEmpty);
    // Not even for those who may change the songs.
    await v.anna.sync(v.annaId);
    final hers = await v.anna.allSongs();
    expect(
        (await v.anna.repo.planCopies([for (final s in hers) s.id])).free,
        isEmpty);
    await z.admin('POST', '/api/ssc/operator/copies', {'mode': 'organizations'});
    await anna.update('organizations', v.orgId, {'copies': ''});
    expect(await free(), ['Frei']);
  });

  test('a song of the same name is found and joined, not doubled', () async {
    final v = await Verein.found(z);
    await v.song('Abendlied');
    await v.song('Morgenlied');
    final (bert, id) = await v.join('Bert', groups: [v.a]);
    final own = await bert.songs
        .createSong(title: 'Abendlied!', bodyChordPro: '[G]Meins');
    await bert.sync(id);
    final theirs = [
      for (final s in await bert.allSongs())
        if (s.serverId != null) s,
    ];
    final plan = await bert.repo.planCopies([for (final s in theirs) s.id]);
    expect([for (final s in plan.free) s.title], ['Morgenlied']);
    expect([for (final (s, mine) in plan.same) (s.title, mine.id)],
        [('Abendlied', own)]);
    await bert.repo.joinEdition(own, plan.same.single.$1.id);
    await bert.sync(id);
    // Nothing is overwritten, on neither side.
    expect((await bert.songs.getSong(own))!.bodyChordPro, '[G]Meins');
    expect((await bert.songs.getSong(plan.same.single.$1.id))!.bodyChordPro,
        contains('Hallo'));
    final again = await bert.repo.planCopies([for (final s in theirs) s.id]);
    expect([for (final s in again.here) s.title], ['Abendlied']);
    expect(await bert.allSongs(), hasLength(3));
  });

  test('private libraries: allowed by an organization, started, ending, deleted',
      () async {
    final v = await Verein.found(z);
    final (bert, id) = await v.join('Bert', groups: [v.a]);
    expect((await bert.org()).privateLibraries, isFalse);
    final api = await bert.api(id);
    final off = (await api.privateLibrary())!;
    expect((off.mode, off.allowed, off.active), ('off', false, false));
    await expectLater(api.startPrivateLibrary(), throwsA(isA<ServerException>()));

    await z.admin('POST', '/api/ssc/operator/private-libraries',
        {'mode': 'organizations'});
    final anna = await v.anna.api(v.annaId);
    await anna.update('organizations', v.orgId, {'private_libraries': true});
    final mine = await api.startPrivateLibrary();
    expect((mine.active, mine.until, mine.limitBytes), (true, null, 1 << 30));
    await bert.sync(id);
    final own = (await bert.db.select(bert.db.organizations).get())
        .singleWhere((o) => o.personal);
    expect((own.remoteId, own.privateUntil), (mine.organization, null));

    await anna.update('organizations', v.orgId, {'private_libraries': false});
    final days = (await api.privateLibrary())!.until!.difference(DateTime.now()).inDays;
    expect(days, inInclusiveRange(28, 30));
    await bert.sync(id);
    expect(
        (await bert.db.select(bert.db.organizations).get())
            .singleWhere((o) => o.personal)
            .privateUntil,
        isNotNull);
    await api.deletePrivateLibrary();
    expect((await api.privateLibrary())!.active, isFalse);
    await bert.sync(id);
    expect(
        (await bert.db.select(bert.db.organizations).get())
            .where((o) => o.personal),
        isEmpty);
  });
}
