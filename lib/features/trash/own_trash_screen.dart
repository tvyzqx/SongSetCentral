import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/private_library.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/groups/group_screen.dart'
    show confirmDialog;
import 'package:songsetcentral/features/groups/places.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/groups/trash_screen.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/trash/own_trash.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The person's trash: what was deleted on this device, what was deleted of
/// the private library, and the way to the trash of each group.
class OwnTrashScreen extends ConsumerStatefulWidget {
  const OwnTrashScreen({super.key});

  @override
  ConsumerState<OwnTrashScreen> createState() => _OwnTrashScreenState();
}

class _OwnTrashScreenState extends ConsumerState<OwnTrashScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) ref.read(trashSettingsProvider.notifier).clean();
    });
  }

  Future<void> _restore(OwnTrashItem item) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(ownTrashProvider).restore(item);
    messenger.showSnackBar(
        SnackBar(content: Text(l10n.trashRestored(_nameOf(l10n, item)))));
  }

  Future<void> _purge(OwnTrashItem item) async {
    final l10n = context.l10n;
    if (await confirmDialog(context,
        title: l10n.trashForGood,
        body: l10n.trashForGoodText(_nameOf(l10n, item)))) {
      await ref.read(ownTrashProvider).purge([item]);
    }
  }

  Future<void> _empty(List<OwnTrashItem> items) async {
    final l10n = context.l10n;
    if (await confirmDialog(context,
        title: l10n.trashEmptyNow, body: l10n.trashEmptyText(items.length))) {
      await ref.read(ownTrashProvider).purge(items);
    }
  }

  /// Fewer days may end those of things that are here: asks first.
  Future<void> _keep(int days, List<OwnTrashItem> items) async {
    final l10n = context.l10n;
    final settings = ref.read(trashSettingsProvider.notifier);
    final now = DateTime.now();
    final over = items
        .where((i) => settings.endOf(i, days: days)?.isBefore(now) ?? false)
        .length;
    if (over > 0 &&
        !await confirmDialog(context,
            title: l10n.trashForGood, body: l10n.trashEmptyText(over))) {
      return;
    }
    await settings.choose(days);
    await settings.clean();
  }

  static String _kind(AppLocalizations l10n, TrashKind k) => switch (k) {
        TrashKind.song => l10n.trashSong,
        TrashKind.set => l10n.trashSet,
        TrashKind.file => l10n.trashFile,
      };

  static String _nameOf(AppLocalizations l10n, OwnTrashItem i) =>
      i.name.isEmpty ? _kind(l10n, i.kind) : i.name;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final days = ref.watch(trashSettingsProvider);
    final settings = ref.read(trashSettingsProvider.notifier);
    final items = ref.watch(ownTrashItemsProvider).value;
    final format =
        DateFormat.yMMMd(Localizations.localeOf(context).toString());
    String left(OwnTrashItem i) {
      final end = settings.endOf(i);
      if (end == null) return l10n.trashDeletedAt(format.format(i.at));
      final n = end.difference(DateTime.now()).inHours / 24;
      return l10n.trashLeft(n <= 0 ? 0 : n.ceil());
    }

    final groups = byPlace(ref, ref.watch(groupsProvider).value ?? const []);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.trashTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppTokens.space24),
        children: [
          SectionTitle(l10n.trashHere, icon: LucideIcons.smartphone),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space12, vertical: AppTokens.space8),
            child: DropdownButtonFormField<int>(
              // Said no to fewer days: shows again what counts.
              key: ValueKey((days, _asked)),
              initialValue: days,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.trashKeep,
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final n in trashDays)
                  DropdownMenuItem(
                    value: n,
                    child: Text(n == 0 ? l10n.trashNever : l10n.trashDays(n)),
                  ),
              ],
              onChanged: items == null
                  ? null
                  : (n) async {
                      if (n == null || n == days) return;
                      await _keep(n, items);
                      if (mounted) setState(() => _asked++);
                    },
            ),
          ),
          if (items != null && items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppTokens.space12),
              child: Text(l10n.trashHereEmpty),
            ),
          for (final i in items ?? const <OwnTrashItem>[])
            StudioRow(
              key: ValueKey((i.kind, i.id)),
              icon: switch (i.kind) {
                TrashKind.song => LucideIcons.music,
                TrashKind.set => LucideIcons.listMusic,
                TrashKind.file => LucideIcons.paperclip,
              },
              title: _nameOf(l10n, i),
              subtitle: [
                i.kind == TrashKind.file
                    ? l10n.trashFileOf(i.of)
                    : _kind(l10n, i.kind),
                left(i),
              ].join(' · '),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: l10n.trashRestore,
                    icon: const Icon(LucideIcons.undo2),
                    onPressed: () => _restore(i),
                  ),
                  IconButton(
                    tooltip: l10n.trashForGood,
                    icon: const Icon(LucideIcons.trash2),
                    onPressed: () => _purge(i),
                  ),
                ],
              ),
            ),
          if (items != null && items.length > 1)
            Padding(
              padding: const EdgeInsets.all(AppTokens.space12),
              child: OutlinedButton.icon(
                onPressed: () => _empty(items),
                icon: const Icon(LucideIcons.trash2, size: 18),
                label: Text(l10n.trashEmptyNow),
              ),
            ),
          for (final server in ref.watch(serversProvider).value ?? const [])
            _LibraryTrash(key: ValueKey(server.id), server: server.id),
          if (groups.any((p) => p.groups.isNotEmpty)) ...[
            SectionTitle(l10n.trashGroups, icon: LucideIcons.users),
            for (final p in groups)
              for (final g in p.groups)
                StudioRow(
                  icon: LucideIcons.trash2,
                  title: nameInPlace(g.name, p.place),
                  chevron: true,
                  onTap: () => context.push('/collaborate/group/${g.id}/trash'),
                ),
          ],
        ],
      ),
    );
  }

  int _asked = 0;
}

/// What was deleted of the private library on one server; nothing where there
/// is none.
class _LibraryTrash extends ConsumerStatefulWidget {
  const _LibraryTrash({super.key, required this.server});

  final String server;

  @override
  ConsumerState<_LibraryTrash> createState() => _LibraryTrashState();
}

class _LibraryTrashState extends ConsumerState<_LibraryTrash> {
  late Future<List<TrashEntry>?> _entries = _load();
  final Set<String> _busy = {};

  static const _shown = {'songs', 'setlists', 'attachments', 'song_media'};

  Future<List<TrashEntry>?> _load() async {
    final LibraryPlace? place =
        await libraryOn(ref.read(appDatabaseProvider), widget.server);
    if (place == null || !mounted) return null;
    final all = await ref.read(syncControllerProvider.notifier).online(
        widget.server,
        (api) =>
            readTrash(api, place.group, place.organization.remoteId ?? ''),
        thenSync: false);
    return [
      for (final e in all)
        if (_shown.contains(e.collection)) e,
    ];
  }

  Future<void> _restore(TrashEntry e) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy.add(e.id));
    try {
      await restoreTrash(ref, widget.server, e);
      messenger
          .showSnackBar(SnackBar(content: Text(l10n.trashRestored(e.name))));
      if (mounted) setState(() => _entries = _load());
    } catch (error) {
      if (mounted) {
        messenger.showSnackBar(
            SnackBar(content: Text(problemText(context, error))));
      }
    } finally {
      if (mounted) setState(() => _busy.remove(e.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FutureBuilder(
      future: _entries,
      builder: (context, snap) {
        final list = snap.data;
        if (list == null && !snap.hasError) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(l10n.privateLibraryTitle, icon: LucideIcons.library),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppTokens.space12),
              child: PlaceHeading.server(widget.server),
            ),
            Padding(
              padding: const EdgeInsets.all(AppTokens.space12),
              child: Text(snap.hasError
                  ? problemText(context, snap.error!)
                  : list!.isEmpty
                      ? l10n.trashEmpty
                      : l10n.trashServerDays),
            ),
            if (snap.hasError)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => setState(() => _entries = _load()),
                  child: Text(l10n.trashAgain),
                ),
              ),
            for (final e in list ?? const <TrashEntry>[])
              TrashRow(
                entry: e,
                busy: _busy.contains(e.id),
                onRestore: () => _restore(e),
              ),
          ],
        );
      },
    );
  }
}
