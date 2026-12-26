import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/song_detail_screen.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// A song of a set: the reader of the library with the version the entry has.
/// What is changed here counts for this set only.
class SetlistSongScreen extends ConsumerStatefulWidget {
  const SetlistSongScreen({
    super.key,
    required this.setlistId,
    required this.itemId,
  });

  final String setlistId;
  final String itemId;

  @override
  ConsumerState<SetlistSongScreen> createState() => _SetlistSongScreenState();
}

class _SetlistSongScreenState extends ConsumerState<SetlistSongScreen> {
  bool _asked = false;

  /// Entries from before sets had versions get theirs when they are opened.
  void _ensure(SetlistItem item) {
    if (_asked) return;
    _asked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(setlistRepositoryProvider).ownVersion(item.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final set = ref.watch(setlistProvider(widget.setlistId));
    final items = ref.watch(setlistItemsProvider(widget.setlistId));
    final item =
        items.value?.where((i) => i.id == widget.itemId).firstOrNull;
    if (set.value == null || item?.songId == null) {
      return Scaffold(
        appBar: AppBar(),
        body: set.isLoading || items.isLoading
            ? const LoadingState()
            : EmptyState(
                icon: Icons.music_off, title: context.l10n.setlistUnknownSong),
      );
    }
    final edit = ref.watch(setlistEditableProvider(widget.setlistId));
    if (edit) _ensure(item!);
    return SongDetailScreen(
      songId: item!.songId!,
      entry: (
        request: songRequest(item.songId!,
            version: item.versionId, keyOverride: item.keyOverride),
        setId: widget.setlistId,
        itemId: item.id,
        setName: set.value!.name,
        edit: edit,
      ),
    );
  }
}
