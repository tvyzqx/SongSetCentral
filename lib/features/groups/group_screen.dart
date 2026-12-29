import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/board_view.dart';
import 'package:songsetcentral/features/groups/data/board.dart';
import 'package:songsetcentral/features/groups/data/group_rules.dart';
import 'package:songsetcentral/features/groups/group_dialogs.dart';
import 'package:songsetcentral/features/groups/leave_group_dialog.dart';
import 'package:songsetcentral/features/groups/my_voice_card.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/data/version_rights.dart';
import 'package:songsetcentral/features/songs/follow_screen.dart';
import 'package:songsetcentral/features/songs/song_actions.dart';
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

/// One group: its songs, sets and people, and what can be set for it.
class GroupScreen extends ConsumerWidget {
  const GroupScreen({super.key, required this.groupId, this.board = false});

  final String groupId;

  /// Whether the board is to be shown first.
  final bool board;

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
    final server = ref
        .watch(serversProvider)
        .value
        ?.where((s) => s.id == group.serverId)
        .firstOrNull;
    final unread = ref.watch(unreadPostsProvider(groupId));
    return DefaultTabController(
      length: 5,
      // Something new on the board is shown first.
      initialIndex: board || (ref.read(unreadPostsProvider(groupId)) > 0) ? 0 : 1,
      child: Scaffold(
        appBar: AppBar(
          title: Text(group.name, overflow: TextOverflow.ellipsis),
          actions: [
            if (leads)
              IconButton(
                tooltip: l10n.groupInvite,
                icon: const Icon(LucideIcons.userPlus),
                onPressed: () =>
                    inviteDialog(context, ref, organization, group),
              ),
          ],
        ),
        body: Column(
          children: [
            if (server != null) _SyncRow(server: server),
            LiveBanner(groupId: groupId),
            StudioTabBar(labels: [
              unread == 0 ? l10n.boardTitle : '${l10n.boardTitle} ($unread)',
              l10n.navSongs,
              l10n.setlistsTitle,
              l10n.groupMembers,
              l10n.groupManage,
            ]),
            Expanded(
              child: TabBarView(
                children: [
                  BoardView(groupId: groupId),
                  _GroupSongs(group: group),
                  _GroupSets(group: group),
                  _Members(group: group, leads: leads, me: server?.userId),
                  _Manage(
                      group: group, organization: organization, leads: leads),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SyncRow extends ConsumerWidget {
  const _SyncRow({required this.server});

  final Server server;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state =
        ref.watch(syncControllerProvider)[server.id] ?? const SyncState();
    final fine = server.lastError == null && state.waiting == 0;
    final last = server.lastSyncAt;
    final locale = Localizations.localeOf(context).toString();
    return StudioRow(
      leading: Icon(
        fine ? LucideIcons.checkCircle : LucideIcons.alertTriangle,
        color: fine ? context.palette.success : context.palette.warning,
      ),
      title: serverStatusText(context, server,
          running: state.running, waiting: state.waiting),
      subtitle: last == null
          ? server.name
          : l10n.syncLast(
              server.name, DateFormat.MMMd(locale).add_Hm().format(last)),
      trailing: IconButton(
        tooltip: l10n.syncNow,
        icon: const Icon(LucideIcons.refreshCw, size: 18),
        onPressed: state.running
            ? null
            : () =>
                ref.read(syncControllerProvider.notifier).sync(server.id),
      ),
    );
  }
}

class _GroupSongs extends ConsumerWidget {
  const _GroupSongs({required this.group});

  final Workspace group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final shared =
        ref.watch(songsOfGroupProvider(group.id)).value ?? const {};
    final songs = [
      for (final s in ref.watch(songsStreamProvider).value ?? const <Song>[])
        if (shared.contains((s.serverId ?? '', s.remoteId ?? ''))) s,
    ]..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    // The songs opened from here are played the way this group plays them.
    void choose() =>
        ref.read(currentGroupProvider.notifier).state = group.id;
    return ListView.builder(
      itemCount: songs.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return SectionTitle(
            l10n.setlistSongCount(songs.length),
            trailing: TextButton(
              onPressed: () {
                choose();
                context.go('/songs');
              },
              child: Text(l10n.groupInLibrary),
            ),
          );
        }
        final song = songs[i - 1];
        return StudioRow(
          leading: const SongTile(),
          title: song.title,
          subtitle: [
            if ((song.artist ?? '').isNotEmpty) song.artist!,
            if ((song.songKey ?? '').isNotEmpty) spelled(song.songKey!),
          ].join(' · '),
          chevron: true,
          onTap: () {
            choose();
            context.push('/songs/${song.id}');
          },
          onLongPress: () => showSongMenu(context, ref, song),
        );
      },
    );
  }
}

class _GroupSets extends ConsumerWidget {
  const _GroupSets({required this.group});

  final Workspace group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sets = [
      for (final s in ref.watch(activeSetlistsProvider))
        if (s.workspaceId == group.id) s,
    ];
    if (sets.isEmpty) {
      return Center(child: Text(context.l10n.setlistsEmptyTitle));
    }
    return ListView(children: [for (final s in sets) SetlistTile(setlist: s)]);
  }
}

class _Members extends ConsumerWidget {
  const _Members({required this.group, required this.leads, required this.me});

  final Workspace group;
  final bool leads;
  final String? me;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(groupMembersProvider(group.id));
    if (members.isLoading && !members.hasValue) return const LoadingState();
    return ListView(
      children: [
        for (final m in members.value ?? const <WorkspaceMember>[])
          StudioRow(
            icon: LucideIcons.user,
            title: m.displayName ?? m.userId,
            subtitle: groupRoleName(context, m.role),
            trailing: !leads && m.userId != me
                ? null
                : _MemberMenu(
                    member: m,
                    group: group,
                    leads: leads,
                    isMe: m.userId == me,
                  ),
          ),
      ],
    );
  }
}

class _Manage extends ConsumerWidget {
  const _Manage({
    required this.group,
    required this.organization,
    required this.leads,
  });

  final Workspace group;
  final Organization organization;
  final bool leads;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ListView(
      children: [
        if (group.myRole != null)
          Padding(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: MyVoiceCard(groupId: group.id),
          ),
        StudioRow(
          icon: LucideIcons.layers,
          title: l10n.groupVersionPolicy,
          subtitle: defaultPolicy(group) == policyAll
              ? l10n.versionPolicyAll
              : l10n.versionPolicyLeaders,
        ),
        StudioRow(
          icon: LucideIcons.copy,
          title: l10n.groupCopies,
          subtitle: copiesAllowed(group) ? l10n.copiesYes : l10n.copiesNo,
        ),
        if (leads) ...[
          StudioRow(
            icon: LucideIcons.settings,
            title: l10n.groupSettings,
            chevron: true,
            onTap: () =>
                createGroupDialog(context, ref, organization, group: group),
          ),
          StudioRow(
            icon: LucideIcons.userPlus,
            title: l10n.groupInvite,
            chevron: true,
            onTap: () => inviteDialog(context, ref, organization, group),
          ),
        ],
        if (maySetlists(group, organization) ||
            organization.myRole == 'librarian')
          StudioRow(
            icon: LucideIcons.trash2,
            title: l10n.trashTitle,
            chevron: true,
            onTap: () =>
                context.push('/collaborate/group/${group.id}/trash'),
          ),
        if (organization.myRole == 'admin')
          StudioRow(
            icon: LucideIcons.building,
            title: l10n.organizationTitle,
            subtitle: organization.name,
            chevron: true,
            onTap: () => context
                .push('/collaborate/organization/${organization.id}'),
          ),
      ],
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
            if (isMe) return leaveGroup(context, ref, group, member);
            if (!await confirmDialog(
              context,
              title: l10n.groupRemoveMember,
              body: member.displayName ?? '',
            )) {
              return;
            }
            await change({'deleted': true});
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

/// Asks for the new name of [org] and gives it to the server, for everyone.
Future<void> _renameOrganization(
    BuildContext context, WidgetRef ref, Organization org) async {
  final l10n = context.l10n;
  final controller = TextEditingController(text: org.name);
  final name = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.organizationRename),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: 200,
        decoration: InputDecoration(labelText: l10n.organizationName),
        onSubmitted: (text) => Navigator.pop(context, text),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: Text(l10n.save),
        ),
      ],
    ),
  );
  final next = name?.trim() ?? '';
  if (next.isEmpty || next == org.name || !context.mounted) return;
  await tryOnline(
    context,
    () => ref.read(syncControllerProvider.notifier).online(
          org.serverId!,
          (api) => api.update('organizations', org.remoteId!, {'name': next}),
        ),
  );
}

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

  /// The operator leaves private libraries to the organizations.
  bool _decides = false;

  /// Whether the organization lets sets be shown to guests; null = it is not
  /// up to the organization.
  bool? _guests;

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
          final decides = org.privateLibraries != null &&
              (await api.privateLibrary())?.mode == 'organizations';
          // The switch for guests is asked for here only, so the app does not
          // keep it.
          final config = await api.call('GET', '/api/ssc/config');
          final guests = config['guestSets'] == 'organizations'
              ? (await api.view('organizations', org.remoteId!))['guest_sets'] ==
                  true
              : null;
          if (!mounted) return;
          setState(() {
            _decides = decides;
            _guests = guests;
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
      appBar: AppBar(title: Text(l10n.organizationTitle)),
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
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(LucideIcons.building),
                          title: Text(
                            org.name,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          trailing: org.myRole == 'admin'
                              ? IconButton(
                                  tooltip: l10n.organizationRename,
                                  icon: const Icon(LucideIcons.pencil,
                                      size: 20),
                                  onPressed: () =>
                                      _renameOrganization(context, ref, org),
                                )
                              : null,
                        ),
                        Text(
                          l10n.organizationRights,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: context.palette.muted),
                        ),
                        const SizedBox(height: AppTokens.space12),
                        if (_decides && org.myRole == 'admin')
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l10n.privateAllow),
                            subtitle: Text(l10n.privateAllowHint),
                            value: org.privateLibraries ?? false,
                            onChanged: (on) => tryOnline(
                              context,
                              () => ref
                                  .read(syncControllerProvider.notifier)
                                  .online(
                                    org.serverId!,
                                    (api) => api.update(
                                        'organizations',
                                        org.remoteId!,
                                        {'private_libraries': on}),
                                  ),
                            ),
                          ),
                        if (_guests != null && org.myRole == 'admin')
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l10n.guestsAllow),
                            subtitle: Text(l10n.guestsAllowHint),
                            value: _guests!,
                            onChanged: (on) async {
                              await tryOnline(
                                context,
                                () => ref
                                    .read(syncControllerProvider.notifier)
                                    .online(
                                      org.serverId!,
                                      (api) => api.update('organizations',
                                          org.remoteId!, {'guest_sets': on}),
                                    ),
                              );
                              await _load();
                            },
                          ),
                        SectionTitle(l10n.organizationPeople),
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
