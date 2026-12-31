import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:songsetcentral/features/songs/data/sheet_source.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

/// Opens a song from a list. One that has nothing but pages, a PDF or
/// pictures, fills the screen at once; its own page is behind it.
Future<void> openSong(BuildContext context, WidgetRef ref, String id) async {
  final repo = ref.read(songRepositoryProvider);
  final song = await repo.getSong(id);
  final pages = song != null &&
      onlyPages(song) &&
      sheetsOf(await repo.attachmentsOf(id)).isNotEmpty;
  if (!context.mounted) return;
  context.push('/songs/$id');
  if (pages) context.push('/songs/$id/stage');
}
