import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/info_pill.dart';
import 'package:songsetcentral/core/widgets/music_sign.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart'
    show groupNameProvider;
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/data/version_rights.dart';
import 'package:songsetcentral/features/songs/widgets/edition_widgets.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The versions of a song: the original, those of the person's groups and
/// their own. Tapping one shows it; nothing here changes the song.
class SongVersionsTab extends ConsumerWidget {
  const SongVersionsTab({super.key, required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final viewAsync = ref.watch(songVersionViewProvider(songRequest(songId)));
    final versions = ref.watch(songVersionsProvider(songId)).value ?? const [];

    return viewAsync.when(
      loading: () => const LoadingState(),
      error: (_, _) => const ErrorState(),
      data: (view) {
        if (view == null) return const SizedBox.shrink();
        final song = view.original;
        final groups = ref.watch(songGroupsProvider(song)).value ?? const [];
        final personal = [
          for (final v in versions)
            if (v.workspaceId == null && !v.inSet) v,
        ];
        final uses =
            ref.watch(setsOfVersionsProvider(songId)).value ?? const {};
        final inSets = [
          for (final v in versions)
            if (v.inSet)
              if (uses[v.id] case final use?) (version: v, use: use),
        ];
        return ListView(
          padding: const EdgeInsets.fromLTRB(
              AppTokens.space16, AppTokens.space12, AppTokens.space16, 96),
          children: [
            _OriginalCard(song: song, shown: view.version == null),
            EditionsSection(songId: songId),
            for (final group in groups)
              _VersionSection(
                title: group.name,
                song: song,
                group: group,
                shownId: view.version?.id,
                versions: [
                  for (final v in versions)
                    if (v.workspaceId == group.id && !v.inSet) v,
                ],
              ),
            _VersionSection(
              title: l10n.versionPersonal,
              song: song,
              group: null,
              shownId: view.version?.id,
              versions: personal,
            ),
            if (inSets.isNotEmpty) ...[
              const SizedBox(height: AppTokens.space20),
              Row(
                children: [
                  Icon(LucideIcons.listMusic,
                      size: 16, color: context.palette.muted),
                  const SizedBox(width: AppTokens.space8),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child:
                          Text(l10n.versionsInSets, style: _titleStyle(context)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.space8),
              for (final x in inSets) ...[
                _SetVersionCard(song: song, version: x.version, use: x.use),
                const SizedBox(height: AppTokens.space12),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _OriginalCard extends ConsumerWidget {
  const _OriginalCard({required this.song, required this.shown});

  final Song song;
  final bool shown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Semantics(
      selected: shown,
      button: true,
      child: GlassCard(
        onTap: () => ref
            .read(songRepositoryProvider)
            .setActiveVersion(song.id, originalVersionId),
        child: Row(
          children: [
            _ShownIcon(shown: shown, icon: LucideIcons.music),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.versionOriginal, style: _titleStyle(context)),
                  Text(
                    l10n.versionOriginalHint,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: context.palette.muted),
                  ),
                ],
              ),
            ),
            if (shown)
              InfoPill(
                label: l10n.versionActive,
                color: context.palette.success,
              ),
          ],
        ),
      ),
    );
  }
}

TextStyle? _titleStyle(BuildContext context) => Theme.of(context)
    .textTheme
    .titleSmall
    ?.copyWith(fontWeight: FontWeight.w700);

class _ShownIcon extends StatelessWidget {
  const _ShownIcon({required this.shown, required this.icon});

  final bool shown;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Icon(
        shown ? LucideIcons.checkCircle2 : icon,
        color: shown ? context.palette.success : context.palette.muted,
      );
}

/// The version a set plays; opens the song in that set, where it is changed.
class _SetVersionCard extends ConsumerWidget {
  const _SetVersionCard({
    required this.song,
    required this.version,
    required this.use,
  });

  final Song song;
  final SongVersion version;
  final SetUse use;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final played = viewSong(song, version).song;
    final group = ref.watch(groupNameProvider(use.set.workspaceId));
    final date = use.set.gigDate;
    return Semantics(
      button: true,
      child: GlassCard(
        onTap: () => context.push(Uri(
          path: '/setlists/${use.set.id}/song',
          queryParameters: {'item': use.item.id},
        ).toString()),
        child: Row(
          children: [
            Icon(LucideIcons.listMusic, color: context.palette.muted),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(use.set.name, style: _titleStyle(context)),
                  if (group != null || date != null)
                    Text(
                      [
                        ?group,
                        if (date != null)
                          MaterialLocalizations.of(context)
                              .formatMediumDate(date),
                      ].join(' · '),
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: context.palette.muted),
                    ),
                  const SizedBox(height: AppTokens.space4),
                  Wrap(
                    spacing: AppTokens.space8,
                    runSpacing: AppTokens.space4,
                    children: [
                      if ((played.songKey ?? '').isNotEmpty)
                        InfoPill(
                            sign: MusicSign.key,
                            label: spelled(played.songKey!),
                            name: l10n.songKeyNow(spelled(played.songKey!))),
                      if (version.capo > 0)
                        InfoPill(
                            sign: MusicSign.capo,
                            label: '${version.capo}',
                            name: l10n.viewCapoAt(version.capo)),
                      if (played.bpm != null)
                        InfoPill(label: '${played.bpm} BPM'),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(LucideIcons.chevronRight, size: 18),
          ],
        ),
      ),
    );
  }
}

class _VersionSection extends ConsumerWidget {
  const _VersionSection({
    required this.title,
    required this.song,
    required this.group,
    required this.versions,
    required this.shownId,
  });

  final String title;
  final Song song;
  final Workspace? group;
  final List<SongVersion> versions;
  final String? shownId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final organization =
        ref.watch(organizationProvider(group?.organizationId));
    final mayCreate =
        group == null || mayCreateVersion(group!, organization);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppTokens.space20),
        Row(
          children: [
            Icon(group == null ? LucideIcons.user : LucideIcons.users,
                size: 16, color: context.palette.muted),
            const SizedBox(width: AppTokens.space8),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: _titleStyle(context)),
              ),
            ),
            if (mayCreate)
              TextButton.icon(
                onPressed: () => createVersionDialog(context, ref, song,
                    group: group),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(l10n.versionNew),
              ),
          ],
        ),
        const SizedBox(height: AppTokens.space8),
        for (final v in versions) ...[
          _VersionCard(
            song: song,
            version: v,
            group: group,
            shown: v.id == shownId,
          ),
          const SizedBox(height: AppTokens.space12),
        ],
      ],
    );
  }
}

class _VersionCard extends ConsumerWidget {
  const _VersionCard({
    required this.song,
    required this.version,
    required this.group,
    required this.shown,
  });

  final Song song;
  final SongVersion version;
  final Workspace? group;
  final bool shown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final v = version;
    final rights = ref.watch(versionRightsProvider(v));
    final view = viewSong(song, v);
    final key = spelled(view.song.songKey ?? '');
    final steps = view.sequence;
    return Semantics(
      selected: shown,
      button: true,
      child: GlassCard(
        onTap: () =>
            ref.read(songRepositoryProvider).setActiveVersion(song.id, v.id),
        child: Row(
          children: [
            _ShownIcon(shown: shown, icon: LucideIcons.gitBranch),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(v.name, style: _titleStyle(context)),
                  const SizedBox(height: AppTokens.space4),
                  Wrap(
                    spacing: AppTokens.space8,
                    runSpacing: AppTokens.space4,
                    children: [
                      if (v.isDefault)
                        InfoPill(
                          label: l10n.versionDefault,
                          icon: LucideIcons.star,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      if (key.isNotEmpty)
                        InfoPill(
                            sign: MusicSign.key,
                            label: key,
                            name: l10n.songKeyNow(key)),
                      if (v.capo > 0)
                        InfoPill(
                            sign: MusicSign.capo,
                            label: '${v.capo}',
                            name: l10n.viewCapoAt(v.capo)),
                      if (view.song.bpm != null)
                        InfoPill(label: '${view.song.bpm} BPM'),
                      if ((v.timeSignature ?? '').isNotEmpty)
                        InfoPill(label: v.timeSignature!),
                      if ((v.style ?? '').isNotEmpty) InfoPill(label: v.style!),
                      if (group != null) _PolicyPill(policy: v.editPolicy),
                      if (v.conflictJson != null || v.syncError != null)
                        InfoPill(
                          label: l10n.syncNeedsDecision,
                          icon: LucideIcons.alertTriangle,
                          color: context.palette.warning,
                        ),
                    ],
                  ),
                  if (steps != null) ...[
                    const SizedBox(height: AppTokens.space4),
                    Text(
                      describeSequence(context, steps),
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: context.palette.muted),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              tooltip: l10n.versionEdit,
              icon: Icon(
                rights.edit ? LucideIcons.pencil : LucideIcons.eye,
                size: 18,
              ),
              onPressed: () =>
                  context.push('/songs/${song.id}/version/${v.id}'),
            ),
            _VersionMenu(song: song, version: v, group: group, rights: rights),
          ],
        ),
      ),
    );
  }
}

/// "Strophe 1 · 2× Refrain · Takte 9–16".
String describeSequence(BuildContext context, List<SequenceStep> steps) => [
      for (final s in steps)
        [
          if (s.repeat > 1) context.l10n.sequenceRepeat(s.repeat),
          if (s.label.isNotEmpty)
            s.label
          else if (s.hasBars)
            context.l10n.sequenceBars(s.from!, s.to ?? s.from!),
        ].join(' '),
    ].join(' · ');

class _PolicyPill extends StatelessWidget {
  const _PolicyPill({required this.policy});

  final String policy;

  @override
  Widget build(BuildContext context) => InfoPill(
        label: policyName(context, policy),
        icon: policy == policyLocked ? LucideIcons.lock : LucideIcons.pencil,
        color: context.palette.muted,
      );
}

String policyName(BuildContext context, String policy) => switch (policy) {
      policyLocked => context.l10n.versionPolicyLocked,
      policyAll => context.l10n.versionPolicyAll,
      _ => context.l10n.versionPolicyLeaders,
    };

class _VersionMenu extends ConsumerWidget {
  const _VersionMenu({
    required this.song,
    required this.version,
    required this.group,
    required this.rights,
  });

  final Song song;
  final SongVersion version;
  final Workspace? group;
  final VersionRights rights;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final repo = ref.read(songRepositoryProvider);
    final targets = [
      for (final g in ref.watch(songGroupsProvider(song)).value ?? const <Workspace>[])
        if (g.id != group?.id &&
            mayCreateVersion(
                g, ref.watch(organizationProvider(g.organizationId))))
          g,
    ];

    Future<void> copyTo(Workspace? target) async {
      final messenger = ScaffoldMessenger.of(context);
      final id = await repo.createVersion(
        songId: song.id,
        name: target == group
            ? l10n.versionCopyName(version.name)
            : version.name,
        workspaceId: target?.id,
        editPolicy: target == null ? null : defaultPolicy(target),
        copyOf: version,
      );
      if (target == null) await repo.setActiveVersion(song.id, id);
      messenger.showSnackBar(SnackBar(content: Text(l10n.versionCopied)));
    }

    return PopupMenuButton<VoidCallback>(
      onSelected: (run) => run(),
      itemBuilder: (_) => [
        if (group != null && rights.chooseDefault)
          PopupMenuItem(
            value: () => repo.setDefaultVersion(
              songId: song.id,
              workspaceId: group!.id,
              versionId: version.isDefault ? null : version.id,
            ),
            child: Text(version.isDefault
                ? l10n.versionClearDefault
                : l10n.versionMakeDefault),
          ),
        PopupMenuItem(
          value: () => copyTo(null),
          child: Text(l10n.versionCopyOwn),
        ),
        for (final g in targets)
          PopupMenuItem(
            value: () => copyTo(g),
            child: Text(l10n.versionCopyTo(g.name)),
          ),
        if (rights.delete)
          PopupMenuItem(
            value: () async {
              final messenger = ScaffoldMessenger.of(context);
              await repo.deleteVersion(version.id);
              messenger.showSnackBar(SnackBar(
                content: Text(l10n.versionDeleted),
                persist: false,
                action: SnackBarAction(
                  label: l10n.undo,
                  onPressed: () => repo.restoreVersion(version.id),
                ),
              ));
            },
            child: Text(l10n.a11yDelete),
          ),
      ],
    );
  }
}

/// Asks for a name, creates the version and opens it.
Future<void> createVersionDialog(
  BuildContext context,
  WidgetRef ref,
  Song song, {
  Workspace? group,
}) async {
  final l10n = context.l10n;
  final controller = TextEditingController();
  final name = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.versionNew),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: l10n.versionName,
          hintText: l10n.versionExamples,
        ),
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.songCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text.trim()),
          child: Text(l10n.songSave),
        ),
      ],
    ),
  );
  if (name == null || name.isEmpty) return;
  final repo = ref.read(songRepositoryProvider);
  final id = await repo.createVersion(
    songId: song.id,
    name: name,
    workspaceId: group?.id,
    editPolicy: group == null ? null : defaultPolicy(group),
  );
  await repo.setActiveVersion(song.id, id);
  if (context.mounted) context.push('/songs/${song.id}/version/$id');
}
