import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/group_dialogs.dart';
import 'package:songsetcentral/features/groups/group_screen.dart'
    show confirmDialog;
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/widgets/song_attachments_tab.dart'
    show fileSize;
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// What the server knows about an organization, as its admins see it.
class _Facts {
  /// The organization's own record, with what is chosen there.
  Record org = const {};

  /// Who decides, by the server: off|on|organizations; null = an older server
  /// that does not know the switch.
  String? copies, privateLibraries, guestSets;

  List<Record> people = const [];
  Map<Object?, String> names = const {};

  /// The groups with those that were deleted, and everybody in them.
  List<Record> groups = const [];
  List<Record> memberships = const [];
  List<Record> invites = const [];
  List<Record> log = const [];
  Record? storage;

  String name(Object? user) => names[user] ?? '';

  Iterable<Record> groupsOf(Object? user) => memberships
      .where((m) => m['user'] == user && m['deleted'] != true);
}

/// Everything about one organization for its admins: groups, people,
/// invitations, rules and the log. Read when it is opened: nothing of it is
/// needed offline (docs/VERWALTUNG.md in the server's repository).
class OrganizationScreen extends ConsumerStatefulWidget {
  const OrganizationScreen({super.key, required this.organizationId});

  final String organizationId;

  @override
  ConsumerState<OrganizationScreen> createState() => _OrganizationScreenState();
}

class _OrganizationScreenState extends ConsumerState<OrganizationScreen> {
  _Facts? _facts;
  Object? _error;
  bool _asked = false;

  Future<_Facts> _read(ServerApi api, String org) async {
    final facts = _Facts();
    final by = {'o': org};

    // An older server does not have everything.
    Future<T?> maybe<T>(Future<T> Function() read) async {
      try {
        return await read();
      } on ServerException catch (e) {
        if (e.problem
            case SyncProblem.offline ||
                SyncProblem.signedOut ||
                SyncProblem.appOutdated) {
          rethrow;
        }
        return null;
      }
    }

    Future<List<Record>> all(String collection, String filter,
        {String sort = 'id'}) async {
      final out = <Record>[];
      for (var page = 1;; page++) {
        final got = await api.list(collection,
            filter: filter, params: by, sort: sort, page: page);
        out.addAll(got);
        if (got.length < 200) return out;
      }
    }

    final config = await api.call('GET', '/api/ssc/config');
    facts
      ..copies = config['copies'] as String?
      ..privateLibraries = config['privateLibraries'] as String?
      ..guestSets = config['guestSets'] as String?
      ..org = await api.view('organizations', org)
      ..people = await all(
          'org_memberships', 'organization = {:o} && deleted = false')
      ..names = {
        for (final u in await all('users', 'id != ""')) u['id']: '${u['name']}',
      }
      ..groups = await all('bands', 'organization = {:o}', sort: 'name')
      ..memberships = await all('memberships', 'band.organization = {:o}')
      ..invites = await maybe(() => all('invites',
              'organization = {:o} && revoked = false && used_by = ""',
              sort: '-created')) ??
          const []
      ..log = await maybe(() => api.list('audit_log',
              filter: 'organization = {:o}',
              params: by,
              sort: '-created',
              perPage: 100)) ??
          const []
      ..storage = await maybe(() =>
          api.call('GET', '/api/ssc/organizations/$org/storage/groups'));
    facts.people.sort((a, b) => facts
        .name(a['user'])
        .toLowerCase()
        .compareTo(facts.name(b['user']).toLowerCase()));
    return facts;
  }

  Organization? get _org => ref.read(organizationProvider(widget.organizationId));

  Future<void> _load() async {
    final org = _org;
    if (org == null) return;
    try {
      final facts = await ref.read(syncControllerProvider.notifier).online(
          org.serverId!, (api) => _read(api, org.remoteId!),
          thenSync: false);
      if (!mounted) return;
      setState(() {
        _facts = facts;
        _error = null;
      });
    } on ServerException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// Changes something on the server and reads everything again.
  Future<bool> _do(Future<void> Function(ServerApi api) change) async {
    final org = _org;
    if (org == null) return false;
    final ok = await tryOnline(
        context,
        () => ref
            .read(syncControllerProvider.notifier)
            .online(org.serverId!, change));
    if (mounted) await _load();
    return ok;
  }

  Future<void> _rename(Organization org) async {
    final name = await textDialog(context,
        title: context.l10n.organizationRename,
        label: context.l10n.organizationName,
        initial: org.name);
    if (name == null || name == org.name || !mounted) return;
    await _do((api) => api.update('organizations', org.remoteId!, {'name': name}));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final org = ref.watch(organizationProvider(widget.organizationId));
    final facts = _facts;
    if (org == null) {
      return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
    }
    // Not before the organization is there: opened by its address, it comes
    // from the database a moment later.
    if (!_asked && org.myRole == 'admin') {
      _asked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }
    if (org.myRole != 'admin') {
      return Scaffold(
        appBar: AppBar(title: Text(org.name, overflow: TextOverflow.ellipsis)),
        body: EmptyState(
          icon: LucideIcons.building,
          title: l10n.organizationTitle,
          message: l10n.orgAdminsOnly,
        ),
      );
    }
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(org.name, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              tooltip: l10n.organizationRename,
              icon: const Icon(LucideIcons.pencil, size: 20),
              onPressed: facts == null ? null : () => _rename(org),
            ),
          ],
        ),
        body: _error != null && facts == null
            ? Center(
                child: Padding(
                  padding: AppTokens.pagePadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(problemText(context, _error!),
                          textAlign: TextAlign.center),
                      const SizedBox(height: AppTokens.space12),
                      OutlinedButton(
                          onPressed: _load, child: Text(l10n.trashAgain)),
                    ],
                  ),
                ),
              )
            : facts == null
                ? const LoadingState()
                : Column(
                    children: [
                      StudioTabBar(labels: [
                        l10n.orgTabGroups,
                        '${l10n.orgTabPeople} (${facts.people.length})',
                        l10n.orgTabInvites,
                        l10n.orgTabRules,
                        l10n.orgTabLog,
                      ]),
                      Expanded(
                        child: TabBarView(
                          children: [
                            for (final tab in [
                              _GroupsTab(org: org, facts: facts, change: _do, load: _load),
                              _PeopleTab(org: org, facts: facts, change: _do),
                              _InvitesTab(org: org, facts: facts, change: _do, load: _load),
                              _RulesTab(org: org, facts: facts, change: _do),
                              _LogTab(facts: facts),
                            ])
                              RefreshIndicator(onRefresh: _load, child: tab),
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

typedef _Change = Future<bool> Function(
    Future<void> Function(ServerApi api) change);

Text _muted(BuildContext context, String text) => Text(text,
    style: Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: context.palette.muted));

Widget _note(BuildContext context, String text) => Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space12, vertical: AppTokens.space8),
      child: _muted(context, text),
    );

class _GroupsTab extends ConsumerWidget {
  const _GroupsTab({
    required this.org,
    required this.facts,
    required this.change,
    required this.load,
  });

  final Organization org;
  final _Facts facts;
  final _Change change;
  final Future<void> Function() load;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // What the dialogs work with; the server's list says which there are.
    final here = {
      for (final g in ref.watch(groupsProvider).value ?? const <Workspace>[])
        if (g.organizationId == org.id) g.remoteId: g,
    };
    final sizes = {
      for (final g in (facts.storage?['groups'] as List?) ?? const [])
        if (g is Map) g['id']: g,
    };
    final open = facts.groups.where((g) => g['deleted'] != true);
    final gone = facts.groups
        .where((g) => g['deleted'] == true && g['purged'] != true);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppTokens.space24),
      children: [
        if (facts.storage case final s?) _Storage(storage: s),
        SectionTitle(
          l10n.orgTabGroups,
          trailing: TextButton.icon(
            onPressed: () async {
              await createGroupDialog(context, ref, org);
              await load();
            },
            icon: const Icon(LucideIcons.plus, size: 18),
            label: Text(l10n.groupCreate),
          ),
        ),
        if (open.isEmpty) _note(context, l10n.orgNoGroups),
        for (final g in open)
          StudioRow(
            icon: LucideIcons.users,
            title: '${g['name']}',
            subtitle: [
              groupKindName(context, '${g['kind'] ?? ''}'),
              l10n.groupMemberCount(facts.memberships
                  .where((m) => m['band'] == g['id'] && m['deleted'] != true)
                  .length),
              if (sizes[g['id']] case final s?)
                l10n.setlistSongCount((s['songs'] as num?)?.toInt() ?? 0),
            ].join(' · '),
            onTap: here[g['id']] == null
                ? null
                : () =>
                    context.push('/collaborate/group/${here[g['id']]!.id}'),
            trailing: PopupMenuButton<VoidCallback>(
              tooltip: '${g['name']}: ${l10n.menuMore}',
              onSelected: (run) => run(),
              itemBuilder: (_) => [
                if (here[g['id']] case final group?)
                  menuItem(() async {
                    await createGroupDialog(context, ref, org, group: group);
                    await load();
                  }, LucideIcons.settings, l10n.groupSettings),
                menuItem(() async {
                  if (await confirmDialog(context,
                      title: l10n.orgGroupDelete,
                      body: l10n.orgGroupDeleteBody('${g['name']}'))) {
                    await change((api) => api.delete('bands', '${g['id']}'));
                  }
                }, LucideIcons.trash2, l10n.orgGroupDelete),
              ],
            ),
          ),
        if (gone.isNotEmpty) ...[
          SectionTitle(l10n.orgGroupsDeleted),
          _note(context, l10n.orgGroupsDeletedHint),
          for (final g in gone)
            StudioRow(
              icon: LucideIcons.trash2,
              title: '${g['name']}',
              trailing: TextButton(
                onPressed: () => change((api) =>
                    api.update('bands', '${g['id']}', {'deleted': false})),
                child: Text(l10n.trashRestore),
              ),
            ),
        ],
      ],
    );
  }
}

class _Storage extends StatelessWidget {
  const _Storage({required this.storage});

  final Record storage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    int of(String key) => (storage[key] as num?)?.toInt() ?? 0;
    final (used, limit) = (of('used_bytes'), of('limit_bytes'));
    final part = limit == 0 ? 0.0 : (used / limit).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppTokens.space12, AppTokens.space16,
          AppTokens.space12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(limit == 0
              ? l10n.orgStorageFree(fileSize(used))
              : l10n.organizationStorage(fileSize(used), fileSize(limit))),
          if (limit > 0) ...[
            const SizedBox(height: AppTokens.space8),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: part,
                minHeight: 8,
                borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                color: part > 0.9 ? context.palette.warning : null,
              ),
            ),
          ],
          if (of('trash_bytes') > 0) ...[
            const SizedBox(height: AppTokens.space4),
            _muted(context, l10n.orgStorageTrash(fileSize(of('trash_bytes')))),
          ],
        ],
      ),
    );
  }
}

class _PeopleTab extends ConsumerWidget {
  const _PeopleTab(
      {required this.org, required this.facts, required this.change});

  final Organization org;
  final _Facts facts;
  final _Change change;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final groups = {
      for (final g in facts.groups)
        if (g['deleted'] != true) g['id']: '${g['name']}',
    };
    final admins = facts.people.where((p) => p['role'] == 'admin').length;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppTokens.space24),
      children: [
        _note(context, l10n.orgPeopleHint),
        for (final p in facts.people)
          Builder(builder: (context) {
            final name = facts.name(p['user']);
            final role = p['role'] as String?;
            final last = role == 'admin' && admins == 1;
            return StudioRow(
              icon: LucideIcons.user,
              title: name.isEmpty ? '–' : name,
              subtitle: [
                organizationRoleName(context, role),
                for (final m in facts.groupsOf(p['user']))
                  if (groups[m['band']] case final g?)
                    m['role'] == 'member'
                        ? g
                        : '$g (${groupRoleName(context, m['role'] as String?)})',
              ].join(' · '),
              trailing: PopupMenuButton<VoidCallback>(
                tooltip: '$name: ${l10n.roleChange}',
                onSelected: (run) => run(),
                itemBuilder: (_) => [
                  for (final r in ['admin', 'librarian', 'member'])
                    CheckedPopupMenuItem(
                      // The last admin stays; the server refuses it, too.
                      enabled: !last || r == 'admin',
                      checked: role == r,
                      value: () {
                        if (r == role) return;
                        change((api) => api.update(
                            'org_memberships', '${p['id']}', {'role': r}));
                      },
                      child: Text(organizationRoleName(context, r)),
                    ),
                  const PopupMenuDivider(),
                  if (groups.isNotEmpty)
                    menuItem(
                        () => _groups(context, p['user'], name, groups),
                        LucideIcons.users,
                        l10n.orgPersonGroups),
                  if (!last)
                    menuItem(() async {
                      if (await confirmDialog(context,
                          title: l10n.orgPersonRemove,
                          body: l10n.orgPersonRemoveBody(name, org.name))) {
                        await change((api) => api.update('org_memberships',
                            '${p['id']}', {'deleted': true}));
                      }
                    }, LucideIcons.userMinus, l10n.orgPersonRemove),
                ],
              ),
            );
          }),
        if (admins == 1) _note(context, l10n.orgLastAdmin),
      ],
    );
  }

  /// In which groups the person is, and as what.
  Future<void> _groups(BuildContext context, Object? user, String name,
      Map<Object?, String> groups) async {
    const none = '';
    final before = {
      for (final m in facts.groupsOf(user)) m['band']: '${m['role']}',
    };
    final now = {...before};
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(context.l10n.orgPersonGroupsOf(name)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final g in groups.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppTokens.space12),
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: now[g.key] ?? none,
                      decoration: InputDecoration(labelText: g.value),
                      items: [
                        DropdownMenuItem(
                            value: none, child: Text(context.l10n.orgNotIn)),
                        for (final r in ['member', 'planner', 'admin'])
                          DropdownMenuItem(
                              value: r, child: Text(groupRoleName(context, r))),
                      ],
                      onChanged: (r) => setState(() =>
                          r == none ? now.remove(g.key) : now[g.key] = r!),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.songCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.songSave),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await change((api) async {
      for (final g in groups.keys) {
        final (was, role) = (before[g], now[g]);
        if (was == role) continue;
        // Who was in before has a record that only sleeps.
        final record = facts.memberships
            .where((m) => m['user'] == user && m['band'] == g)
            .firstOrNull;
        if (record == null) {
          await api.create(
              'memberships', {'user': user, 'band': g, 'role': role});
        } else {
          await api.update('memberships', '${record['id']}',
              role == null ? {'deleted': true} : {'role': role, 'deleted': false});
        }
      }
    });
  }
}

class _InvitesTab extends ConsumerWidget {
  const _InvitesTab({
    required this.org,
    required this.facts,
    required this.change,
    required this.load,
  });

  final Organization org;
  final _Facts facts;
  final _Change change;
  final Future<void> Function() load;

  static DateTime? _until(Record i) =>
      DateTime.tryParse('${i['expires']}')?.toLocal();

  Future<void> _invite(BuildContext context, WidgetRef ref) async {
    final groups = [
      for (final g in ref.read(groupsProvider).value ?? const <Workspace>[])
        if (g.organizationId == org.id) g,
    ];
    final chosen = await showDialog<(Workspace?,)>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.l10n.orgInviteWhere),
        children: [
          for (final g in groups)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, (g,)),
              child: Text(g.name),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, (null,)),
            child: Text(context.l10n.orgInviteOnly),
          ),
        ],
      ),
    );
    if (chosen == null || !context.mounted) return;
    await inviteDialog(context, ref, org, chosen.$1);
    await load();
  }

  Future<void> _show(
      BuildContext context, WidgetRef ref, Record i, String name) async {
    String? url;
    final ok = await tryOnline(context, () async {
      final link = await ref.read(syncControllerProvider.notifier).online(
          org.serverId!,
          (api) => api.call('GET', '/api/ssc/invites/${i['id']}/link'),
          thenSync: false);
      url = '${link['url']}';
    });
    if (!ok || !context.mounted) return;
    await showInvite(context, name: name, url: url!, until: _until(i));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final groups = {for (final g in facts.groups) g['id']: '${g['name']}'};
    int number(Record i, String key) => (i[key] as num?)?.toInt() ?? 0;
    final open = [
      for (final i in facts.invites)
        if ((_until(i)?.isAfter(DateTime.now()) ?? false) &&
            (number(i, 'max_uses') == 0 ||
                number(i, 'uses') < number(i, 'max_uses')))
          i,
    ];
    return ListView(
      padding: const EdgeInsets.only(bottom: AppTokens.space24),
      children: [
        Padding(
          padding: const EdgeInsets.all(AppTokens.space12),
          child: FilledButton.icon(
            onPressed: () => _invite(context, ref),
            icon: const Icon(LucideIcons.userPlus, size: 18),
            label: Text(l10n.groupInvite),
          ),
        ),
        SectionTitle(l10n.orgInvitesOpen),
        if (open.isEmpty) _note(context, l10n.orgInvitesNone),
        for (final i in open)
          Builder(builder: (context) {
            final name = groups[i['band']] ?? org.name;
            return StudioRow(
              icon: LucideIcons.link,
              title: name,
              subtitle: [
                l10n.inviteUntil(MaterialLocalizations.of(context)
                    .formatMediumDate(_until(i)!)),
                number(i, 'max_uses') == 0
                    ? l10n.orgInviteUsed(number(i, 'uses'))
                    : l10n.orgInviteUsedOf(
                        number(i, 'uses'), number(i, 'max_uses')),
              ].join(' · '),
              onTap: () => _show(context, ref, i, name),
              trailing: IconButton(
                tooltip: '$name: ${l10n.orgInviteRevoke}',
                icon: const Icon(LucideIcons.x, size: 18),
                onPressed: () async {
                  if (await confirmDialog(context,
                      title: l10n.orgInviteRevoke,
                      body: l10n.orgInviteRevokeBody)) {
                    await change((api) => api
                        .update('invites', '${i['id']}', {'revoked': true}));
                  }
                },
              ),
            );
          }),
      ],
    );
  }
}

class _RulesTab extends ConsumerWidget {
  const _RulesTab(
      {required this.org, required this.facts, required this.change});

  final Organization org;
  final _Facts facts;
  final _Change change;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    Future<bool> set(Record body) =>
        change((api) => api.update('organizations', org.remoteId!, body));
    String decided(String mode) =>
        mode == 'on' ? l10n.orgRuleServerYes : l10n.orgRuleServerNo;

    Widget toggle(String title, String hint, String? mode, String key) {
      if (mode == null) return const SizedBox.shrink();
      final mine = mode == 'organizations';
      return SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
        title: Text(title),
        subtitle: Text(mine ? hint : decided(mode)),
        value: mine ? facts.org[key] == true : mode == 'on',
        onChanged: mine ? (on) => set({key: on}) : null,
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: AppTokens.space24),
      children: [
        _note(context, l10n.orgRulesHint),
        if (facts.copies case final mode?)
          Padding(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: DropdownButtonFormField<String>(
              key: ValueKey('${facts.org['copies']} $mode'),
              isExpanded: true,
              initialValue: mode == 'organizations'
                  ? '${facts.org['copies'] ?? ''}'
                  : mode == 'on'
                      ? 'yes'
                      : 'no',
              decoration: InputDecoration(
                labelText: l10n.orgCopies,
                helperText:
                    mode == 'organizations' ? l10n.orgCopiesHint : decided(mode),
                helperMaxLines: 6,
              ),
              items: [
                for (final (value, text) in [
                  ('', l10n.orgCopiesGroups),
                  ('yes', l10n.orgCopiesYes),
                  ('no', l10n.orgCopiesNo),
                ])
                  DropdownMenuItem(value: value, child: Text(text)),
              ],
              onChanged:
                  mode == 'organizations' ? (v) => set({'copies': v}) : null,
            ),
          ),
        toggle(l10n.privateAllow, l10n.privateAllowHint, facts.privateLibraries,
            'private_libraries'),
        toggle(l10n.guestsAllow, l10n.guestsAllowHint, facts.guestSets,
            'guest_sets'),
        SectionTitle(l10n.orgMore),
        _note(context, l10n.organizationRights),
        StudioRow(
          icon: LucideIcons.externalLink,
          title: l10n.orgAccountPage,
          subtitle: l10n.orgAccountPageHint,
          onTap: () {
            final server = ref
                .read(serversProvider)
                .value
                ?.where((s) => s.id == org.serverId)
                .firstOrNull;
            if (server != null) openAccountPage(context, ref, server);
          },
        ),
        StudioRow(
          icon: LucideIcons.trash2,
          title: l10n.orgClose,
          subtitle: l10n.orgCloseHint,
          onTap: () => _close(context, ref),
        ),
      ],
    );
  }

  Future<void> _close(BuildContext context, WidgetRef ref) async {
    final router = GoRouter.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _CloseDialog(name: org.name),
    );
    if (ok != true || !context.mounted) return;
    final done = await tryOnline(
        context,
        () => ref.read(syncControllerProvider.notifier).online(org.serverId!,
            (api) => api.delete('organizations', org.remoteId!)));
    if (done) router.go('/collaborate');
  }
}

/// Closing takes everything away from everybody: the name has to be typed.
class _CloseDialog extends StatefulWidget {
  const _CloseDialog({required this.name});

  final String name;

  @override
  State<_CloseDialog> createState() => _CloseDialogState();
}

class _CloseDialogState extends State<_CloseDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.orgClose),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.orgCloseBody),
            const SizedBox(height: AppTokens.space12),
            TextField(
              controller: _name,
              autocorrect: false,
              decoration:
                  InputDecoration(labelText: l10n.orgCloseType(widget.name)),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.songCancel),
        ),
        FilledButton(
          onPressed: _name.text.trim() == widget.name.trim()
              ? () => Navigator.pop(context, true)
              : null,
          child: Text(l10n.orgClose),
        ),
      ],
    );
  }
}

class _LogTab extends StatelessWidget {
  const _LogTab({required this.facts});

  final _Facts facts;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    return ListView(
      padding: const EdgeInsets.only(bottom: AppTokens.space24),
      children: [
        _note(context, facts.log.isEmpty ? l10n.orgLogNone : l10n.orgLogHint),
        for (final e in facts.log)
          StudioRow(
            title: organizationLogText(context, e),
            subtitle: [
              if (DateTime.tryParse('${e['created']}') case final at?)
                DateFormat.yMMMd(locale).add_Hm().format(at.toLocal()),
              (e['details'] as Map?)?['operator'] == true
                  ? l10n.orgLogOperator
                  : '${e['actor_name']}'.isEmpty
                      ? l10n.orgLogGone
                      : '${e['actor_name']}',
              if ('${e['band_name'] ?? ''}'.isNotEmpty) '${e['band_name']}',
            ].join(' · '),
          ),
      ],
    );
  }
}

String _logKind(AppLocalizations l10n, Object? kind) => switch (kind) {
      'songs' => l10n.trashSong,
      'setlists' => l10n.trashSet,
      'attachments' || 'song_media' => l10n.trashFile,
      'song_versions' => l10n.trashVersion,
      'polls' => l10n.trashPoll,
      'rehearsals' => l10n.trashRehearsal,
      'events' => l10n.trashDate,
      'posts' => l10n.trashPost,
      'bands' => l10n.orgLogGroup,
      'organizations' => l10n.organizationTitle,
      _ => '',
    };

/// An entry of the log as a sentence.
String organizationLogText(BuildContext context, Record entry) {
  final l10n = context.l10n;
  final d = switch (entry['details']) {
    final Map<Object?, Object?> m => m,
    _ => const <Object?, Object?>{},
  };
  final person = '${entry['person_name'] ?? ''}'.isEmpty
      ? l10n.orgLogSomebody
      : '${entry['person_name']}';
  final kind = _logKind(l10n, d['kind']);
  final what = kind.isEmpty ? '${d['title']}' : '$kind ${d['title'] ?? ''}';
  String role(Object? r) => d['scope'] == 'organization'
      ? organizationRoleName(context, r as String?)
      : groupRoleName(context, r as String?);
  return switch (entry['action']) {
    'role_changed' => l10n.orgLogRole(person, role(d['from']), role(d['to'])),
    'member_added' => l10n.orgLogAdded(person, role(d['role'])),
    'member_removed' => l10n.orgLogRemoved(person),
    'member_left' => l10n.orgLogLeft,
    'member_joined' => l10n.orgLogJoined,
    'invite_created' => l10n.orgLogInvite((d['days'] as num?)?.toInt() ?? 7),
    'invite_revoked' => l10n.orgLogInviteRevoked,
    'deleted' => l10n.orgLogDeleted(what),
    'restored' => l10n.orgLogRestored(what),
    'purged' => l10n.orgLogPurged(what),
    'group_created' => l10n.orgLogGroupCreated,
    'renamed' => l10n.orgLogRenamed('${d['from']}', '${d['to']}'),
    'rule_changed' => l10n.orgLogRule(switch (d['rule']) {
        'copies' => l10n.orgCopies,
        'private_libraries' => l10n.privateAllow,
        'guest_sets' => l10n.guestsAllow,
        'storage_limit_mb' => l10n.orgLogLimit,
        final other => '$other',
      }),
    'account_deleted' => l10n.orgLogAccountDeleted,
    'read_keys_on' ||
    'read_keys_off' ||
    'read_key_created' ||
    'read_key_revoked' =>
      l10n.orgLogKeys,
    'exported' => l10n.orgLogExported,
    'imported' => l10n.orgLogImported,
    final other => '$other',
  };
}
