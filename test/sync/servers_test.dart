// Several servers in one app, invitations, removing (KONZEPT 4b, E5), and the
// rules for addresses.
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/sync/pocketbase_api.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/db/app_database.dart';

import 'zentrale.dart';

void main() {
  group('addresses', () {
    test('https is the rule, http only at home', () {
      final cases = {
        'chor.example.org': 'https://chor.example.org',
        ' https://Chor.Example.org/ ': 'https://chor.example.org',
        'https://a.de:8443/invite/x?y#z': 'https://a.de:8443',
        '192.168.1.20:8090': 'http://192.168.1.20:8090',
        'raspberry.local': 'http://raspberry.local',
        'http://localhost:8090': 'http://localhost:8090',
        '100.101.5.5': 'http://100.101.5.5',
        'http://chor.example.org': null,
        'http://8.8.8.8': null,
        'ftp://a.de': null,
        'javascript:alert(1)': null,
        'https://anna:geheim@a.de': null,
        'zwei worte': null,
        '': null,
      };
      for (final MapEntry(:key, :value) in cases.entries) {
        expect(normalizeServerUrl(key), value, reason: key);
      }
    });

    test('invitation links name server and token', () {
      const t = 'AbCdEfGhIjKlMnOpQrStUvWx12345678';
      expect(parseInviteLink('https://chor.example.org/invite/$t'),
          (server: 'https://chor.example.org', token: t));
      expect(
          parseInviteLink(
              'songsetcentral://invite/$t?server=http%3A%2F%2F192.168.1.5%3A8090'),
          (server: 'http://192.168.1.5:8090', token: t));
      for (final bad in [
        'songsetcentral://invite/$t',
        'songsetcentral://invite/$t?server=http%3A%2F%2Fboese.example',
        'https://chor.example.org/invite/',
        'https://chor.example.org/invite/../../x',
        'https://chor.example.org/$t',
        'hallo',
      ]) {
        expect(parseInviteLink(bad), isNull, reason: bad);
      }
    });
  });

  if (skipReason case final reason?) {
    test('servers', () {}, skip: reason);
    return;
  }

  group('two servers at once', () {
    late Zentrale one;
    late Zentrale two;
    final score = File('test/data/choral.musicxml').readAsBytesSync();

    setUp(() async {
      one = await Zentrale.start();
      two = await Zentrale.start();
    });
    tearDown(() async {
      await one.stop();
      await two.stop();
    });

    test('separate accounts and data; one fails, one is removed', () async {
      final v1 = await Verein.found(one);
      final v2 = await Verein.found(two);
      await v1.song('Vom Chor', score: score);
      await v2.song('Von der Band', score: score);
      final (bert, id1) = await v1.join('Bert', groups: [v1.a]);
      final (_, id2) = await v2.join('Bert', groups: [v2.a, v2.b], device: bert);
      final private = await bert.songs.createSong(title: 'Privat');

      Future<Map<String, String?>> songs() async => {
            for (final s in await bert.allSongs()) s.title: s.serverId,
          };
      expect(await songs(),
          {'Vom Chor': id1, 'Von der Band': id2, 'Privat': null});
      expect(bert.sessions.sessions[id1]!.token,
          isNot(bert.sessions.sessions[id2]!.token));
      expect(await bert.files.list(id1), hasLength(1));
      expect(await bert.files.list(id2), hasLength(1));

      // The first one is gone for a while: the second goes on, the content of
      // the first stays readable.
      await one.halt();
      await v2.song('Neu');
      final results = await Future.wait([bert.sync(id1), bert.sync(id2)]);
      expect(results[0].problem, SyncProblem.offline);
      expect(results[1].ok, isTrue);
      expect((await songs()).keys, containsAll(['Vom Chor', 'Neu']));
      expect((await bert.repo.server(id1))!.lastError, 'offline');
      expect((await bert.repo.server(id2))!.lastError, isNull);

      // Unsent work for the first one is named before it is removed.
      final own = (await bert.allSongs()).singleWhere((s) => s.serverId == id2 && s.title == 'Neu');
      await bert.songs.createVersion(
          songId: own.id,
          name: 'Noch nicht gesendet',
          workspaceId: own.organizationId == null
              ? null
              : (await (bert.db.select(bert.db.workspaces)
                        ..where((t) => t.serverId.equals(id2)))
                      .get())
                  .first
                  .id);
      expect(await bert.repo.unsent(id2), ['Noch nicht gesendet']);
      expect(await bert.repo.unsent(id1), isEmpty);

      await bert.repo.remove(id2);
      expect(await songs(), {'Vom Chor': id1, 'Privat': null});
      expect(await bert.files.list(id2), isEmpty);
      expect(await bert.files.list(id1), hasLength(1));
      expect(bert.sessions.sessions.keys, [id1]);
      expect(await bert.allVersions(), isEmpty);
      for (final t in ['workspaces', 'organizations', 'song_shares', 'setlists', 'song_attachments']) {
        final n = await bert.db.customSelect(
            "SELECT COUNT(*) AS n FROM $t WHERE server_id = '$id2'").getSingle();
        expect(n.data['n'], 0, reason: t);
      }
      expect((await bert.songs.getSong(private))!.title, 'Privat');
      await one.resume();
      expect((await bert.sync(id1)).ok, isTrue);
    });

    test('a server made from a backup of the other does not mix with it',
        () async {
      final v1 = await Verein.found(one);
      final song = await v1.song('Gleiche Nummer', score: score);
      final anna = v1.anna.sessions.sessions[v1.annaId]!;
      await one.halt();
      await two.halt();
      for (final f in ['data.db', 'data.db-wal', 'data.db-shm']) {
        final from = File('${one.dir.path}/pb_data/$f');
        final to = File('${two.dir.path}/pb_data/$f');
        if (to.existsSync()) to.deleteSync();
        if (from.existsSync()) from.copySync(to.path);
      }
      await Process.run('cp', [
        '-r', '${one.dir.path}/pb_data/storage', '${two.dir.path}/pb_data/', //
      ]);
      await one.resume();
      await two.resume();
      final d = Device();
      final a = await d.signIn(one, anna.email);
      final b = await d.signIn(two, anna.email);
      expect((await d.sync(a)).ok, isTrue);
      expect((await d.sync(b)).ok, isTrue);
      final rows = await d.allSongs();
      expect(rows, hasLength(2));
      expect({for (final s in rows) s.remoteId}, {song});
      expect({for (final s in rows) s.id}, hasLength(2));
      // A change goes to the server it belongs to.
      final onB = rows.singleWhere((s) => s.serverId == b);
      await d.songs.updateSong(onB.id, const SongsCompanion(title: Value('Nur auf 2')));
      await d.sync(a);
      await d.sync(b);
      expect((await one.admin('GET', '/api/collections/songs/records/$song'))['title'],
          'Gleiche Nummer');
      expect((await two.admin('GET', '/api/collections/songs/records/$song'))['title'],
          'Nur auf 2');
      await d.repo.remove(b);
      expect((await d.allSongs()).single.serverId, a);
    });

    test('another account on the same server starts from nothing', () async {
      final v = await Verein.found(one);
      await v.song('Nur A');
      final (d, id) = await v.join('Bert', groups: [v.a]);
      expect(await d.allSongs(), hasLength(1));
      final (_, again) = await v.join('Berta', device: d);
      expect(again, id);
      expect(await d.allSongs(), isEmpty);
      expect((await d.repo.servers()).single.userName, contains('Berta'));
    });
  });

  group('invitations', () {
    late Zentrale z;
    setUp(() async => z = await Zentrale.start(inviteOnly: true, env: {
          'SSC_IMPRINT_URL': 'https://example.org/impressum',
        }));
    tearDown(() => z.stop());

    test('founding, inviting by link, joining the group', () async {
      final guest = PocketBaseApi(z.url, appVersion: '1.0.0');
      final info = await guest.info();
      expect(info.inviteOnly, isTrue);
      expect(info.imprint, Uri.parse('https://example.org/impressum'));
      expect(info.privacy, isNull);
      await expectLater(
        guest.signUp(
            email: 'fremd@example.test',
            password: 'passwort-123',
            firstName: 'F',
            lastName: 'F'),
        throwsA(isA<ServerException>()
            .having((e) => e.code, 'code', 'invitation_required')),
      );
      final r = await Process.run(
          (await Process.run('$serverDir/tool/server/fetch-pocketbase.sh',
                  ['0.42.3']))
              .stdout
              .toString()
              .trim(),
          [
            'founder-invite', 'Kirchenchor', '--dir=${z.dir.path}/pb_data', //
            '--hooksDir=$serverDir/server/pb_hooks', '--hooksWatch=false',
            '--migrationsDir=$serverDir/server/pb_migrations',
          ],
          environment: {'SSC_INVITE_KEY': 'test-key'});
      final token = RegExp('"token":"([A-Za-z0-9]+)"')
          .firstMatch(r.stdout as String)!
          .group(1)!;
      final preview = await guest.invitePreview(token);
      expect((preview.organization, preview.founds, preview.valid),
          ('Kirchenchor', true, true));

      final anna = Device();
      final id = await anna.signUp(z, 'Anna', invite: token);
      final api = await anna.api(id);
      await api.redeemInvite(token);
      await anna.sync(id);
      final org = await anna.org();
      expect((org.name, org.myRole), ('Kirchenchor', 'admin'));
      await api.create('bands', {
        'name': 'Alt',
        'kind': 'choir',
        'organization': org.remoteId,
      });
      await anna.sync(id);
      final group = await anna.group('Alt');
      final invite = await api.createInvite(
          organization: org.remoteId!, group: group.remoteId);
      final link = parseInviteLink(invite.url.replaceFirst(
          RegExp('^http://127.0.0.1:[0-9]+'), z.url))!;
      final p = await guest.invitePreview(link.token);
      expect((p.organization, p.group, p.founds), ('Kirchenchor', 'Alt', false));

      final bert = Device();
      final bertId = await bert.signUp(z, 'Bert', invite: link.token);
      await (await bert.api(bertId)).redeemInvite(link.token);
      await bert.sync(bertId);
      expect((await bert.group('Alt')).myRole, 'member');
      expect(
          await (bert.db.select(bert.db.workspaceMembers)).get(), hasLength(2));
      // For one day and one person.
      final one = await api.createInvite(
          organization: org.remoteId!,
          group: group.remoteId,
          days: 1,
          maxUses: 1);
      expect(one.expires!.difference(DateTime.now()).inHours, inInclusiveRange(22, 25));
      final once = parseInviteLink(one.url.replaceFirst(
          RegExp('^http://127.0.0.1:[0-9]+'), z.url))!;
      final cara = Device();
      final caraId = await cara.signUp(z, 'Cara', invite: once.token);
      await (await cara.api(caraId)).redeemInvite(once.token);
      expect((await guest.invitePreview(once.token)).state, 'used');
      // Members invite nobody.
      await expectLater(
        (await bert.api(bertId))
            .createInvite(organization: org.remoteId!, group: group.remoteId),
        throwsA(isA<ServerException>()),
      );
      await expectLater(guest.invitePreview('A' * 32),
          throwsA(isA<ServerException>()));
    });
  });

  test('another web server is recognised as none of ours', () async {
    final s = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    s.listen((r) => r.response
      ..write('<html>Willkommen</html>')
      ..close());
    final api = PocketBaseApi('http://127.0.0.1:${s.port}', appVersion: '1.0.0');
    await expectLater(
      api.info(),
      throwsA(isA<ServerException>()
          .having((e) => e.problem, 'problem', SyncProblem.notAServer)),
    );
    await s.close();
    await expectLater(
      api.info(),
      throwsA(isA<ServerException>()
          .having((e) => e.problem, 'problem', SyncProblem.offline)),
    );
  });
}
