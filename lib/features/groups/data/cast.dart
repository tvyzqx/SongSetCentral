import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/db/app_database.dart';

/// Who plays or sings what at a date or in a set. A member of the group by
/// their account, or anyone by name.
@immutable
class CastEntry {
  const CastEntry({
    required this.id,
    this.user,
    this.name = '',
    this.part = '',
    this.away = false,
    this.extra = const {},
  });

  factory CastEntry.of({String? user, String name = '', String part = ''}) =>
      CastEntry(id: newId(), user: user, name: name, part: part);

  final String id;
  final String? user;

  /// Only for people without an account here.
  final String name;
  final String part;

  /// Named, but cannot come.
  final bool away;

  /// What a later version of the app wrote; kept.
  final Map<String, Object?> extra;

  CastEntry copyWith({String? part, bool? away}) => CastEntry(
        id: id,
        user: user,
        name: name,
        part: part ?? this.part,
        away: away ?? this.away,
        extra: extra,
      );

  Map<String, Object?> toJson() => {
        ...extra,
        'id': id,
        'user': ?user,
        if (user == null) 'name': name,
        if (part.isNotEmpty) 'part': part,
        if (away) 'away': true,
      };

  static CastEntry? fromJson(Object? json) {
    if (json is! Map) return null;
    final map = json.cast<String, Object?>();
    final user = map['user'];
    return CastEntry(
      id: map['id'] is String ? map['id']! as String : newId(),
      user: user is String && user.isNotEmpty ? user : null,
      name: '${map['name'] ?? ''}',
      part: '${map['part'] ?? ''}',
      away: map['away'] == true,
      extra: {
        for (final e in map.entries)
          if (!const {'id', 'user', 'name', 'part', 'away'}.contains(e.key))
            e.key: e.value,
      },
    );
  }

  static List<CastEntry> decode(String? json) {
    if (json == null || json.isEmpty) return const [];
    try {
      return [for (final e in jsonDecode(json) as List) ?fromJson(e)];
    } catch (_) {
      return const [];
    }
  }

  static String? encode(List<CastEntry> cast) =>
      cast.isEmpty ? null : jsonEncode([for (final c in cast) c.toJson()]);
}

/// What someone usually plays or sings in a group, from the last time they
/// were in a lineup there: so it need not be typed again.
Future<Map<String, String>> usualParts(AppDatabase db, String groupId) async {
  final out = <String, String>{};
  void take(String? json) {
    for (final c in CastEntry.decode(json)) {
      if (c.user != null && c.part.isNotEmpty) {
        out.putIfAbsent(c.user!, () => c.part);
      }
    }
  }

  for (final e in await (db.select(db.events)
        ..where((t) =>
            t.workspaceId.equals(groupId) &
            t.castJson.isNotNull() &
            t.deleted.equals(false))
        ..orderBy([
          (t) => OrderingTerm(expression: t.startsAt, mode: OrderingMode.desc),
        ])
        ..limit(20))
      .get()) {
    take(e.castJson);
  }
  for (final s in await (db.select(db.setlists)
        ..where((t) =>
            t.workspaceId.equals(groupId) &
            t.castJson.isNotNull() &
            t.deleted.equals(false))
        ..limit(20))
      .get()) {
    take(s.castJson);
  }
  for (final m in await (db.select(db.workspaceMembers)
        ..where((t) => t.workspaceId.equals(groupId)))
      .get()) {
    if ((m.instrument ?? '').isNotEmpty) {
      out.putIfAbsent(m.userId, () => m.instrument!);
    }
  }
  return out;
}

class CastRepository {
  CastRepository(this._db);

  final AppDatabase _db;

  Future<void> saveEvent(String id, List<CastEntry> cast) =>
      (_db.update(_db.events)..where((t) => t.id.equals(id)))
          .write(EventsCompanion(
        castJson: Value(CastEntry.encode(cast)),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ));

  Future<void> saveSetlist(String id, List<CastEntry> cast) =>
      (_db.update(_db.setlists)..where((t) => t.id.equals(id)))
          .write(SetlistsCompanion(
        castJson: Value(CastEntry.encode(cast)),
        dirty: const Value(true),
        updatedAt: Value(DateTime.now()),
      ));
}

final castRepositoryProvider =
    Provider((ref) => CastRepository(ref.watch(appDatabaseProvider)));
