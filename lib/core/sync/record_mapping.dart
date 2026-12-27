/// How local rows and server records correspond, field by field. Personal
/// things (favourite, mastery, the shown version, notes of one's own) are left
/// out on purpose: they never leave the device.
library;

import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import 'package:songsetcentral/db/app_database.dart';

import 'merge.dart';

/// Revision of a record the server does not have yet.
const int notOnServer = 0;

int revisionOf(Map<String, Object?> record) =>
    (record['revision'] as num?)?.toInt() ?? 0;

bool isDeleted(Map<String, Object?> record) => record['deleted'] == true;

String text(Object? v) => v is String ? v : '';
int? number(Object? v) => v is num ? v.toInt() : null;
String? textOrNull(Object? v) => v is String && v.isNotEmpty ? v : null;

// ---- Songs ----

const _songMeta = {
  'artist', 'composer', 'lyricist', 'copyright', 'language', 'key', 'bpm',
  'genre', 'difficulty', 'duration', 'editions',
};

/// `meta.x` for every entry of the server's `meta`, also unknown ones: a newer
/// app may write more, and this one must send them back.
Fields songFields(Map<String, Object?> record) => {
      'title': text(record['title']),
      'chordpro': text(record['chordpro']),
      for (final k in _songMeta) 'meta.$k': null,
      if (record['meta'] case final Map<Object?, Object?> meta)
        for (final e in meta.entries) 'meta.${e.key}': e.value,
    };

Fields songFieldsOf(Song s, Fields base) => {
      for (final e in base.entries)
        if (e.key.startsWith('meta.') &&
            !_songMeta.contains(e.key.substring(5)))
          e.key: e.value,
      'title': s.title,
      'chordpro': s.bodyChordPro,
      'meta.artist': s.artist,
      'meta.composer': s.composer,
      'meta.lyricist': s.lyricist,
      'meta.copyright': s.copyright,
      'meta.language': s.language,
      'meta.key': s.songKey,
      'meta.bpm': s.bpm,
      'meta.genre': s.genre,
      'meta.difficulty': s.difficulty,
      'meta.duration': s.durationSeconds,
      'meta.editions': _json(s.editionsJson),
    };

SongsCompanion songCompanion(Fields f) => SongsCompanion(
      title: Value(text(f['title'])),
      bodyChordPro: Value(text(f['chordpro'])),
      artist: Value(textOrNull(f['meta.artist'])),
      composer: Value(textOrNull(f['meta.composer'])),
      lyricist: Value(textOrNull(f['meta.lyricist'])),
      copyright: Value(textOrNull(f['meta.copyright'])),
      language: Value(textOrNull(f['meta.language'])),
      songKey: Value(textOrNull(f['meta.key'])),
      bpm: Value(number(f['meta.bpm'])),
      genre: Value(textOrNull(f['meta.genre'])),
      difficulty: Value(number(f['meta.difficulty'])),
      durationSeconds: Value(number(f['meta.duration'])),
      editionsJson: Value(jsonOrNull(f['meta.editions'])),
    );

/// The request body for [changes]. `meta` is one field on the server, so it is
/// always sent whole.
Map<String, Object?> songBody(Fields changes, Fields all) => {
      for (final k in ['title', 'chordpro'])
        if (changes.containsKey(k)) k: text(changes[k]),
      if (changes.keys.any((k) => k.startsWith('meta.')))
        'meta': {
          for (final e in all.entries)
            if (e.key.startsWith('meta.') && !sameValue(e.value, null))
              e.key.substring(5): e.value,
        },
    };

// ---- Versions ----

Object? _json(Object? v) {
  if (v is! String) return v;
  if (v.isEmpty) return null;
  try {
    return jsonDecode(v);
  } catch (_) {
    return null;
  }
}

Fields versionFields(Map<String, Object?> r) => {
      'name': text(r['name']),
      'song_key': text(r['song_key']),
      'transpose': number(r['transpose']),
      'tempo': number(r['tempo']),
      'time_signature': text(r['time_signature']),
      'style': text(r['style']),
      'sequence': _json(r['sequence']),
      'sequence_base': text(r['sequence_base']),
      'notes': text(r['notes']),
      'chordpro': text(r['chordpro']),
      'score_file': text(r['score_file']),
      'edit_policy': text(r['edit_policy']),
      'is_default': r['is_default'] == true,
      if (r.containsKey('joined')) 'joined': r['joined'] == true,
      if (r.containsKey('capo')) ...{
        'in_set': r['in_set'] == true,
        'capo': number(r['capo']) ?? 0,
      },
    };

/// Marks a score of a version that only this device has.
const String localScorePrefix = 'lokal:';

Fields versionFieldsOf(SongVersion v) => {
      'name': v.name,
      'song_key': v.songKey,
      'transpose': v.transpose,
      'tempo': v.bpm,
      'time_signature': v.timeSignature,
      'style': v.style,
      'sequence': _json(v.sequenceJson),
      'sequence_base': v.sequenceBase,
      'notes': v.notes,
      'chordpro': v.bodyChordPro,
      'score_file': v.scoreFileRemoteId ??
          (v.scoreFileKey == null ? '' : '$localScorePrefix${v.scoreFileKey}'),
      'edit_policy': v.editPolicy,
      'is_default': v.isDefault,
      'joined': v.joined,
      'in_set': v.inSet,
      'capo': v.capo,
    };

/// [before] keeps the file of a score that did not change.
SongVersionsCompanion versionCompanion(Fields f, SongVersion? before) {
  final score = text(f['score_file']);
  final local = score.startsWith(localScorePrefix);
  final sameScore = local ||
      (before != null &&
          score == (before.scoreFileRemoteId ?? '') &&
          (score.isNotEmpty || before.scoreFileKey == null));
  final sequence = f['sequence'];
  return SongVersionsCompanion(
    name: Value(text(f['name'])),
    songKey: Value(textOrNull(f['song_key'])),
    transpose: Value(number(f['transpose']) ?? 0),
    bpm: Value(switch (number(f['tempo'])) { 0 => null, final t => t }),
    timeSignature: Value(textOrNull(f['time_signature'])),
    style: Value(textOrNull(f['style'])),
    sequenceJson: Value(sameValue(sequence, null) ? null : jsonEncode(sequence)),
    sequenceBase: Value(textOrNull(f['sequence_base'])),
    notes: Value(textOrNull(f['notes'])),
    bodyChordPro: Value(text(f['chordpro'])),
    scoreFileRemoteId:
        local ? const Value(null) : Value(score.isEmpty ? null : score),
    // Another score: its file is downloaded next, the old one is not shown.
    scoreFileKey: sameScore ? const Value.absent() : const Value(null),
    scoreDoc: sameScore ? const Value.absent() : const Value(null),
    editPolicy: Value(text(f['edit_policy']).isEmpty
        ? 'leaders'
        : text(f['edit_policy'])),
    isDefault: Value(f['is_default'] == true),
    joined: f.containsKey('joined')
        ? Value(f['joined'] == true)
        : const Value.absent(),
    inSet: f.containsKey('in_set')
        ? Value(f['in_set'] == true)
        : const Value.absent(),
    capo: f.containsKey('capo')
        ? Value(number(f['capo']) ?? 0)
        : const Value.absent(),
  );
}

// ---- Setlists ----

/// The form PocketBase stores dates in, so they compare as text.
String serverDate(DateTime? date) {
  if (date == null) return '';
  final u = date.toUtc();
  String p(int n, [int w = 2]) => '$n'.padLeft(w, '0');
  return '${p(u.year, 4)}-${p(u.month)}-${p(u.day)} '
      '${p(u.hour)}:${p(u.minute)}:${p(u.second)}.${p(u.millisecond, 3)}Z';
}

DateTime? parseServerDate(Object? v) {
  final t = text(v);
  return t.isEmpty ? null : DateTime.tryParse(t.replaceFirst(' ', 'T'))?.toLocal();
}

Fields setlistFields(Map<String, Object?> r) => {
      'name': text(r['name']),
      'gig_date': serverDate(parseServerDate(r['gig_date'])),
      'venue': text(r['venue']),
      'items': _json(r['items']) ?? const [],
      // A server of an earlier version does not have it.
      if (r.containsKey('archived')) 'archived': r['archived'] == true,
      if (r.containsKey('template')) ...{
        'template': r['template'] == true,
        'event': text(r['event']),
      },
      if (r.containsKey('cast')) 'cast': _json(r['cast']),
    };

String? jsonOrNull(Object? v) =>
    v == null || v is Iterable && v.isEmpty ? null : jsonEncode(v);

/// [remoteVersion] gives the server's id of a version on this device.
Fields setlistFieldsOf(
  Setlist s,
  List<SetlistItem> items,
  String? Function(String localId) remoteVersion, {
  String event = '',
}) =>
    {
      'name': s.name,
      'gig_date': serverDate(s.gigDate),
      'venue': s.venue,
      'items': [for (final i in items) setlistItemJson(i, remoteVersion)],
      'archived': s.archived,
      'template': s.template,
      'event': event,
      'cast': _json(s.castJson),
    };

const _itemKeys = {
  'id', 'type', 'song', 'version', 'key', 'note', 'label', 'duration', 'icon', //
};

/// An entry as stored in the set: which song, which version ('' = the
/// original, absent = the group's default) and "today in another key".
Map<String, Object?> setlistItemJson(
  SetlistItem i,
  String? Function(String localId) remoteVersion,
) =>
    {
      if (i.extraJson != null) ...?(_json(i.extraJson) as Map?)?.cast<String, Object?>(),
      // See [localItemId].
      'id': i.id.split('/').last,
      'type': i.songRemoteId == null && i.songId == null ? 'text' : 'song',
      'song': ?i.songRemoteId,
      if (i.versionId case final v?)
        'version': ?(v.isEmpty ? v : remoteVersion(v)),
      if ((i.keyOverride ?? '').isNotEmpty) 'key': i.keyOverride,
      if ((i.note ?? '').isNotEmpty) 'note': i.note,
      if ((i.label ?? '').isNotEmpty) 'label': i.label,
      'duration': ?i.durationSeconds,
      // Pause or announcement. Under this name the server keeps it when an
      // earlier app saves the set without it.
      'icon': ?i.kind,
    };

SetlistItemsCompanion setlistItemCompanion(
  Map<String, Object?> json, {
  required String id,
  required String? versionId,
  required String setlistId,
  required int position,
  required String? songId,
}) {
  final extra = {
    for (final e in json.entries)
      if (!_itemKeys.contains(e.key)) e.key: e.value,
  };
  return SetlistItemsCompanion.insert(
    id: id,
    setlistId: setlistId,
    position: Value(position),
    songId: Value(songId),
    songRemoteId: Value(textOrNull(json['song'])),
    versionId: Value(versionId),
    keyOverride: Value(textOrNull(json['key'])),
    note: Value(textOrNull(json['note'])),
    label: Value(textOrNull(json['label'])),
    kind: Value(textOrNull(json['icon'])),
    durationSeconds: Value(number(json['duration'])),
    extraJson: Value(extra.isEmpty ? null : jsonEncode(extra)),
  );
}
