import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pocketbase/pocketbase.dart';

import 'server_api.dart';

/// [ServerApi] on the PocketBase client.
class PocketBaseApi implements ServerApi {
  PocketBaseApi(
    this.url, {
    required String appVersion,
    ServerSession? session,
    http.Client? client,
    this.timeout = const Duration(seconds: 30),
  })  : _session = session,
        _http = _VersionedClient(client ?? http.Client(), appVersion) {
    _pb = PocketBase(url, httpClientFactory: () => _http);
    if (session != null) _restore(session);
  }

  @override
  final String url;
  final Duration timeout;
  final _VersionedClient _http;
  late final PocketBase _pb;
  ServerSession? _session;
  String? _fileToken;
  DateTime? _fileTokenAt;

  @override
  ServerSession? get session => _session;

  void _restore(ServerSession s) => _pb.authStore.save(
        s.token,
        RecordModel({'id': s.userId, 'collectionName': 'users'}),
      );

  Future<T> _run<T>(Future<T> Function() request, {Duration? limit}) async {
    try {
      return await request().timeout(limit ?? timeout);
    } on ClientException catch (e) {
      throw _translate(e);
    } on TimeoutException {
      throw const ServerException(SyncProblem.offline);
    } on http.ClientException {
      throw const ServerException(SyncProblem.offline);
    } on FormatException {
      throw const ServerException(SyncProblem.notAServer);
    } on TypeError {
      // An answer of another shape than ours.
      throw const ServerException(SyncProblem.notAServer);
    }
  }

  static ServerException _translate(ClientException e) {
    // An answer that is no JSON: a web page, a router, another service.
    if (e.originalError is FormatException || e.originalError is TypeError) {
      return const ServerException(SyncProblem.notAServer);
    }
    final data = e.response['data'];
    final codes = <String, String>{
      if (data is Map)
        for (final x in data.entries)
          if (x.value is Map && (x.value as Map)['code'] is String)
            '${x.key}': (x.value as Map)['code'] as String,
    };
    final problem = switch (e.statusCode) {
      0 || 502 || 503 || 504 => SyncProblem.offline,
      401 => SyncProblem.signedOut,
      403 => SyncProblem.forbidden,
      404 => SyncProblem.notFound,
      409 when codes['revision'] == 'stale' => SyncProblem.stale,
      409 => SyncProblem.conflict,
      426 => SyncProblem.appOutdated,
      // Too many requests: later is fine.
      429 => SyncProblem.offline,
      400 => SyncProblem.invalid,
      _ => SyncProblem.other,
    };
    return ServerException(problem, status: e.statusCode, codes: codes);
  }

  @override
  Future<ServerInfo> info() async {
    final Map<String, dynamic> r;
    try {
      r = await _run(
        () => _pb.send<Map<String, dynamic>>('/api/ssc/config'),
        limit: const Duration(seconds: 12),
      );
    } on ServerException catch (e) {
      if (e.problem == SyncProblem.offline) rethrow;
      throw const ServerException(SyncProblem.notAServer);
    }
    if (r['product'] != 'songsetcentral') {
      throw const ServerException(SyncProblem.notAServer);
    }
    return ServerInfo(
      inviteOnly: r['registration'] != 'open',
      minAppVersion: '${r['minClientVersion'] ?? '0.0.0'}',
      serverVersion: r['serverVersion'] as String?,
      needsSetup: r['setup'] == true,
      confirmsEmail: r['emailVerification'] == 'required',
      imprint: webLink(r['imprintUrl']),
      privacy: webLink(r['privacyUrl']),
      terms: webLink(r['termsUrl']),
    );
  }

  /// [path], or null where the server does not know it.
  Future<Map<String, dynamic>?> _known(String path) async {
    try {
      return await _run(() => _pb.send<Map<String, dynamic>>(path));
    } on ServerException catch (e) {
      if (e.problem == SyncProblem.notFound) return null;
      rethrow;
    }
  }

  @override
  Future<ServerLegal?> legal() async {
    final r = await _known('/api/ssc/legal');
    return r == null ? null : ServerLegal.fromJson(r);
  }

  @override
  Future<({String version, bool accepted})?> termsState() async {
    final r = await _known('/api/ssc/legal/terms');
    return r == null
        ? null
        : (version: '${r['version'] ?? ''}', accepted: r['accepted'] == true);
  }

  @override
  Future<void> acceptTerms(String version) => _run(() => _pb.send<dynamic>(
        '/api/ssc/legal/terms',
        method: 'POST',
        body: {'version': version},
      ));

  @override
  Future<void> reportContent({
    required String collection,
    required String record,
    required String reason,
    required String comment,
  }) =>
      _run(() => _pb.send<dynamic>(
            '/api/ssc/content-reports',
            method: 'POST',
            body: {
              'collection': collection,
              'record': record,
              'reason': reason,
              'comment': comment,
            },
          ));

  ServerSession _accept(RecordAuth auth) => _session = ServerSession(
        token: auth.token,
        userId: auth.record.id,
        name: auth.record.getStringValue('name'),
        email: auth.record.getStringValue('email'),
      );

  @override
  Future<ServerSession> signIn(String email, String password) async =>
      _accept(await _run(() => _pb
          .collection('users')
          .authWithPassword(email.trim(), password)));

  @override
  Future<ServerSession> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? invite,
  }) async {
    await _run(() => _pb.collection('users').create(body: {
          'email': email.trim(),
          'password': password,
          'passwordConfirm': password,
          'first_name': firstName.trim(),
          'last_name': lastName.trim(),
          'invite': ?invite,
        }));
    return signIn(email, password);
  }

  @override
  Future<ServerSession> refresh() async {
    try {
      return _accept(await _run(() => _pb.collection('users').authRefresh()));
    } on ServerException catch (e) {
      // PocketBase answers 404 when the account was deleted.
      if (e.problem == SyncProblem.notFound) {
        throw const ServerException(SyncProblem.signedOut);
      }
      rethrow;
    }
  }

  @override
  Future<void> requestPasswordReset(String email) => _run(
      () => _pb.collection('users').requestPasswordReset(email.trim()));

  @override
  Future<void> deleteAccount(String password) =>
      _run(() => _pb.send<dynamic>(
            '/api/collections/users/records/${_session!.userId}',
            method: 'DELETE',
            body: {'password': password},
          ));

  @override
  Future<InvitePreview> invitePreview(String token) async {
    final r = await _run(
        () => _pb.send<Map<String, dynamic>>('/api/ssc/invites/$token'));
    final state = '${r['status'] ?? 'valid'}';
    return InvitePreview(
      organization: '${(r['organization'] as Map?)?['name'] ?? ''}',
      group: (r['band'] as Map?)?['name'] as String?,
      founds: r['founder'] == true,
      valid: state == 'valid',
      state: state,
    );
  }

  @override
  Future<void> redeemInvite(String token) => _run(() => _pb
      .send<Map<String, dynamic>>('/api/ssc/invites/$token/redeem', method: 'POST'));

  @override
  Future<CreatedInvite> createInvite({
    required String organization,
    String? group,
    int? days,
    int? maxUses,
  }) async {
    final r = await _run(() => _pb.send<Map<String, dynamic>>(
          '/api/ssc/invites',
          method: 'POST',
          body: {
            'organization': organization,
            'band': ?group,
            'days': ?days,
            'max_uses': ?maxUses,
          },
        ));
    return CreatedInvite(
      url: r['url'] as String,
      expires: DateTime.tryParse('${r['expires']}'.replaceFirst(' ', 'T')),
    );
  }

  @override
  Future<List<Record>> list(
    String collection, {
    String? filter,
    Map<String, Object?> params = const {},
    String sort = 'revision',
    int perPage = 200,
    int page = 1,
  }) =>
      _run(() async {
        final r = await _pb.collection(collection).getList(
              page: page,
              perPage: perPage,
              skipTotal: true,
              sort: sort,
              filter: filter == null
                  ? null
                  : _pb.filter(filter, params.cast<String, dynamic>()),
            );
        return [for (final x in r.items) x.toJson()];
      });

  static const _library = '/api/ssc/private-library';

  static PrivateLibrary _privateLibrary(Map<String, dynamic> r) {
    final active = r['active'] == true;
    return PrivateLibrary(
      mode: '${r['mode'] ?? 'off'}',
      allowed: r['allowed'] == true,
      organization: active ? r['organization'] as String : null,
      group: active ? r['band'] as String : null,
      until: DateTime.tryParse('${r['until'] ?? ''}')?.toLocal(),
      usedBytes: (r['usedBytes'] as num?)?.toInt() ?? 0,
      limitBytes: (r['limitBytes'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<PrivateLibrary?> privateLibrary() async {
    try {
      return _privateLibrary(
          await _run(() => _pb.send<Map<String, dynamic>>(_library)));
    } on ServerException catch (e) {
      if (e.problem == SyncProblem.notFound) return null;
      rethrow;
    }
  }

  @override
  Future<PrivateLibrary> startPrivateLibrary() async => _privateLibrary(
      await _run(() => _pb.send<Map<String, dynamic>>(_library, method: 'POST')));

  @override
  Future<void> deletePrivateLibrary() =>
      _run(() => _pb.send<dynamic>(_library, method: 'DELETE'));

  @override
  Future<Record> view(String collection, String id) =>
      _run(() async => (await _pb.collection(collection).getOne(id)).toJson());

  @override
  Future<Record> call(String method, String path, [Record? body]) =>
      _run(() => _pb.send<Map<String, dynamic>>(path,
          method: method, body: body?.cast<String, dynamic>() ?? const {}));

  @override
  Future<Record> create(String collection, Record body,
          {UploadFile? file, void Function(double part)? onProgress}) =>
      _run(
        () async => (await _pb.collection(collection).create(
              body: body.cast<String, dynamic>(),
              files: [
                if (file != null)
                  http.MultipartFile(
                      'file',
                      onProgress == null
                          ? http.ByteStream.fromBytes(file.bytes)
                          : http.ByteStream(_counted(file.bytes, onProgress)),
                      file.bytes.length,
                      filename: file.name),
              ],
            ))
            .toJson(),
        // A 10 MB score over a slow line.
        limit: file == null ? null : const Duration(minutes: 5),
      );

  @override
  Future<Record> update(String collection, String id, Record body) =>
      _run(() async => (await _pb
              .collection(collection)
              .update(id, body: body.cast<String, dynamic>()))
          .toJson());

  @override
  Future<void> delete(String collection, String id) =>
      _run(() => _pb.collection(collection).delete(id));

  @override
  Future<LiveFeed> live(List<String> collections) async {
    final changes = StreamController<LiveChange>();
    final stage = StreamController<Record>();
    final open = Completer<void>();
    StreamSubscription<String>? lines;
    Future<void> close() async {
      await lines?.cancel();
      if (!open.isCompleted) {
        open.completeError(const ServerException(SyncProblem.offline));
      }
      if (!changes.isClosed) unawaited(changes.close());
      if (!stage.isClosed) unawaited(stage.close());
    }

    // Only what is needed to know whether it is news.
    const options = '{"query":{"fields":"id,collectionName,revision"}}';
    final topics = [
      for (final c in collections)
        '$c/*?options=${Uri.encodeQueryComponent(options)}',
      'stage_sessions/*',
    ];
    var event = '';
    void received(String line) {
      if (line.startsWith('event:')) event = line.substring(6).trim();
      if (!line.startsWith('data:')) return;
      final data = decodeJsonMap(line.substring(5).trim());
      if (event == 'PB_CONNECT') {
        _pb
            .send<dynamic>('/api/realtime', method: 'POST', body: {
              'clientId': data['clientId'],
              'subscriptions': topics,
            })
            .then((_) => open.isCompleted ? null : open.complete())
            .catchError((Object _) => close());
      } else if (data['record'] case final Map<Object?, Object?> r) {
        if (r['collectionName'] == 'stage_sessions') {
          stage.add(r.cast<String, Object?>());
          return;
        }
        changes.add((
          collection: '${r['collectionName']}',
          id: '${r['id']}',
          revision: (r['revision'] as num?)?.toInt() ?? 0,
        ));
      }
    }

    // Reading a broken answer ends the line like a lost connection.
    void guarded(String line) {
      try {
        received(line);
      } catch (_) {
        close();
      }
    }

    try {
      final request = http.Request('GET', Uri.parse('$url/api/realtime'))
        ..headers['Accept'] = 'text/event-stream';
      final response = await _http.send(request).timeout(timeout);
      if (response.statusCode != 200) {
        throw const ServerException(SyncProblem.offline);
      }
      lines = response.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(guarded, onError: (Object _) => close(), onDone: close);
      await open.future.timeout(timeout);
    } on ServerException {
      rethrow;
    } catch (_) {
      await lines?.cancel();
      throw const ServerException(SyncProblem.offline);
    }
    return LiveFeed(
        changes: changes.stream, stage: stage.stream, close: close);
  }

  @override
  Future<Uint8List> download(
      String collection, String id, String fileName,
      {void Function(double part)? onProgress}) async {
    // File tokens live for a few minutes; one serves many files.
    final at = _fileTokenAt;
    if (_fileToken == null ||
        at == null ||
        DateTime.now().difference(at) > const Duration(seconds: 90)) {
      _fileToken = await _run(() => _pb.files.getToken());
      _fileTokenAt = DateTime.now();
    }
    final uri = Uri.parse('$url/api/files/$collection/$id/'
            '${Uri.encodeComponent(fileName)}')
        .replace(queryParameters: {'token': _fileToken});
    if (onProgress != null) {
      return _run(() => _downloadWithProgress(uri, onProgress),
          limit: const Duration(minutes: 15));
    }
    final r = await _run(() => _http.get(uri), limit: const Duration(minutes: 5));
    if (r.statusCode != 200) {
      throw _translate(ClientException(statusCode: r.statusCode));
    }
    return r.bodyBytes;
  }

  Future<Uint8List> _downloadWithProgress(
      Uri uri, void Function(double part) onProgress) async {
    final r = await _http.send(http.Request('GET', uri));
    if (r.statusCode != 200) throw ClientException(statusCode: r.statusCode);
    final out = BytesBuilder(copy: false);
    await for (final chunk in r.stream) {
      out.add(chunk);
      if ((r.contentLength ?? 0) > 0) onProgress(out.length / r.contentLength!);
    }
    return out.takeBytes();
  }

  static Stream<List<int>> _counted(
      Uint8List bytes, void Function(double part) onProgress) async* {
    const step = 64 * 1024;
    for (var i = 0; i < bytes.length; i += step) {
      final end = i + step < bytes.length ? i + step : bytes.length;
      yield Uint8List.sublistView(bytes, i, end);
      onProgress(end / bytes.length);
    }
  }

  @override
  void close() => _http.reallyClose();
}

/// Tells the server the app's version with every request. The PocketBase client
/// closes its HTTP client after each request; this one stays open.
class _VersionedClient extends http.BaseClient {
  _VersionedClient(this._inner, this._version);

  final http.Client _inner;
  final String _version;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers['X-SSC-Version'] = _version;
    // The server writes its mails in this language; PocketBase's client
    // would always ask for English.
    request.headers['Accept-Language'] =
        Intl.getCurrentLocale().split(RegExp('[_-]')).first;
    return _inner.send(request);
  }

  @override
  void close() {}

  void reallyClose() => _inner.close();
}

/// Reads a JSON column.
Map<String, Object?> decodeJsonMap(String? text) {
  if (text == null || text.isEmpty) return {};
  final v = jsonDecode(text);
  return v is Map ? v.cast<String, Object?>() : {};
}
