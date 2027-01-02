import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/sync/private_library.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/info_pill.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/groups/local_group_dialogs.dart';
import 'package:songsetcentral/features/groups/places.dart';
import 'package:songsetcentral/features/groups/report_dialog.dart';
import 'package:songsetcentral/features/groups/share_song_dialog.dart';
import 'package:songsetcentral/features/practice/data/practice_list.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart';
import 'package:songsetcentral/features/songs/copy_to_mine.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/features/songs/data/edition_providers.dart';
import 'package:songsetcentral/features/songs/data/score_save.dart'
    show firstValue;
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/widgets/song_versions_tab.dart';
import 'package:songsetcentral/features/songs/widgets/keep_copy_row.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

// What can be done with a song, for the library's menu, its details and the
// reader.

/// Opens the editor for what is shown: the version in use, else the song,
/// else — it belongs to the group — a version of one's own.
void editSong(BuildContext context, WidgetRef ref, String songId,
    {SongRequest? request}) {
  final view = ref
      .read(songVersionViewProvider(request ?? songRequest(songId)))
      .value;
  if (view == null) return;
  if (view.version case final version?) {
    context.push('/songs/$songId/version/${version.id}');
  } else if (ref.read(songEditableProvider(view.original))) {
    context.push('/songs/$songId/edit');
  } else {
    createVersionDialog(context, ref, view.original);
  }
}

/// Asks, then deletes; true when the song is gone.
Future<bool> deleteSong(
    BuildContext context, WidgetRef ref, String songId) async {
  final l10n = context.l10n;
  final repo = ref.read(songRepositoryProvider);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.songDeleteConfirmTitle),
      content: Text(l10n.songDeleteConfirmMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.songCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.songDelete),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;
  await repo.deleteSong(songId);
  return true;
}

/// Asks, then takes a joined song apart again.
Future<void> takeSongApart(
    BuildContext context, WidgetRef ref, String songId) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final joiner = ref.read(songJoinerProvider);
  final merge = await joiner.mergeOf(songId);
  if (merge == null || !context.mounted) return;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.joinTakeApartTitle),
      content: Text(merge.undoJson == null
          ? l10n.joinTakeApartOne
          : l10n.joinTakeApartTwo),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.songCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.joinTakeApart),
        ),
      ],
    ),
  );
  if (ok != true) return;
  await joiner.takeApart(songId);
  messenger.showSnackBar(SnackBar(content: Text(l10n.joinTakenApart)));
}

/// Adds the song to the personal practice list or takes it off.
Future<void> togglePractice(
    BuildContext context, WidgetRef ref, String songId) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final repo = ref.read(practiceListRepositoryProvider);
  final there =
      ref.read(practiceSongIdsProvider).value?.contains(songId) ?? false;
  await (there ? repo.remove(songId) : repo.add([songId]));
  messenger.showSnackBar(SnackBar(
      content: Text(there ? l10n.practiceListRemoved : l10n.practiceListAdded)));
}

/// A set that [songs] may be added to, and which of their editions go into it:
/// a group gets its own.
/// [has]: for each of the songs, how often the set has it already.
typedef SetChoice = ({
  Setlist set,
  String place,
  List<String> songs,
  List<int> has,
});

/// The sets all of [songs] may be added to: personal ones, and those of the
/// groups the person plans for that have the songs, as they are or as an
/// edition of them. Under their places. Asked of the database itself: a stream
/// nobody listens to stands still, so waiting for it never ends.
Future<List<SetChoice>> setlistsForSongs(
    WidgetRef ref, List<Song> songs) async {
  final sets = await ref.read(setlistRepositoryProvider).setlists();
  await loadGroups(ref);
  final open = ref.listenManual(editionsProvider, (_, _) {});
  try {
    await firstValue(ref, songsStreamProvider);
    final editions = ref.read(editionsProvider);
    // Of each song the one that each group has.
    final there = <Map<String, String>>[];
    for (final song in songs) {
      final own = ref.read(editionOfProvider(song.id))?.own;
      final has = <String, String>{};
      for (final s in [
        song,
        ?own,
        for (final e in editions[own?.id ?? song.id] ?? const <EditionView>[])
          e.song,
      ]) {
        for (final g in await firstValue(ref, songGroupsProvider(s.asOwn))) {
          has.putIfAbsent(g.id, () => s.id);
        }
      }
      there.add(has);
    }
    final own = [
      for (final s in sets.map((s) => s.asOwn))
        if (!s.archived && !s.template) s,
    ];
    final planned = [
      for (final g in ref.read(setlistGroupsProvider))
        if (there.every((has) => has.containsKey(g.id))) g,
    ];
    final has = <(String, String), int>{};
    for (final i in await ref
        .read(setlistRepositoryProvider)
        .entriesOf([for (final s in own) s.id])) {
      if (i.songId case final song?) {
        has.update((i.setlistId, song), (n) => n + 1, ifAbsent: () => 1);
      }
    }
    SetChoice choice(Setlist s, String place, List<String> songs) => (
          set: s,
          place: place,
          songs: songs,
          has: [for (final id in songs) has[(s.id, id)] ?? 0],
        );
    return [
      for (final s in own)
        if (s.serverId == null) choice(s, '', [for (final x in songs) x.id]),
      for (final p in byPlace(ref, planned))
        for (final g in p.groups)
          for (final s in own)
            if (s.serverId != null && s.workspaceId == g.id)
              choice(s, nameInPlace(g.name, p.place),
                  [for (final has in there) has[g.id]!]),
    ];
  } finally {
    open.close();
  }
}

/// That a set has some of the songs already; null when it has none.
String? _hasLine(AppLocalizations l10n, List<int> has) {
  final n = has.where((n) => n > 0).length;
  if (n == 0) return null;
  return has.length == 1
      ? l10n.setHas(has.single)
      : l10n.setHasSome(n, has.length);
}

/// Only says so: some songs are played twice.
class AlreadyIn extends StatelessWidget {
  const AlreadyIn(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(
          children: [
            Icon(LucideIcons.check,
                size: 14, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 4),
            Flexible(
              child: Text(text,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary)),
            ),
          ],
        ),
      );
}

/// Lets the person choose one of the sets for [songs], or begin a new one; with
/// the songs to put into it.
Future<({String id, String name, List<String> songs})?> chooseSetlist(
    BuildContext context, WidgetRef ref, List<Song> songs) async {
  final sets = await setlistsForSongs(ref, songs);
  if (!context.mounted) return null;
  final l10n = context.l10n;
  final none = (id: '', name: '', songs: [for (final s in songs) s.id]);
  final chosen =
      await showDialog<({String id, String name, List<String> songs})>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(l10n.songAddToSet),
      children: [
        for (final s in sets)
          SimpleDialogOption(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            onPressed: () => Navigator.pop(
                context, (id: s.set.id, name: s.set.name, songs: s.songs)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.set.name),
                Consumer(builder: (context, ref, _) {
                  final place = s.place.isNotEmpty
                      ? s.place
                      : placeLine(context, ref, LocalKind.set, s.set.id,
                              s.set.workspaceId) ??
                          l10n.dateOnlyMe;
                  return Text(
                    place,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: context.palette.muted),
                  );
                }),
                if (_hasLine(l10n, s.has) case final line?) AlreadyIn(line),
              ],
            ),
          ),
        SimpleDialogOption(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          onPressed: () => Navigator.pop(context, none),
          child: Row(
            children: [
              const Icon(LucideIcons.plus, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(l10n.setlistCreate)),
            ],
          ),
        ),
      ],
    ),
  );
  if (chosen == null || chosen.id.isNotEmpty || !context.mounted) return chosen;
  final name = await promptSetlistName(context);
  if (name == null || name.isEmpty) return null;
  final id =
      await ref.read(setlistRepositoryProvider).createSetlist(name: name);
  return (id: id, name: name, songs: none.songs);
}

/// Adds a song to a set, with the version and the capo it is played with now.
Future<void> addSongToSet(WidgetRef ref, String setId, String songId) async {
  final view = await ref.read(songViewProvider(songId).future);
  await ref
      .read(setlistRepositoryProvider)
      .addSong(setId, songId, capo: view.capo);
}

/// Lets the version of a set begin again as the original or as another
/// version of the song.
Future<void> startSetVersionFrom(BuildContext context, WidgetRef ref,
    String songId, String itemId) async {
  final l10n = context.l10n;
  final repo = ref.read(setlistRepositoryProvider);
  final versions = [
    for (final v in await ref.read(songRepositoryProvider).getVersions(songId))
      if (!v.inSet) v,
  ];
  if (!context.mounted) return;
  final chosen = await showDialog<(SongVersion?,)>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(l10n.setVersionFrom),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Text(l10n.setVersionFromHint),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, (null,)),
          child: Text(l10n.versionOriginal),
        ),
        for (final v in versions)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, (v,)),
            child: Text(v.name),
          ),
      ],
    ),
  );
  if (chosen == null) return;
  await repo.ownVersion(itemId, from: chosen.$1, fresh: true);
}

Future<void> addToSetlist(
    BuildContext context, WidgetRef ref, Song song) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final set = await chooseSetlist(context, ref, [song]);
  if (set == null) return;
  await addSongToSet(ref, set.id, set.songs.single);
  messenger
      .showSnackBar(SnackBar(content: Text(l10n.songAddedToSet(set.name))));
}

/// Chooses how well the song is known.
Future<void> chooseMastery(
    BuildContext context, WidgetRef ref, Song song) async {
  final repo = ref.read(songRepositoryProvider);
  final level = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(context.l10n.songMastery),
      children: [
        for (final l in masteryLevels)
          ListTile(
            onTap: () => Navigator.pop(context, l),
            leading: Icon(l == song.masteryLevel
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked),
            title: Text(masteryLabel(context, l)),
          ),
      ],
    ),
  );
  if (level != null) await repo.setMastery(song.id, level);
}

/// Whether [song] is on a server where others see it, so that it can be
/// reported to its operator.
bool songReportable(Song? song) =>
    song?.serverId != null && song?.remoteId != null && !song!.isPersonal;

Future<void> reportSong(BuildContext context, WidgetRef ref, Song song) =>
    reportContent(context, ref,
        serverId: song.serverId!,
        collection: 'songs',
        record: song.remoteId!,
        title: song.title);

/// The menu of a song in the library.
Future<void> showSongMenu(
    BuildContext context, WidgetRef ref, Song song) async {
  final l10n = context.l10n;
  final run = await showModalBottomSheet<VoidCallback>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) => Consumer(builder: (sheet, watch, _) {
      final original =
          watch.watch(originalSongProvider(song.id)).value ?? song;
      final editable = watch.watch(songEditableProvider(original));
      final targets = watch.watch(songTargetsProvider);
      final practicing =
          watch.watch(practiceSongIdsProvider).value?.contains(song.id) ??
              false;
      // The menu closes first; the page below carries on.
      Widget entry(IconData icon, String label, VoidCallback action) =>
          ListTile(
            leading: Icon(icon),
            title: Text(label),
            onTap: () => Navigator.pop(sheet, action),
          );
      watch.watch(songVersionViewProvider(songRequest(song.id)));
      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SectionTitle(song.title),
              entry(LucideIcons.info, l10n.songMetadata,
                  () => context.push('/songs/${song.id}/details')),
              entry(LucideIcons.pencil, l10n.songEdit,
                  () => editSong(context, ref, song.id)),
              entry(
                LucideIcons.target,
                practicing ? l10n.practiceListRemove : l10n.practiceListAdd,
                () => togglePractice(context, ref, song.id),
              ),
              entry(LucideIcons.listPlus, l10n.songAddToSet,
                  () => addToSetlist(context, ref, original)),
              if (original.serverId == null)
                entry(
                    localPlaceIcon,
                    l10n.localManage,
                    () => chooseLocalGroups(
                        context, ref, LocalKind.song, [song.id])),
              if (original.serverId != null ? editable : targets.isNotEmpty)
                entry(
                  LucideIcons.users,
                  original.serverId != null
                      ? l10n.shareChange
                      : l10n.shareWithGroup,
                  () => shareSongDialog(context, ref, original),
                ),
              if (watch.watch(editionOfProvider(song.id)) case final e?)
                entry(LucideIcons.check, l10n.copyIsHere,
                    () => context.push('/songs/${e.own.id}'))
              else if (original.serverId != null &&
                  watch.watch(songCopyableProvider(original)))
                entry(LucideIcons.copy, l10n.copyToPersonal,
                    () => copyToMine(context, ref, [song.id])),
              // Who may not edit it has no other place for this.
              if (!editable &&
                  watch.watch(editionOfProvider(song.id)) == null &&
                  watch.watch(songCopyableProvider(original)))
                entry(LucideIcons.copy, l10n.keepTitle,
                    () => keepCopyDialog(context, ref, original)),
              if (songReportable(original))
                entry(LucideIcons.flag, l10n.reportContent,
                    () => reportSong(context, ref, original)),
              if (editable)
                entry(LucideIcons.trash2, l10n.songDelete,
                    () => deleteSong(context, ref, song.id)),
            ],
          ),
        ),
      );
    }),
  );
  if (run != null && context.mounted) run();
}
