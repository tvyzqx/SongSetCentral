import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show PlatformException;

import 'package:songsetcentral/core/storage/secure_store.dart';

import 'server_api.dart';

/// Keeps the sign-in of every server, each on its own.
/// A short code for an unexpected error that the person can pass on. The
/// messages of errors stay out of it: they can hold what was being stored.
String errorCode(Object error) => switch (error) {
      SessionStoreFailure(:final code) => code,
      PlatformException(:final int details) => '$details',
      PlatformException(:final code) => code,
      TimeoutException() => 'timeout',
      _ => '${error.runtimeType}',
    };

abstract class SessionStore {
  Future<ServerSession?> read(String serverId);
  Future<void> write(String serverId, ServerSession? session);
}

/// The device did not keep a sign-in. [code] tells why, never what was to be
/// kept.
class SessionStoreFailure implements Exception {
  const SessionStoreFailure(this.code);

  final String code;

  @override
  String toString() => 'SessionStoreFailure($code)';
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore(this._store);

  /// A key store that does not answer must not leave the app waiting.
  static const _patience = Duration(seconds: 10);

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
  Future<void> write(String serverId, ServerSession? session) async {
    final key = _key(serverId);
    final text = session == null ? null : jsonEncode(session.toJson());
    try {
      await _store.write(key, text).timeout(_patience);
    } catch (_) {
      // What an earlier version or installation left there can be in the way.
      try {
        await _store.delete(key).timeout(_patience);
        if (text != null) await _store.write(key, text).timeout(_patience);
      } catch (e) {
        throw SessionStoreFailure(errorCode(e));
      }
    }
  }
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
