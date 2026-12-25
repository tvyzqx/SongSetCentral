import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/server_repository.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/connect_screen.dart';
import 'package:songsetcentral/features/groups/group_dialogs.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/data/version_rights.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Everything shared: the servers with their organizations and groups, what
/// needs attention, and the ways to rehearsals, polls, setlists and events.
class WorkspacesScreen extends ConsumerWidget {
  const WorkspacesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final servers = ref.watch(serversProvider);
    final notices = ref.watch(syncNoticesProvider).value ?? const [];
    final list = servers.value ?? const <Server>[];
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.collaborateTitle),
        actions: [
          IconButton(
            tooltip: l10n.rehearsalsTitle,
            icon: const Icon(LucideIcons.clipboardList),
            onPressed: () => context.push('/collaborate/rehearsals'),
          ),
          IconButton(
            tooltip: l10n.pollsTitle,
            icon: const Icon(LucideIcons.calendarCheck),
            onPressed: () => context.push('/collaborate/polls'),
          ),
          IconButton(
            tooltip: l10n.setlistsTitle,
            icon: const Icon(LucideIcons.listMusic),
            onPressed: () => context.push('/collaborate/setlists'),
          ),
          IconButton(
            tooltip: l10n.eventsTitle,
            icon: const Icon(LucideIcons.calendarDays),
            onPressed: () => context.push('/collaborate/events'),
          ),
        ],
      ),
      body: servers.isLoading && !servers.hasValue
          ? const LoadingState()
          : list.isEmpty && notices.isEmpty
              ? EmptyState(
                  icon: LucideIcons.users,
                  svgAsset: 'assets/images/brand_mark.svg',
                  title: l10n.zentraleIntroTitle,
                  message: l10n.zentraleIntroBody,
                  actionLabel: l10n.zentraleConnect,
                  onAction: () => context.push('/collaborate/connect'),
                )
              : RefreshIndicator(
                  onRefresh: () =>
                      ref.read(syncControllerProvider.notifier).syncAll(),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(AppTokens.space16,
                        AppTokens.space8, AppTokens.space16, 96),
                    children: [
                      for (final n in notices) _NoticeCard(notice: n),
                      for (final (i, s) in list.indexed)
                        _ServerSection(
                          server: s,
                          onMoveUp: i == 0
                              ? null
                              : () {
                                  final ids = [for (final x in list) x.id];
                                  ids
                                    ..removeAt(i)
                                    ..insert(i - 1, s.id);
                                  ref
                                      .read(serverRepositoryProvider)
                                      .reorder(ids);
                                },
                        ),
                      if (webServerUrl == null)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            onPressed: () =>
                                context.push('/collaborate/connect'),
                            icon: const Icon(LucideIcons.plus, size: 18),
                            label: Text(l10n.zentraleAdd),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}

class _NoticeCard extends ConsumerWidget {
  const _NoticeCard({required this.notice});

  final AppNotification notice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = ServerRepository.noticeArgs(notice);
    final song = args['song'];
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space12),
      child: GlassCard(
        onTap: song is String ? () => context.push('/songs/$song') : null,
        child: Row(
          children: [
            Icon(LucideIcons.info, color: context.palette.warning),
            const SizedBox(width: AppTokens.space12),
            Expanded(child: Text(noticeText(context, notice))),
            TextButton(
              onPressed: () =>
                  ref.read(serverRepositoryProvider).dismissNotice(notice.id),
              child: Text(context.l10n.dismiss),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServerSection extends ConsumerWidget {
  const _ServerSection({required this.server, required this.onMoveUp});

  final Server server;
  final VoidCallback? onMoveUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state =
        ref.watch(syncControllerProvider)[server.id] ?? const SyncState();
    final organizations = [
      for (final o in ref.watch(organizationsProvider).value ?? const <Organization>[])
        if (o.serverId == server.id) o,
    ];
    final groups = ref.watch(groupsProvider).value ?? const <Workspace>[];
    final failed = server.lastError != null && !state.running;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(server.name,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                    ),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        serverStatusText(context, server,
                            running: state.running, waiting: state.waiting),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: failed
                              ? context.palette.warning
                              : context.palette.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (server.lastError == 'signedOut')
                TextButton(
                  onPressed: () => context.push(
                      '/collaborate/connect?server=${Uri.encodeQueryComponent(server.url)}'),
                  child: Text(l10n.accountSignIn),
                )
              else
                IconButton(
                  tooltip: l10n.syncNow,
                  onPressed: state.running
                      ? null
                      : () => ref
                          .read(syncControllerProvider.notifier)
                          .sync(server.id),
                  icon: const Icon(LucideIcons.refreshCw, size: 18),
                ),
              _ServerMenu(server: server, onMoveUp: onMoveUp),
            ],
          ),
          for (final o in organizations) ...[
            const SizedBox(height: AppTokens.space8),
            if (organizations.length > 1 || o.name != server.name)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppTokens.space4),
                child: Text(o.name, style: theme.textTheme.titleSmall),
              ),
            for (final g in groups)
              if (g.organizationId == o.id && (g.myRole != null || o.myRole == 'admin'))
                Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.space8),
                  child: _GroupTile(group: g, organization: o),
                ),
            if (o.myRole == 'admin')
              Wrap(
                spacing: AppTokens.space8,
                children: [
                  TextButton.icon(
                    onPressed: () => createGroupDialog(context, ref, o),
                    icon: const Icon(LucideIcons.plus, size: 18),
                    label: Text(l10n.groupCreate),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        context.push('/collaborate/organization/${o.id}'),
                    icon: const Icon(LucideIcons.users, size: 18),
                    label: Text(l10n.organizationPeople),
                  ),
                ],
              ),
          ],
          if (organizations.isEmpty &&
              server.lastSyncAt != null &&
              server.lastError == null)
            TextButton.icon(
              onPressed: () => createOrganizationDialog(context, ref, server),
              icon: const Icon(LucideIcons.plus, size: 18),
              label: Text(l10n.organizationCreate),
            ),
        ],
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.group, required this.organization});

  final Workspace group;
  final Organization organization;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      onTap: () => context.push('/collaborate/group/${group.id}'),
      child: Row(
        children: [
          Icon(LucideIcons.users, color: theme.colorScheme.primary),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(group.name,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                Text(
                  [
                    groupKindName(context, group.kind),
                    leadsGroup(group, organization) && group.myRole == null
                        ? context.l10n.roleAdmin
                        : groupRoleName(context, group.myRole),
                  ].join(' · '),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: context.palette.muted),
                ),
              ],
            ),
          ),
          const Icon(LucideIcons.chevronRight, size: 18),
        ],
      ),
    );
  }
}

class _ServerMenu extends ConsumerWidget {
  const _ServerMenu({required this.server, required this.onMoveUp});

  final Server server;
  final VoidCallback? onMoveUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final repo = ref.read(serverRepositoryProvider);
    return PopupMenuButton<VoidCallback>(
      onSelected: (run) => run(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: () async {
            final name = await textDialog(context,
                title: l10n.zentraleRename, initial: server.name);
            if (name != null) await repo.rename(server.id, name);
          },
          child: Text(l10n.zentraleRename),
        ),
        if (onMoveUp != null)
          PopupMenuItem(value: onMoveUp, child: Text(l10n.zentraleMoveUp)),
        if (server.lastError != 'signedOut')
          PopupMenuItem(
            value: () => repo.signOut(server.id),
            child: Text(l10n.zentraleSignOut),
          ),
        PopupMenuItem(
          value: () => _remove(context, ref),
          child: Text(l10n.zentraleRemove),
        ),
      ],
    );
  }

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final unsent = await ref.read(serverRepositoryProvider).unsent(server.id);
    if (!context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.zentraleRemoveTitle(server.name)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.zentraleRemoveBody),
              if (unsent.isNotEmpty) ...[
                const SizedBox(height: AppTokens.space12),
                Text(l10n.zentraleRemoveUnsent,
                    style: TextStyle(color: Theme.of(context).colorScheme.error)),
                for (final name in unsent) Text('• $name'),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.zentraleRemove),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(syncControllerProvider.notifier).remove(server.id);
    }
  }
}
