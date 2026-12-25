import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';

/// The set shown on Home: the next one that is dated today or later; without
/// such a date the one changed last, a pinned one first.
Setlist? currentSetlist(List<Setlist> sets, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final coming = [
    for (final s in sets)
      if (s.gigDate != null && !s.gigDate!.isBefore(today)) s,
  ]..sort((a, b) => a.gigDate!.compareTo(b.gigDate!));
  if (coming.isNotEmpty) return coming.first;
  final pinned = [for (final s in sets) if (s.pinned) s];
  final changed = [...pinned.isEmpty ? sets : pinned]..sort((a, b) =>
      (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)));
  return changed.firstOrNull;
}

final currentSetlistProvider = Provider<Setlist?>((ref) => currentSetlist(
      ref.watch(activeSetlistsProvider),
      DateTime.now(),
    ));
