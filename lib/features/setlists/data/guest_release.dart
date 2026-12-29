import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/files/file_store.dart' show sha256Hex;
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/stage_session.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

/// Singing along without the app (docs/PARTY-MODUS.md in the server's
/// repository): a set is shown to guests for some hours. The device that
/// releases it sends the texts as they are played, and leads the display with
/// the same means as a group ([StageLeader]).

const List<int> guestHours = [3, 6, 12, 24];
const int usualGuestHours = 6;

/// One entry of a set as guests see it.
@immutable
class GuestSong {
  const GuestSong({
    required this.item,
    required this.title,
    required this.artist,
    required this.sections,
    required this.shared,
  });

  /// The id of the entry on the server.
  final String item;
  final String title;
  final String artist;
  final List<Map<String, Object?>> sections;

  /// The server knows the song.
  final bool shared;

  bool get hasText => sections.any((s) => (s['lines']! as List).isNotEmpty);

  Map<String, Object?> toJson({required bool chords}) => {
        'item': item,
        'title': title,
        'artist': artist,
        'sections': [
          for (final s in sections)
            {
              ...s,
              'lines': [
                for (final line in s['lines']! as List<List<List<String>>>)
                  [
                    for (final [chord, text] in line)
                      [chords ? chord : '', text],
                  ],
              ],
            },
        ],
      };
}

/// What guests sing from: the words with their chords. Remarks, marks for the
/// players and tablature are not for them.
List<Map<String, Object?>> guestSections(ChordProDocument doc) => [
      for (final s in doc.sections)
        if (s.kind != 'tab')
          if ([
            for (final l in s.lines)
              if (!l.isComment && !l.isMarker)
                [
                  for (final p in l.segments) [spelled(p.chord ?? ''), p.text],
                ],
          ]
              case final lines when lines.isNotEmpty || s.label != null)
            {'kind': s.kind, 'label': s.label ?? '', 'lines': lines},
    ];

/// The songs of a set in the version and key they are played in; what is only
/// there as notes is read from them. Straight from the database: a stream that
/// nobody listened to for a while begins with what was there before, and
/// guests would keep a text that was corrected meanwhile.
Future<List<GuestSong>> guestSongsOf(
  SetlistRepository sets,
  SongRepository songs,
  String setlistId,
) async {
  final set = await sets.watchSetlist(setlistId).first;
  final list = <GuestSong>[];
  for (final i in await sets.items(setlistId)) {
    final song = i.songId == null ? null : await songs.getSong(i.songId!);
    if (song == null) continue;
    final view = viewSong(
      song,
      chooseVersion(song, await songs.getVersions(song.id),
          requested: i.versionId, currentGroup: set?.workspaceId),
      keyOverride: i.keyOverride,
    );
    var doc = ChordProDocument.parse(view.song.bodyChordPro);
    if (!hasChordProText(view.song.bodyChordPro) &&
        (view.scoreDoc ?? '').isNotEmpty) {
      try {
        doc = ChordProDocument.parse(songScoreToChordPro(
          transposeScore(decodeSongScore(view.scoreDoc!), view.scoreTranspose),
          includeTab: false,
          textFromAnyPart: true,
        ));
      } catch (e, st) {
        talker.handle(e, st, 'Notes unreadable for guests');
      }
    }
    list.add(GuestSong(
      item: i.id.split('/').last,
      title: song.title,
      artist: song.artist ?? '',
      sections: guestSections(doc),
      shared: i.songRemoteId != null,
    ));
  }
  return list;
}

/// The same for the page, read anew each time it is opened.
final guestSongsProvider =
    FutureProvider.autoDispose.family<List<GuestSong>, String>((ref, id) =>
        guestSongsOf(ref.watch(setlistRepositoryProvider),
            ref.watch(songRepositoryProvider), id));

/// A set this device shows to guests. The address is only here: the server
/// keeps a hash of it.
@immutable
class GuestRelease {
  const GuestRelease({
    required this.id,
    required this.server,
    required this.group,
    required this.set,
    required this.url,
    required this.until,
    required this.chords,
    required this.left,
    required this.sent,
  });

  factory GuestRelease.fromJson(Map<String, Object?> j) => GuestRelease(
        id: '${j['id']}',
        server: '${j['server']}',
        group: '${j['group']}',
        set: '${j['set']}',
        url: '${j['url']}',
        until: DateTime.parse('${j['until']}'),
        chords: j['chords'] == true,
        left: {for (final x in j['left'] as List? ?? const []) '$x'},
        sent: '${j['sent']}',
      );

  /// On the server, as [set].
  final String id;
  final String server;

  /// The group on this device.
  final String group;
  final String set;
  final String url;
  final DateTime until;
  final bool chords;

  /// The entries that are not shown.
  final Set<String> left;

  /// What the server has, as a checksum.
  final String sent;

  bool isOpen(DateTime now) => until.isAfter(now);

  Map<String, Object?> toJson() => {
        'id': id,
        'server': server,
        'group': group,
        'set': set,
        'url': url,
        'until': until.toUtc().toIso8601String(),
        'chords': chords,
        'left': [...left],
        'sent': sent,
      };

  GuestRelease copyWith({
    DateTime? until,
    bool? chords,
    Set<String>? left,
    String? sent,
  }) =>
      GuestRelease(
        id: id,
        server: server,
        group: group,
        set: set,
        url: url,
        until: until ?? this.until,
        chords: chords ?? this.chords,
        left: left ?? this.left,
        sent: sent ?? this.sent,
      );
}

/// What the server says about a group: whether it may show sets to guests,
/// and what is shown from another device or by someone else.
typedef GuestState = ({
  bool known,
  String mode,
  bool allowed,
  String? release,
  String? set,
  DateTime? until,
});

/// The releases of this device by the id of the set.
class GuestReleases extends Notifier<Map<String, GuestRelease>> {
  static const _key = 'guest_releases';
  static const _path = '/api/ssc/guest-sets';

  @override
  Map<String, GuestRelease> build() {
    final prefs = ref.watch(sharedPreferencesProvider).value;
    try {
      final saved = jsonDecode(prefs?.getString(_key) ?? '{}') as Map;
      return {
        for (final e in saved.entries)
          if (GuestRelease.fromJson((e.value as Map).cast()) case final r
              when r.isOpen(DateTime.now()))
            '${e.key}': r,
      };
    } catch (_) {
      return const {};
    }
  }

  Future<void> _keep(String setlistId, GuestRelease? release) async {
    // A group shows one set at a time.
    final next = {
      for (final e in state.entries)
        if (e.key != setlistId && e.value.group != release?.group) e.key: e.value,
      setlistId: ?release,
    };
    state = next;
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString(
        _key, jsonEncode({for (final e in next.entries) e.key: e.value.toJson()}));
  }

  Future<T> _online<T>(String server, Future<T> Function(ServerApi api) run) =>
      ref
          .read(syncControllerProvider.notifier)
          .online(server, run, thenSync: false);

  /// The set as it is stored, also one of the private library, with its group;
  /// null for one that is only on this device.
  Future<({Setlist set, Workspace group})?> _place(String setlistId) async {
    final db = ref.read(appDatabaseProvider);
    final set = await (db.select(db.setlists)
          ..where((t) => t.id.equals(setlistId)))
        .getSingleOrNull();
    if (set?.serverId == null) return null;
    final group = await (db.select(db.workspaces)
          ..where((t) => t.id.equals(set!.workspaceId)))
        .getSingleOrNull();
    return group?.remoteId == null ? null : (set: set!, group: group!);
  }

  /// Null = the set is on no server.
  Future<GuestState?> ask(String setlistId) async {
    final place = await _place(setlistId);
    if (place == null) return null;
    final Record r;
    try {
      r = await _online(place.set.serverId!,
          (api) => api.call('GET', '$_path/${place.group.remoteId}'));
    } on ServerException catch (e) {
      if (e.problem != SyncProblem.notFound) rethrow;
      return (
        known: false, mode: 'off', allowed: false, release: null, set: null, //
        until: null,
      );
    }
    final there = r['release'] as Map?;
    // Ended elsewhere, or replaced.
    if (state[setlistId] case final mine? when mine.id != there?['id']) {
      await _keep(setlistId, null);
    }
    return (
      known: true,
      mode: '${r['mode']}',
      allowed: r['allowed'] == true,
      release: there?['id'] as String?,
      set: there?['set'] as String?,
      until: _date(there?['until']),
    );
  }

  static DateTime? _date(Object? value) =>
      DateTime.tryParse('${value ?? ''}')?.toLocal();

  Future<List<GuestSong>> _songs(String setlistId, Set<String> left) async => [
        for (final s in await guestSongsOf(ref.read(setlistRepositoryProvider),
            ref.read(songRepositoryProvider), setlistId))
          if (s.shared && !left.contains(s.item)) s,
      ];

  static List<Object?> _body(List<GuestSong> songs, bool chords) =>
      [for (final s in songs) s.toJson(chords: chords)];

  static String _sum(List<Object?> body) => sha256Hex(utf8.encode(jsonEncode(body)));

  /// Releases the set. Sends what is new in it first, or the server would not
  /// know its entries.
  Future<void> release(
    String setlistId, {
    required int hours,
    required bool chords,
    required Set<String> left,
  }) async {
    final server = (await _place(setlistId))?.set.serverId;
    if (server == null) throw const ServerException(SyncProblem.notFound);
    await ref.read(syncControllerProvider.notifier).sync(server);
    final place = await _place(setlistId);
    if (place?.set.remoteId == null) {
      throw const ServerException(SyncProblem.offline);
    }
    final songs = _body(await _songs(setlistId, left), chords);
    final r = await _online(
        server,
        (api) => api.call('POST', _path, {
              'band': place!.group.remoteId,
              'set': place.set.remoteId,
              'hours': hours,
              'chords': chords,
              'songs': songs,
            }));
    await _keep(
      setlistId,
      GuestRelease(
        id: '${r['id']}',
        server: server,
        group: place!.group.id,
        set: place.set.remoteId!,
        url: '${r['url']}',
        until: _date(r['until'])!,
        chords: chords,
        left: left,
        sent: _sum(songs),
      ),
    );
  }

  /// Other settings; the address stays. Without any, only what changed in the
  /// songs is sent, and nothing when nothing did.
  Future<void> change(
    String setlistId, {
    int? hours,
    bool? chords,
    Set<String>? left,
  }) async {
    final now = state[setlistId];
    if (now == null) return;
    final next = now.copyWith(chords: chords, left: left);
    final songs = _body(await _songs(setlistId, next.left), next.chords);
    final sum = _sum(songs);
    if (hours == null && sum == now.sent) {
      if (left != null || chords != null) await _keep(setlistId, next);
      return;
    }
    try {
      final r = await _online(
          now.server,
          (api) => api.call('PATCH', '$_path/${now.id}', {
                'hours': ?hours,
                'chords': next.chords,
                'songs': songs,
              }));
      await _keep(setlistId, next.copyWith(until: _date(r['until']), sent: sum));
    } on ServerException catch (e) {
      if (e.problem == SyncProblem.notFound) await _keep(setlistId, null);
      rethrow;
    }
  }

  /// Ends what the group of the set shows, from whichever device.
  Future<void> end(String setlistId, String id) async {
    final server =
        state[setlistId]?.server ?? (await _place(setlistId))?.set.serverId;
    if (server == null) return;
    try {
      await _online(server, (api) => api.call('DELETE', '$_path/$id'));
    } on ServerException catch (e) {
      // It is over already.
      if (e.problem != SyncProblem.notFound) rethrow;
    }
    if (state[setlistId]?.id == id) await _keep(setlistId, null);
  }

  /// The set is on the stage of this device: guests follow from now on, also
  /// when the connection only comes later.
  Future<void> lead(String setlistId) async {
    final release = state[setlistId];
    if (release == null || !release.isOpen(DateTime.now())) return;
    await ref
        .read(stageLeaderProvider.notifier)
        .start(release.group, set: release.set, patient: true);
    try {
      await change(setlistId);
    } on ServerException {
      // The texts from before stay.
    }
  }
}

final guestReleasesProvider =
    NotifierProvider<GuestReleases, Map<String, GuestRelease>>(
        GuestReleases.new);
