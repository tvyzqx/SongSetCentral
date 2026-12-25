import 'dart:convert';

import 'package:songsetcentral/core/storage/secure_store.dart';

import 'server_api.dart';

/// Keeps the sign-in of every server, each on its own.
abstract class SessionStore {
  Future<ServerSession?> read(String serverId);
  Future<void> write(String serverId, ServerSession? session);
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore(this._store);

  final SecureStore _store;

  static String _key(String serverId) => 'ssc.session.$serverId';

  @override
  Future<ServerSession?> read(String serverId) async {
    final text = await _store.read(_key(serverId));
    if (text == null) return null;
    try {
      return ServerSession.fromJson(jsonDecode(text));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String serverId, ServerSession? session) => _store.write(
        _key(serverId),
        session == null ? null : jsonEncode(session.toJson()),
      );
}

class MemorySessionStore implements SessionStore {
  final Map<String, ServerSession> sessions = {};

  @override
  Future<ServerSession?> read(String serverId) async => sessions[serverId];

  @override
  Future<void> write(String serverId, ServerSession? session) async {
    if (session == null) {
      sessions.remove(serverId);
    } else {
      sessions[serverId] = session;
    }
  }
}
