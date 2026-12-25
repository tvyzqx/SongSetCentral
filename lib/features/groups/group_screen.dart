import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/group_dialogs.dart';
import 'package:songsetcentral/features/groups/my_voice_card.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/data/version_rights.dart';
import 'package:songsetcentral/l10n/l10n.dart';

final groupMembersProvider =
    StreamProvider.family<List<WorkspaceMember>, String>((ref, groupId) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.workspaceMembers)
        ..where((t) => t.workspaceId.equals(groupId))
        ..orderBy([(t) => OrderingTerm(expression: t.displayName)]))
      .watch();
});

final groupProvider = Provider.family<Workspace?, String>(
  (ref, id) =>
      ref.watch(groupsProvider).value?.where((g) => g.id == id).firstOrNull,
);

/// One group: its people, invitations and settings.
class GroupScreen extends ConsumerWidget {
  const GroupScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final group = ref.watch(groupProvider(groupId));
    final organization =
        ref.watch(organizationProvider(group?.organizationId));
    if (group == null || organization == null) {
      return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
    }
    final leads = leadsGroup(group, organization);
    final members = ref.watch(groupMembersProvider(groupId));
    final me = ref
        .watch(serversProvider)
        .value
        ?.where((s) => s.id == group.serverId)
        .firstOrNull
        ?.userId;
    return Scaffold(
      appBar: AppBar(
        title: Text(group.name, overflow: TextOverflow.ellipsis),
        actions: [
          if (leads)
            IconButton(
              tooltip: l10n.groupSettings,
              icon: const Icon(LucideIcons.settings),
              onPressed: () =>
                  createGroupDialog(context, ref, organization, group: group),
            ),
        ],
      ),
      floatingActionButton: leads
          ? FloatingActionButton.extended(
              onPressed: () => inviteDialog(context, ref, organization, group),
              icon: const Icon(LucideIcons.userPlus),
              label: Text(l10n.groupInvite),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppTokens.space16, AppTokens.space8,
            AppTokens.space16, 96),
        children: [
          GlassCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.music),
                  title: Text(l10n.navSongs),
                  trailing: const Icon(LucideIcons.chevronRight, size: 18),
                  onTap: () {
                    ref.read(currentGroupProvider.notifier).state = group.id;
                    context.go('/songs');
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.listMusic),
                  title: Text(l10n.setlistsTitle),
                  trailing: const Icon(LucideIcons.chevronRight, size: 18),
                  onTap: () => context.push('/collaborate/setlists'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          if (group.myRole != null) MyVoiceCard(groupId: group.id),
          const SizedBox(height: AppTokens.space24),
          Semantics(
            header: true,
            child: Text(l10n.groupMembers,
                style: Theme.of(context).textTheme.titleSmall),
          ),
          const SizedBox(height: AppTokens.space8),
          if (members.isLoading && !members.hasValue) const LoadingState(),
          for (final m in members.value ?? const <WorkspaceMember>[])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.user),
              title: Text(m.displayName ?? m.userId),
              subtitle: Text(groupRoleName(context, m.role)),
              trailing: !leads && m.userId != me
                  ? null
                  : _MemberMenu(
                      member: m,
                      group: group,
                      leads: leads,
                      isMe: m.userId == me,
                    ),
            ),
          const SizedBox(height: AppTokens.space16),
          Text(
            '${l10n.groupVersionPolicy}: '
            '${defaultPolicy(group) == policyAll ? l10n.versionPolicyAll : l10n.versionPolicyLeaders}',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: context.palette.muted),
          ),
        ],
      ),
    );
  }
}

class _MemberMenu extends ConsumerWidget {
  const _MemberMenu({
    required this.member,
    required this.group,
    required this.leads,
    required this.isMe,
  });

  final WorkspaceMember member;
  final Workspace group;
  final bool leads;
  final bool isMe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    Future<void> change(Record body) => tryOnline(
          context,
          () => ref.read(syncControllerProvider.notifier).online(
                group.serverId!,
                (api) => api.update('memberships', member.remoteId!, body),
              ),
        );
    return PopupMenuButton<VoidCallback>(
      tooltip: l10n.roleChange,
      onSelected: (run) => run(),
      itemBuilder: (_) => [
        if (leads)
          for (final role in ['admin', 'planner', 'member'])
            CheckedPopupMenuItem(
              value: () {
                if (role != member.role) change({'role': role});
              },
              checked: member.role == role,
              child: Text(groupRoleName(context, role)),
            ),
        PopupMenuItem(
          value: () async {
            if (!await confirmDialog(
              context,
              title: isMe ? l10n.groupLeave : l10n.groupRemoveMember,
              body: isMe ? l10n.groupLeaveBody : member.displayName ?? '',
            )) {
              return;
            }
            await change({'deleted': true});
            if (isMe && context.mounted) context.go('/collaborate');
          },
          child: Text(isMe ? l10n.groupLeave : l10n.groupRemoveMember),
        ),
      ],
    );
  }
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String body,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: body.isEmpty ? null : Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(title),
          ),
        ],
      ),
    ) ??
    false;

/// The people of an organization and their roles there. Only read when opened:
/// it is a list for admins, not something needed offline.
class OrganizationScreen extends ConsumerStatefulWidget {
  const OrganizationScreen({super.key, required this.organizationId});

  final String organizationId;

  @override
  ConsumerState<OrganizationScreen> createState() => _OrganizationScreenState();
}

class _OrganizationScreenState extends ConsumerState<OrganizationScreen> {
  List<Record>? _people;
  Map<Object?, String> _names = const {};
  Object? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final org = ref.read(organizationProvider(widget.organizationId));
    if (org == null) return;
    try {
      await ref.read(syncControllerProvider.notifier).online(
        org.serverId!,
        (api) async {
          final people = await api.list('org_memberships',
              filter: 'organization = {:o} && deleted = false',
              params: {'o': org.remoteId});
          final users = await api.list('users', sort: 'name');
          if (!mounted) return;
          setState(() {
            _names = {for (final u in users) u['id']: '${u['name']}'};
            _people = [...people]..sort((a, b) => (_names[a['user']] ?? '')
                .toLowerCase()
                .compareTo((_names[b['user']] ?? '').toLowerCase()));
            _error = null;
          });
        },
        thenSync: false,
      );
    } on ServerException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final org = ref.watch(organizationProvider(widget.organizationId));
    final people = _people;
    return Scaffold(
      appBar: AppBar(title: Text(org?.name ?? '')),
      body: org == null
          ? const SizedBox.shrink()
          : _error != null
              ? Center(
                  child: Padding(
                    padding: AppTokens.pagePadding,
                    child: Text(problemText(context, _error!)),
                  ),
                )
              : people == null
                  ? const LoadingState()
                  : ListView(
                      padding: AppTokens.pagePadding,
                      children: [
                        Text(
                          l10n.organizationRights,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: context.palette.muted),
                        ),
                        const SizedBox(height: AppTokens.space12),
                        for (final p in people)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(LucideIcons.user),
                            title: Text(_names[p['user']] ?? ''),
                            subtitle: Text(organizationRoleName(
                                context, p['role'] as String?)),
                            trailing: PopupMenuButton<String>(
                              tooltip: l10n.roleChange,
                              onSelected: (role) async {
                                await tryOnline(
                                  context,
                                  () => ref
                                      .read(syncControllerProvider.notifier)
                                      .online(
                                        org.serverId!,
                                        (api) => api.update('org_memberships',
                                            p['id']! as String, {'role': role}),
                                      ),
                                );
                                await _load();
                              },
                              itemBuilder: (_) => [
                                for (final r in ['admin', 'librarian', 'member'])
                                  CheckedPopupMenuItem(
                                    value: r,
                                    checked: p['role'] == r,
                                    child:
                                        Text(organizationRoleName(context, r)),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
    );
  }
}
