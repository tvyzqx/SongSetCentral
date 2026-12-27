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
