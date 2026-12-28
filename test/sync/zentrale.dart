import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:http/http.dart' as http;
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/sync/pocketbase_api.dart';
import 'package:songsetcentral/core/sync/server_repository.dart';
import 'package:songsetcentral/core/sync/session_store.dart';
import 'package:songsetcentral/core/sync/sync_engine.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';

/// The server repository; the sync tests run against the real thing.
final serverDir = Platform.environment['SSC_SERVER_DIR'] ??
    '/opt/songsetcentral-server';

/// Why the sync tests are skipped, or null.
String? get skipReason => File('$serverDir/Makefile').existsSync()
    ? null
    : 'needs the server repository (SSC_SERVER_DIR)';

/// A throw-away server on 127.0.0.1.
class Zentrale {
  Zentrale._(this._process, this.dir, this.port);

  Process _process;
  final Directory dir;
  final int port;

  String get url => 'http://127.0.0.1:$port';

  static Future<String> _binary() async {
    final makefile = File('$serverDir/Makefile').readAsStringSync();
    final version = RegExp(r'^PB_VERSION\s*\?=\s*(\S+)', multiLine: true)
        .firstMatch(makefile)!
        .group(1)!;
    final r = await Process.run(
        '$serverDir/tool/server/fetch-pocketbase.sh', [version]);
    if (r.exitCode != 0) throw StateError('${r.stderr}');
    return (r.stdout as String).trim();
  }

  static Future<Process> _start(Directory dir, int port,
      {bool inviteOnly = false, Map<String, String> env = const {}}) async {
    final p = await Process.start(
      await _binary(),
      [
        'serve',
        '--http=127.0.0.1:$port',
        '--dir=${dir.path}/pb_data',
        '--hooksDir=$serverDir/server/pb_hooks',
        '--hooksWatch=false',
        '--migrationsDir=$serverDir/server/pb_migrations',
      ],
      environment: {
        'SSC_KEY_DIR': '${dir.path}/keys',
        'SSC_REGISTRATION': inviteOnly ? 'invite_only' : 'open',
        'SSC_INVITE_KEY': 'test-key',
        ...env,
      },
    );
    final log = StringBuffer();
    p.stdout.transform(utf8.decoder).listen(log.write);
    p.stderr.transform(utf8.decoder).listen(log.write);
    for (var i = 0; i < 200; i++) {
      try {
        final r = await http.get(Uri.parse('http://127.0.0.1:$port/api/health'));
        if (r.statusCode == 200) return p;
      } catch (_) {
        // Not up yet.
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    p.kill();
    throw StateError('server did not start: $log');
  }

  static Future<Zentrale> start(
      {bool inviteOnly = false, Map<String, String> env = const {}}) async {
    final dir = Directory.systemTemp.createTempSync('ssc_zentrale');
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = socket.port;
    await socket.close();
    // The rate limits would slow the tests down.
    final z = Zentrale._(
        await _start(dir, port, inviteOnly: inviteOnly, env: env), dir, port);
    await z._noLimits();
    return z;
  }

  Future<void> _noLimits() async {
    final r = await Process.run(await _binary(), [
      'superuser', 'upsert', 'root@example.test', 'superuser-password', //
      '--dir=${dir.path}/pb_data',
      '--migrationsDir=$serverDir/server/pb_migrations',
      '--hooksDir=$serverDir/server/pb_hooks',
      '--hooksWatch=false',
    ], environment: {
      'SSC_INVITE_KEY': 'test-key',
    });
    if (r.exitCode != 0) throw StateError('${r.stdout}${r.stderr}');
    await admin('PATCH', '/api/settings', {
      'rateLimits': {'enabled': false},
    });
  }

  String? _token;

  /// A request of the operator, past all rules.
  Future<Map<String, dynamic>> admin(String method, String path,
      [Map<String, Object?>? body]) async {
    _token ??= (jsonDecode((await http.post(
      Uri.parse('$url/api/collections/_superusers/auth-with-password'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'identity': 'root@example.test',
        'password': 'superuser-password',
      }),
    ))
        .body) as Map)['token'] as String;
    final request = http.Request(method, Uri.parse('$url$path'))
      ..headers['authorization'] = _token!
      ..headers['content-type'] = 'application/json';
    if (body != null) request.body = jsonEncode(body);
    final r = await http.Response.fromStream(await request.send());
    if (r.statusCode >= 300) throw StateError('${r.statusCode} ${r.body}');
    return r.body.isEmpty
        ? {}
        : (jsonDecode(r.body) as Map).cast<String, dynamic>();
  }

  Future<void> halt() async {
    _token = null;
    _process.kill();
    await _process.exitCode;
  }

  Future<void> resume({Map<String, String> env = const {}}) async =>
      _process = await _start(dir, port, env: env);

  Future<void> stop() async {
    await halt();
    dir.deleteSync(recursive: true);
  }
}

/// A person on one device: own database, own files.
class Device {
  Device({this.version = '1.0.0', http.Client Function()? client})
      : _client = client {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  }

  final String version;
  final http.Client Function()? _client;
  final db = AppDatabase(NativeDatabase.memory());
  final files = MemoryFileStore();
  final sessions = MemorySessionStore();
  late final songs = SongRepository(db, files: files);
  late final sets = SetlistRepository(db);
  late final repo = ServerRepository(db, files, sessions, songs);
  final Map<String, PocketBaseApi> apis = {};

  Future<PocketBaseApi> api(String serverId) async {
    final server = (await repo.server(serverId))!;
    return apis[serverId] = PocketBaseApi(
      server.url,
      appVersion: version,
      session: await sessions.read(serverId),
      client: _client?.call(),
    );
  }

  static int _n = 0;

  /// Creates an account and adds the server.
  Future<String> signUp(Zentrale z, String name,
      {String? invite, String? email}) async {
    final api = PocketBaseApi(z.url, appVersion: version);
    final s = await api.signUp(
      email: email ?? '${name.toLowerCase()}${++_n}@example.test',
      password: 'passwort-123',
      firstName: name,
      lastName: 'Test',
      invite: invite,
    );
    return repo.signedIn(z.url, s);
  }

  /// Signs in with an account of another device.
  Future<String> signIn(Zentrale z, String email) async {
    final api = PocketBaseApi(z.url, appVersion: version);
    return repo.signedIn(z.url, await api.signIn(email, 'passwort-123'));
  }

  Future<SyncReport> sync(String serverId) async =>
      SyncEngine(db, files, await api(serverId), serverId).run();

  Future<List<Song>> allSongs() => db.select(db.songs).get();
  Future<List<SongVersion>> allVersions() => db.select(db.songVersions).get();
  Future<List<String>> notices() async => [
        for (final n in await repo.watchNotices().first)
          n.type.replaceFirst('sync.', ''),
      ];

  Future<Workspace> group(String name) async =>
      (await (db.select(db.workspaces)..where((t) => t.name.equals(name)))
          .getSingle());
  Future<Organization> org() => (db.select(db.organizations)
        ..where((t) => t.personal.equals(false)))
      .getSingle();

  Future<void> close() => db.close();
}

/// An organization with the groups A and B: Anna administers it, Bert is in A
/// (and more where a test says so).
class Verein {
  Verein(this.z, this.anna, this.annaId, this.orgId, this.a, this.b);

  final Zentrale z;
  final Device anna;
  final String annaId;
  final String orgId;
  final String a;
  final String b;

  static Future<Verein> found(Zentrale z,
      {String kindA = 'band', String kindB = 'orchestra'}) async {
    final anna = Device();
    final id = await anna.signUp(z, 'Anna');
    final api = await anna.api(id);
    final org = await api.create('organizations', {'name': 'Verein'});
    Future<String> group(String name, String kind) async =>
        (await api.create('bands', {
          'name': name,
          'kind': kind,
          'organization': org['id'],
        }))['id']! as String;
    final a = await group('A', kindA);
    final b = await group('B', kindB);
    final v = Verein(z, anna, id, org['id']! as String, a, b);
    await v.anna.sync(id);
    return v;
  }

  /// A new person in [groups], with [role] there and [orgRole].
  Future<(Device, String)> join(
    String name, {
    List<String> groups = const [],
    String role = 'member',
    String orgRole = 'member',
    Device? device,
  }) async {
    final d = device ?? Device();
    final id = await d.signUp(z, name);
    final user = d.sessions.sessions[id]!.userId;
    await z.admin('POST', '/api/collections/org_memberships/records',
        {'user': user, 'organization': orgId, 'role': orgRole});
    for (final g in groups) {
      await z.admin('POST', '/api/collections/memberships/records',
          {'user': user, 'band': g, 'role': role});
    }
    await d.sync(id);
    return (d, id);
  }

  Future<void> leave(Device d, String serverId, String group) async {
    final api = await d.api(serverId);
    final m = await api.list('memberships',
        filter: 'user = {:u} && band = {:b}',
        params: {'u': api.session!.userId, 'b': group});
    await z.admin('PATCH', '/api/collections/memberships/records/${m.single['id']}',
        {'deleted': true});
  }

  /// Anna shares a new song with a score with groups by name, or with all.
  Future<String> song(
    String title, {
    List<String> groups = const ['A'],
    bool all = false,
    Uint8List? score,
    String text = '{title: x}\n[C]Hallo',
  }) async {
    final id = await anna.songs.createSong(title: title, bodyChordPro: text);
    if (score != null) {
      await anna.songs
          .setOriginalScore(id, score, fileName: '$title.musicxml');
    }
    await anna.repo.shareSong(
      id,
      organization: await anna.org(),
      groups: [for (final g in groups) await anna.group(g)],
      allGroups: all,
    );
    await anna.sync(annaId);
    return id;
  }

  Future<void> share(String songId,
      {List<String> groups = const [], bool all = false}) async {
    final song = (await anna.songs.getSong(songId))!;
    await anna.repo.setShares(song, await anna.org(),
        groups: [for (final g in groups) await anna.group(g)], allGroups: all);
    await anna.sync(annaId);
  }
}

SongsCompanion textPatch(String text) =>
    SongsCompanion(bodyChordPro: Value(text));

/// Lets [good] requests through, then behaves like a lost connection.
class FlakyClient extends http.BaseClient {
  FlakyClient(this.budget);

  final _inner = http.Client();
  int budget;

  /// Requests whose answer gets lost although the server handled them.
  bool Function(http.BaseRequest request)? loseAnswer;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (budget-- <= 0) throw http.ClientException('no connection');
    final r = await _inner.send(request);
    if (loseAnswer?.call(request) ?? false) {
      await r.stream.drain<void>();
      loseAnswer = null;
      throw http.ClientException('answer lost');
    }
    return r;
  }

  @override
  void close() {}
}
