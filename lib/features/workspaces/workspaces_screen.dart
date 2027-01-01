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
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/board.dart';
import 'package:songsetcentral/features/groups/data/groups_area.dart';
import 'package:songsetcentral/features/groups/data/local_group_content.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/groups/group_dialogs.dart';
import 'package:songsetcentral/features/groups/group_screen.dart';
import 'package:songsetcentral/features/groups/legal_links.dart';
import 'package:songsetcentral/features/groups/local_group_dialogs.dart';
import 'package:songsetcentral/features/groups/places.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/data/version_rights.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The groups by where they are: those on this device, then the servers with
/// their organizations and groups. Also what needs attention, and the ways to
/// events, rehearsals and polls.
class WorkspacesScreen extends ConsumerWidget {
  const WorkspacesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final servers = ref.watch(serversProvider);
    final notices = ref.watch(syncNoticesProvider).value ?? const [];
    final list = servers.value ?? const <Server>[];
    final connected = ref.watch(groupsAreaProvider);
    void connect() => context.push('/collaborate/connect');
    return Scaffold(
      appBar: areaHeader(
        context,
        l10n.navGroups,
        actions: [
          if (webServerUrl == null)
            IconButton(
              tooltip: l10n.zentraleAdd,
              icon: const Icon(LucideIcons.plus),
              onPressed: connect,
            ),
        ],
      ),
      body: servers.isLoading && !servers.hasValue
          ? const LoadingState()
          : RefreshIndicator(
              onRefresh: () {
                ref.invalidate(openTermsProvider);
                return ref.read(syncControllerProvider.notifier).syncAll();
              },
              child: ListView(
                padding: const EdgeInsets.only(bottom: AppTokens.space24),
                children: [
                  for (final n in notices) _NoticeCard(notice: n),
                  const _LocalSection(),
                  if (connected && list.isEmpty)
                    EmptyState(
                      icon: LucideIcons.users,
                      title: l10n.zentraleIntroTitle,
                      message: l10n.zentraleIntroBody,
                      actionLabel: l10n.zentraleConnect,
                      onAction: connect,
                    ),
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
                              ref.read(serverRepositoryProvider).reorder(ids);
                            },
                    ),
                  if (list.isNotEmpty) const _InvitationCard(),
                  SectionTitle(l10n.groupsPlanning, icon: LucideIcons.calendar),
                  for (final (icon, title, path) in [
                    (LucideIcons.calendarDays, l10n.eventsTitle, 'events'),
                    (
                      LucideIcons.clipboardList,
                      l10n.rehearsalsTitle,
                      'rehearsals'
                    ),
                    (LucideIcons.calendarCheck, l10n.pollsTitle, 'polls'),
                  ])
                    StudioRow(
                      icon: icon,
                      title: title,
                      chevron: true,
                      onTap: () => context.push('/collaborate/$path'),
                    ),
                  if (!connected) ...[
                    const Divider(),
                    StudioRow(
                      icon: LucideIcons.cloud,
                      title: l10n.serverConnect,
                      subtitle: l10n.serverConnectHint,
                      chevron: true,
                      onTap: connect,
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

/// The groups on this device.
class _LocalSection extends ConsumerWidget {
  const _LocalSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final groups = ref.watch(localGroupsProvider).value ?? const <LocalGroup>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(l10n.localHere, icon: localPlaceIcon),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
          child: Text(
            groups.isEmpty ? l10n.localIntro : l10n.localHereHint,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: context.palette.muted),
          ),
        ),
        for (final g in groups) _LocalTile(group: g),
        TextButton.icon(
          onPressed: () async {
            final id = await createLocalGroup(context, ref);
            if (id != null && context.mounted) {
              await context.push('/collaborate/local/$id');
            }
          },
          icon: const Icon(LucideIcons.plus, size: 18),
          label: Text(l10n.localCreate),
        ),
      ],
    );
  }
}

class _LocalTile extends ConsumerWidget {
  const _LocalTile({required this.group});

  final LocalGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final (:songs, :sets, :dates) = ref.watch(localContentProvider(group.id));
    return StudioRow(
      icon: LucideIcons.users,
      title: group.name,
      subtitle: [
        l10n.setlistSongCount(songs.length),
        if (sets.isNotEmpty) l10n.localSetCount(sets.length),
        if (dates.isNotEmpty) l10n.localDateCount(dates.length),
      ].join(' · '),
      chevron: true,
      onTap: () => context.push('/collaborate/local/${group.id}'),
    );
  }
}

/// Accepts an invitation by its link.
class _InvitationCard extends StatefulWidget {
  const _InvitationCard();

  @override
  State<_InvitationCard> createState() => _InvitationCardState();
}

class _InvitationCardState extends State<_InvitationCard> {
  final _link = TextEditingController();

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  void _join() {
    final link = _link.text.trim();
    if (link.isEmpty) return;
    context.push(Uri(
      path: '/collaborate/connect',
      queryParameters: {'link': link},
    ).toString());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      margin: const EdgeInsets.all(AppTokens.space12),
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: context.palette.surfaceAlt,
        borderRadius: BorderRadius.circular(AppTokens.radiusL),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.inviteAccept,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: AppTokens.space8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _link,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: InputDecoration(
                    hintText: l10n.inviteLinkHint,
                    prefixIcon: const Icon(LucideIcons.userPlus, size: 18),
                  ),
                  onSubmitted: (_) => _join(),
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              Flexible(
                flex: 0,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.4),
                  child: FilledButton(
                    style: goldButtonStyle,
                    onPressed: _join,
                    child: FittedBox(
                        fit: BoxFit.scaleDown, child: Text(l10n.inviteJoin)),
                  ),
                ),
              ),
            ],
          ),
        ],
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
      padding: const EdgeInsets.fromLTRB(
          AppTokens.space12, AppTokens.space12, AppTokens.space12, 0),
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
      padding: const EdgeInsets.only(bottom: AppTokens.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppTokens.space12, AppTokens.space12, 0, 0),
            child: Row(
            children: [
              Icon(serverPlaceIcon, size: 20, color: context.palette.muted),
              const SizedBox(width: AppTokens.space8),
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
              if (signedOut(server))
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
                      : () {
                          ref.invalidate(openTermsProvider(server.id));
                          ref
                              .read(syncControllerProvider.notifier)
                              .sync(server.id);
                        },
                  icon: const Icon(LucideIcons.refreshCw, size: 18),
                ),
              _ServerMenu(server: server, onMoveUp: onMoveUp),
            ],
          ),
          ),
          if (!signedOut(server)) TermsRow(server: server),
          for (final o in organizations) ...[
            const SizedBox(height: AppTokens.space8),
            if (o.myRole == 'admin' && !signedOut(server))
              StudioRow(
                icon: LucideIcons.building,
                title: o.name,
                subtitle: l10n.orgManage,
                chevron: true,
                onTap: () => context.push('/collaborate/organization/${o.id}'),
              )
            else if (organizations.length > 1 || o.name != server.name)
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space12, vertical: AppTokens.space4),
                child: Text(o.name, style: theme.textTheme.titleSmall),
              ),
            for (final g in groups)
              if (g.organizationId == o.id && (g.myRole != null || o.myRole == 'admin'))
                _GroupTile(
                  group: g,
                  organization: o,
                  status: serverStatusText(context, server,
                      running: state.running, waiting: state.waiting),
                  synced: server.lastError == null &&
                      !state.running &&
                      state.waiting == 0,
                ),
            if (o.myRole == 'admin' && !signedOut(server))
              TextButton.icon(
                onPressed: () => createGroupDialog(context, ref, o),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(l10n.groupCreate),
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

class _GroupTile extends ConsumerWidget {
  const _GroupTile({
    required this.group,
    required this.organization,
    required this.status,
    required this.synced,
  });

  final Workspace group;
  final Organization organization;
  final String status;
  final bool synced;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members =
        ref.watch(groupMembersProvider(group.id)).value?.length ?? 0;
    return StudioRow(
      icon: LucideIcons.users,
      title: group.name,
      subtitle: [
        groupKindName(context, group.kind),
        if (members > 0) context.l10n.groupMemberCount(members),
        leadsGroup(group, organization) && group.myRole == null
            ? context.l10n.roleAdmin
            : groupRoleName(context, group.myRole),
        if (ref.watch(unreadPostsProvider(group.id)) case final n when n > 0)
          context.l10n.boardUnread(n),
      ].join(' · '),
      onTap: () => context.push('/collaborate/group/${group.id}'),
      chevron: true,
      // The heading says it in full when something is wrong.
      trailing: !synced
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.checkCircle,
                    size: 16, color: context.palette.success),
                const SizedBox(width: AppTokens.space4),
                Flexible(
                  child: Text(
                    status,
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium
                        ?.copyWith(color: context.palette.success),
                  ),
                ),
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
    final organizations = [
      for (final o
          in ref.watch(organizationsProvider).value ?? const <Organization>[])
        if (o.serverId == server.id) o,
    ];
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
        if (!signedOut(server)) ...[
          PopupMenuItem(
            value: () => openAccountPage(context, ref, server),
            child: Text(l10n.accountInBrowser),
          ),
          // Every organization's admin sees it: who runs the server signs in
          // there with another access.
          if (organizations.any((o) => o.myRole == 'admin')) ...[
            PopupMenuItem(
              value: () => createOrganizationDialog(context, ref, server),
              child: Text(l10n.organizationCreate),
            ),
            PopupMenuItem(
              value: () => openOperatorPage(server),
              child: Text(l10n.orgOperator),
            ),
          ],
          PopupMenuItem(
            value: () => repo.signOut(server.id),
            child: Text(l10n.zentraleSignOut),
          ),
          PopupMenuItem(
            value: () => context.push('/collaborate/account/${server.id}'),
            child: Text(l10n.accountDelete),
          ),
        ],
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
