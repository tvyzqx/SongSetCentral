import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/utils/ids.dart';

import 'record_mapping.dart';
import 'server_api.dart';
import 'session_store.dart';
import 'sync_controller.dart';

/// Where in a song someone is, so that it means the same on every device:
/// the bar in the notes, the page of a PDF; for the text and for whoever looks
/// at something else, how far down it is.
@immutable
class StagePlace {
  const StagePlace(
      {this.kind = 'sheet', this.bar, this.page, this.file, this.part = 0});

  /// sheet|notes|pdf
  final String kind;
  final int? bar;

  /// In half pages, as on the stage.
  final int? page;

  /// Which of several files, by its id on the server; null = the first, and
  /// from apps before 0.1.18.
  final String? file;

  /// 0..1
  final double part;

  Map<String, Object?> toJson() => {
        'k': kind,
        'bar': ?bar,
        'at': ?page,
        'file': ?file,
        'f': (part * 10000).round() / 10000,
      };

  static StagePlace fromJson(Object? json) => json is! Map
      ? const StagePlace()
      : StagePlace(
          kind: '${json['k'] ?? 'sheet'}',
          bar: (json['bar'] as num?)?.toInt(),
          page: (json['at'] as num?)?.toInt(),
          file: json['file'] as String?,
          part: ((json['f'] as num?)?.toDouble() ?? 0).clamp(0, 1),
        );

  @override
  bool operator ==(Object other) =>
      other is StagePlace &&
      other.kind == kind &&
      other.bar == bar &&
      other.page == page &&
      other.file == file &&
      other.part == part;

  @override
  int get hashCode => Object.hash(kind, bar, page, file, part);
}

/// What a group plays right now, as its leader shows it. Never stored: only
/// the present moment counts.
@immutable
class StageSession {
  const StageSession({
    required this.id,
    required this.serverId,
    required this.band,
    required this.leader,
    required this.song,
    required this.set,
    required this.item,
    required this.place,
    required this.active,
    required this.step,
    required this.updated,
  });

  factory StageSession.of(String serverId, Record r) => StageSession(
        id: text(r['id']),
        serverId: serverId,
        band: text(r['band']),
        leader: text(r['leader']),
        song: text(r['song']),
        set: text(r['set']),
        item: text(r['item']),
        place: StagePlace.fromJson(r['place']),
        active: r['active'] == true,
        step: number(r['step']) ?? 0,
        updated: parseServerDate(r['updated']) ?? DateTime(2000),
      );

  final String id;
  final String serverId;

  /// Ids of the server, except [serverId].
  final String band;
  final String leader;
  final String song;
  final String set;
  final String item;
  final StagePlace place;
  final bool active;
  final int step;
  final DateTime updated;

  /// Someone who closed the app without ending it does not lead for ever.
  bool isLive(DateTime now) =>
      active && now.difference(updated) < const Duration(hours: 4);
}

/// The sessions of all groups of the person, by (server, group on the server).
class StageSessions extends Notifier<Map<(String, String), StageSession>> {
  @override
  Map<(String, String), StageSession> build() => const {};

  /// Something the server said just now, or the list read when the line was
  /// opened. Older news that arrives late is left out.
  void received(String serverId, Record r) {
    final s = StageSession.of(serverId, r);
    if (s.band.isEmpty) return;
    final before = state[(serverId, s.band)];
    if (before != null && before.updated.isAfter(s.updated)) return;
    state = {...state, (serverId, s.band): s};
  }

  void forget(String serverId) =>
      state = {...state}..removeWhere((k, _) => k.$1 == serverId);
}

final stageSessionsProvider =
    NotifierProvider<StageSessions, Map<(String, String), StageSession>>(
        StageSessions.new);

/// Whom the person leads at the moment, and whether the server hears it.
@immutable
class StageLead {
  const StageLead({required this.group, this.set = '', this.offline = false});

  /// The group on this device.
  final String group;

  /// Only while this set of the server is on the stage: guests without the app
  /// sing along. '' = whatever the person shows.
  final String set;
  final bool offline;
}

/// Tells a group where its leader is. Only the latest place matters: while one
/// is on its way, those in between are skipped, and after a lost connection
/// the present one is sent.
class StageLeader extends Notifier<StageLead?> {
  static const _collection = 'stage_sessions';
  static const _again = Duration(seconds: 4);

  ServerApi? _api;
  String? _record;
  String _band = '';
  int _step = 0;
  Map<String, Object?>? _next;
  Map<String, Object?> _last = const {};
  bool _sending = false;
  Timer? _retry;
  Timer? _leaving;

  @override
  StageLead? build() {
    ref.onDispose(_close);
    return null;
  }

  void _close() {
    _retry?.cancel();
    _leaving?.cancel();
    _api?.close();
    _api = null;
  }

  String _group = '';

  /// Begins to lead [groupId], with [set] only while that one is shown. Throws
  /// [ServerException] when that is not possible right now; [patient]: begins
  /// anyway and tells the present place as soon as there is a connection.
  Future<void> start(String groupId,
      {String set = '', bool patient = false}) async {
    _close();
    _api = null;
    _group = groupId;
    _next = null;
    _last = const {};
    if (!patient) await _connect();
    state = StageLead(group: groupId, set: set, offline: patient);
  }

  Future<ServerApi> _connect() async {
    final groupId = _group;
    final db = ref.read(appDatabaseProvider);
    final group = await (db.select(db.workspaces)
          ..where((t) => t.id.equals(groupId)))
        .getSingle();
    final server =
        (await ref.read(serverRepositoryProvider).server(group.serverId!))!;
    final SessionStore sessions = ref.read(sessionStoreProvider);
    final session = await sessions.read(server.id);
    if (session == null) throw const ServerException(SyncProblem.signedOut);
    _api?.close();
    _api = null;
    final api = await ref.read(apiFactoryProvider)(server.url, session);
    _band = group.remoteId!;
    final List<Record> there;
    try {
      there = await api.list(_collection,
          filter: 'band = {:band}', params: {'band': _band}, sort: '-updated');
    } catch (_) {
      api.close();
      rethrow;
    }
    _api = api;
    _record = there.isEmpty ? null : text(there.first['id']);
    _step = number(there.firstOrNull?['step']) ?? 0;
    return api;
  }

  /// Where the person is now.
  void show({
    required String song,
    String set = '',
    String item = '',
    required StagePlace place,
  }) {
    _leaving?.cancel();
    if (state == null) return;
    _put({
      'song': song,
      'set': set,
      'item': item,
      'place': place.toJson(),
      'active': true,
    });
  }

  /// The stage was left. Going on to the next song also leaves one stage for
  /// another: it only ends when nothing follows.
  void left() {
    if (state == null) return;
    _leaving?.cancel();
    _leaving = Timer(const Duration(seconds: 2), stop);
  }

  Future<void> stop() async {
    _leaving?.cancel();
    if (state == null) return;
    state = null;
    // Nothing was shown yet.
    if (_last.isEmpty) return _close();
    _put({..._last, 'active': false});
  }

  void _put(Map<String, Object?> body) {
    if (mapEquals(
        {...body, 'place': '${body['place']}'}, {..._last, 'place': '${_last['place']}'})) {
      return;
    }
    _last = body;
    _next = body;
    _send();
  }

  Future<void> _send() async {
    if (_sending) return;
    _sending = true;
    _retry?.cancel();
    try {
      while (_next != null) {
        final body = _next!;
        if (!ref.mounted && (_api == null || body['active'] == true)) return;
        try {
          final api = _api ?? await _connect();
          if (!identical(_next, body)) continue;
          final full = {...body, 'step': ++_step};
          final id = _record;
          if (id == null) {
            final made = newId();
            await api.create(_collection, {'id': made, 'band': _band, ...full});
            _record = made;
          } else {
            await api.update(_collection, id, full);
          }
          if (identical(_next, body)) _next = null;
          _offline(false);
        } on ServerException catch (e) {
          if (e.problem == SyncProblem.offline ||
              e.problem == SyncProblem.stale) {
            _offline(true);
            _retry = Timer(_again, _send);
            return;
          }
          // Not a leader any more, or signed out.
          _next = null;
          if (ref.mounted) state = null;
        }
      }
      if (!ref.mounted || state == null) _close();
    } finally {
      _sending = false;
    }
  }

  void _offline(bool value) {
    if (!ref.mounted) return;
    final now = state;
    if (now != null && now.offline != value) {
      state = StageLead(group: now.group, set: now.set, offline: value);
    }
  }
}

final stageLeaderProvider =
    NotifierProvider<StageLeader, StageLead?>(StageLeader.new);
