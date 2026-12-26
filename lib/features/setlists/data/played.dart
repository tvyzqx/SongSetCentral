import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';

/// How often a song was in a past set, and when last.
class Played {
  const Played(this.times, this.last);

  final int times;
  final DateTime last;

  /// Higher = a better idea for the next set: played often, but not lately.
  double worth(DateTime now) =>
      max(0, now.difference(last).inDays) * log(1 + times);
}

/// By song. A set counts from the day after its date; without a date of its
/// own that of its event counts. A song played twice in a set counts once.
final playedProvider = StreamProvider<Map<String, Played>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.customSelect(
    'SELECT i.song_id AS song, s.id AS set_id, '
    'COALESCE(s.gig_date, e.starts_at) AS day '
    'FROM setlist_items i '
    'JOIN setlists s ON s.id = i.setlist_id '
    'LEFT JOIN events e ON e.id = s.event_id AND e.deleted = 0 '
    'WHERE i.song_id IS NOT NULL AND i.deleted = 0 AND s.deleted = 0 '
    'AND s.template = 0 AND day IS NOT NULL '
    'GROUP BY i.song_id, s.id',
    readsFrom: {db.setlistItems, db.setlists, db.events},
  ).watch().map((rows) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final result = <String, Played>{};
    for (final r in rows) {
      final day = r.read<DateTime>('day');
      if (!day.isBefore(today)) continue;
      final id = r.read<String>('song');
      final before = result[id];
      result[id] = Played(
        (before?.times ?? 0) + 1,
        before == null || day.isAfter(before.last) ? day : before.last,
      );
    }
    return result;
  });
});

/// [songs] as ideas for the next set: often played but not lately first, then
/// those never played, at the end those of the last evening.
List<Song> suggested(List<Song> songs, Map<String, Played> played,
    {DateTime? now}) {
  final at = now ?? DateTime.now();
  final last = [
    for (final s in songs) ?played[s.id]?.last,
  ].fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);
  int rank(Song s) => switch (played[s.id]) {
        null => 1,
        final p => p.last == last ? 2 : 0,
      };
  return [...songs]..sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      if (byRank != 0) return byRank;
      final byWorth = (played[b.id]?.worth(at) ?? 0)
          .compareTo(played[a.id]?.worth(at) ?? 0);
      return byWorth != 0
          ? byWorth
          : a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
}

List<Song> oftenFirst(List<Song> songs, Map<String, Played> played) =>
    [...songs]..sort((a, b) {
        final n = (played[b.id]?.times ?? 0).compareTo(played[a.id]?.times ?? 0);
        return n != 0
            ? n
            : a.title.toLowerCase().compareTo(b.title.toLowerCase());
      });

/// Longest ago first; those never played at the end.
List<Song> longAgoFirst(List<Song> songs, Map<String, Played> played) {
  final never = DateTime(9999);
  return [...songs]..sort((a, b) {
      final n = (played[a.id]?.last ?? never)
          .compareTo(played[b.id]?.last ?? never);
      return n != 0
          ? n
          : a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
}
