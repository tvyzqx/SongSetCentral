import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/record_mapping.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// One deleted thing on the server.
class TrashEntry {
  const TrashEntry(this.collection, this.record, this.name);

  final String collection;
  final Record record;
  final String name;

  String get id => record['id']! as String;
  DateTime? get at => parseServerDate(record['deleted_at']);
}

/// What a group can bring back, the latest first. The server only gives out
/// what the person may see, and checks again whether they may restore it.
Future<List<TrashEntry>> readTrash(
    ServerApi api, Workspace group, String organization) async {
  final out = <TrashEntry>[];
  Future<void> read(String collection, String scope, String field) async {
    try {
      final list = await api.list(
        collection,
        filter: '$scope && deleted = true && purged = false',
        params: {'band': group.remoteId, 'org': organization},
        sort: '-deleted_at',
      );
      for (final r in list) {
        // They come and go with their set.
        if (r['in_set'] == true) continue;
        final name = text(r[field]);
        out.add(TrashEntry(collection, r, name));
      }
    } on ServerException catch (e) {
      // Earlier servers have no dates; not everybody sees everything.
      if (e.problem != SyncProblem.notFound &&
          e.problem != SyncProblem.forbidden) {
        rethrow;
      }
    }
  }

  await read('setlists', 'band = {:band}', 'name');
  await read('song_versions', 'band = {:band}', 'name');
  await read('events', 'band = {:band}', 'title');
  await read('rehearsals', 'band = {:band}', 'title');
  await read('polls', 'band = {:band}', 'title');
  await read('posts', 'band = {:band}', 'title');
  await read('song_media', 'band = {:band}', 'name');
  await read('songs', 'organization = {:org}', 'title');
  await read('attachments', 'organization = {:org}', 'name');
  out.sort((a, b) =>
      (b.at ?? DateTime(2000)).compareTo(a.at ?? DateTime(2000)));
  return out;
}

/// Brings [e] back on its server, and then here.
Future<void> restoreTrash(WidgetRef ref, String serverId, TrashEntry e) async {
  final sync = ref.read(syncControllerProvider.notifier);
  await sync.online(
    serverId,
    (api) => api.update(e.collection, e.id,
        {'deleted': false, 'revision': e.record['revision']}),
    thenSync: false,
  );
  await sync.sync(serverId);
}

/// One thing in the trash of a server.
class TrashRow extends StatelessWidget {
  const TrashRow({
    super.key,
    required this.entry,
    required this.busy,
    required this.onRestore,
  });

  final TrashEntry entry;
  final bool busy;
  final VoidCallback onRestore;

  static IconData _icon(String collection) => switch (collection) {
        'songs' => LucideIcons.music,
        'setlists' => LucideIcons.listMusic,
        'attachments' => LucideIcons.paperclip,
        'song_versions' => LucideIcons.layers,
        'polls' => LucideIcons.calendarCheck,
        'rehearsals' => LucideIcons.clipboardList,
        'posts' => LucideIcons.megaphone,
        'song_media' => LucideIcons.music,
        _ => LucideIcons.calendar,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final format =
        DateFormat.yMMMd(Localizations.localeOf(context).toString());
    String kind(String c) => switch (c) {
          'songs' => l10n.trashSong,
          'setlists' => l10n.trashSet,
          'attachments' => l10n.trashFile,
          'song_versions' => l10n.trashVersion,
          'polls' => l10n.trashPoll,
          'rehearsals' => l10n.trashRehearsal,
          'posts' => l10n.trashPost,
          'song_media' => l10n.mediaAudio,
          _ => l10n.trashDate,
        };
    final e = entry;
    return StudioRow(
      icon: _icon(e.collection),
      title: e.name.isEmpty ? kind(e.collection) : e.name,
      subtitle: [
        kind(e.collection),
        if (e.at case final at?) l10n.trashDeletedAt(format.format(at)),
      ].join(' · '),
      trailing: busy
          ? const SizedBox.square(
              dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
          : IconButton(
              tooltip: l10n.trashRestore,
              icon: const Icon(LucideIcons.undo2),
              onPressed: onRestore,
            ),
    );
  }
}

/// The trash of a group: what was deleted in the last 30 days, to bring back.
class TrashScreen extends ConsumerStatefulWidget {
  const TrashScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends ConsumerState<TrashScreen> {
  Future<List<TrashEntry>>? _entries;
  final Set<String> _busy = {};

  Workspace? get _group => ref
      .read(groupsProvider)
      .value
      ?.where((g) => g.id == widget.groupId)
      .firstOrNull;

  Future<List<TrashEntry>> _load(Workspace group, Organization org) => ref
      .read(syncControllerProvider.notifier)
      .online(group.serverId!,
          (api) => readTrash(api, group, org.remoteId ?? ''),
          thenSync: false);

  Future<void> _restore(TrashEntry e) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final group = _group;
    if (group == null) return;
    setState(() => _busy.add(e.id));
    try {
      await restoreTrash(ref, group.serverId!, e);
      messenger.showSnackBar(
          SnackBar(content: Text(l10n.trashRestored(e.name))));
      if (!mounted) return;
      setState(() => _entries = null);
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
    ref.watch(groupsProvider);
    final group = _group;
    final org = ref.watch(organizationProvider(group?.organizationId));
    if (group != null && org != null) _entries ??= _load(group, org);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.trashTitle)),
      body: group == null || org == null
          ? const LoadingState()
          : FutureBuilder<List<TrashEntry>>(
              future: _entries,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const LoadingState();
                }
                if (snap.hasError) {
                  return EmptyState(
                    icon: LucideIcons.wifiOff,
                    title: problemText(context, snap.error!),
                    actionLabel: l10n.trashAgain,
                    onAction: () => setState(() => _entries = null),
                  );
                }
                final list = snap.data!;
                if (list.isEmpty) {
                  return EmptyState(
                    icon: LucideIcons.trash2,
                    title: l10n.trashEmpty,
                    message: l10n.trashHint,
                  );
                }
                return ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppTokens.space12),
                      child: Text(l10n.trashHint),
                    ),
                    for (final e in list)
                      TrashRow(
                        entry: e,
                        busy: _busy.contains(e.id),
                        onRestore: () => _restore(e),
                      ),
                  ],
                );
              },
            ),
    );
  }
}
