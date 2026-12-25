import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart'
    show setlistGroupsProvider;
import 'package:songsetcentral/features/songs/data/songs_providers.dart'
    show currentGroupProvider;
import 'package:songsetcentral/features/songs/data/version_providers.dart'
    show groupsProvider;
import 'package:songsetcentral/l10n/l10n.dart';

/// Asks which group something new is for. '' = only this person, null =
/// cancelled. Without groups to plan for nothing is asked.
Future<String?> chooseDateGroup(BuildContext context, WidgetRef ref,
    {bool personal = true}) async {
  final groups = ref.read(setlistGroupsProvider);
  if (groups.isEmpty) return '';
  final current = ref.read(currentGroupProvider);
  return showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(context.l10n.dateFor),
      children: [
        for (final Workspace g in [
          ...groups.where((g) => g.id == current),
          ...groups.where((g) => g.id != current),
        ])
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, g.id),
            child: Text(g.name),
          ),
        if (personal)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, ''),
            child: Text(context.l10n.dateOnlyMe),
          ),
      ],
    ),
  );
}

/// Which group a date is for; one's own can be given to a group.
class DateGroupLine extends ConsumerWidget {
  const DateGroupLine({
    super.key,
    required this.workspaceId,
    required this.onGive,
  });

  final String workspaceId;
  final Future<void> Function(String groupId) onGive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final name = ref.watch(groupNameProvider(workspaceId));
    final groups = ref.watch(setlistGroupsProvider);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppTokens.space8,
      children: [
        Icon(name == null ? LucideIcons.user : LucideIcons.users,
            size: 18, color: context.palette.muted),
        Text(name ?? l10n.dateOnlyMe),
        if (name == null && groups.isNotEmpty)
          TextButton(
            onPressed: () async {
              final id = await chooseDateGroup(context, ref, personal: false);
              if (id != null && id.isNotEmpty) await onGive(id);
            },
            child: Text(l10n.dateGiveGroup),
          ),
      ],
    );
  }
}

/// Coming, perhaps, not coming: the own reply and, in a group, everyone's.
class RepliesCard extends ConsumerWidget {
  const RepliesCard({
    super.key,
    required this.targetId,
    required this.workspaceId,
  });

  final String targetId;
  final String workspaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final replies = ref.watch(repliesProvider((targetId, workspaceId))).value;
    final mine = replies?.mine;
    final groups = ref.watch(groupsProvider).value ?? const <Workspace>[];
    final here = groups.where((g) => g.id == workspaceId).firstOrNull;
    final group = here != null;
    // Admins see the dates of all groups, but only members are asked.
    final asked = here == null || here.myRole != null;
    String names(String status) => [
          for (final r in replies?.all ?? const <Reply>[])
            if (r.status == status)
              [
                r.name.isEmpty ? l10n.replyUnknown : r.name,
                if (r.note.isNotEmpty) '(${r.note})',
              ].join(' '),
        ].join(', ');
    Widget line(IconData icon, String label, int count, String who) => Padding(
          padding: const EdgeInsets.only(top: AppTokens.space8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 16, color: context.palette.muted),
              const SizedBox(width: AppTokens.space8),
              Expanded(child: Text(who.isEmpty ? '$label: $count' : '$label: $count · $who')),
            ],
          ),
        );

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (asked) Text(l10n.eventRsvpHeading,
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          if (asked) const SizedBox(height: AppTokens.space12),
          if (asked) WrappingChoice<String>(
            emptySelectionAllowed: true,
            segments: [
              ButtonSegment(value: 'yes', label: Text(l10n.eventRsvpYes)),
              ButtonSegment(value: 'maybe', label: Text(l10n.eventRsvpMaybe)),
              ButtonSegment(value: 'no', label: Text(l10n.eventRsvpNo)),
            ],
            selected: {?mine?.status},
            onSelectionChanged: (sel) {
              if (sel.isEmpty) return;
              ref
                  .read(replyRepositoryProvider)
                  .reply(targetId, workspaceId, sel.first);
            },
          ),
          if (!asked)
            const SizedBox.shrink()
          else if (mine == null) ...[
            const SizedBox(height: AppTokens.space8),
            Text(l10n.eventRsvpNone,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: context.palette.muted)),
          ] else if (group)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => _note(context, ref, mine),
                icon: const Icon(LucideIcons.messageSquare, size: 16),
                label: Text(mine.note.isEmpty ? l10n.replyNoteAdd : mine.note),
              ),
            ),
          if (group && replies != null) ...[
            line(LucideIcons.check, l10n.eventRsvpYes, replies.count('yes'),
                names('yes')),
            line(LucideIcons.helpCircle, l10n.eventRsvpMaybe,
                replies.count('maybe'), names('maybe')),
            line(LucideIcons.x, l10n.eventRsvpNo, replies.count('no'),
                names('no')),
            if (replies.open.isNotEmpty)
              line(LucideIcons.clock, l10n.replyOpen, replies.open.length,
                  replies.open.join(', ')),
          ],
        ],
      ),
    );
  }

  Future<void> _note(BuildContext context, WidgetRef ref, Reply mine) async {
    final l10n = context.l10n;
    final controller = TextEditingController(text: mine.note);
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.replyNoteAdd),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 200,
          decoration: InputDecoration(labelText: l10n.replyNote),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(l10n.songSave),
          ),
        ],
      ),
    );
    if (note == null) return;
    await ref
        .read(replyRepositoryProvider)
        .reply(targetId, workspaceId, mine.status, note: note.trim());
  }
}
