import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/groups/local_group_dialogs.dart';
import 'package:songsetcentral/features/groups/places.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart'
    show setlistGroupsProvider;
import 'package:songsetcentral/features/songs/data/version_providers.dart'
    show groupsProvider;
import 'package:songsetcentral/l10n/l10n.dart';

/// Which group a date is for. One's own can be given to a group of a server,
/// and be in groups on this device.
class DateGroupLine extends ConsumerWidget {
  const DateGroupLine({
    super.key,
    required this.kind,
    required this.id,
    required this.workspaceId,
    required this.onGive,
  });

  final LocalKind kind;
  final String id;
  final String workspaceId;
  final Future<void> Function(String groupId) onGive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final shared = ref.watch(groupTitleProvider(workspaceId));
    final place = placeLine(context, ref, kind, id, workspaceId);
    final groups = ref.watch(setlistGroupsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
                shared != null
                    ? serverPlaceIcon
                    : place == null
                        ? LucideIcons.user
                        : localPlaceIcon,
                size: 18,
                color: context.palette.muted),
            const SizedBox(width: AppTokens.space8),
            Expanded(child: Text(place ?? l10n.dateOnlyMe)),
          ],
        ),
        if (shared == null)
          Wrap(
            spacing: AppTokens.space8,
            children: [
              TextButton(
                onPressed: () => chooseLocalGroups(context, ref, kind, [id]),
                child: Text(l10n.localManage),
              ),
              if (groups.isNotEmpty)
                TextButton(
                  onPressed: () async {
                    final to = await chooseGroup(context, ref,
                        title: l10n.dateFor, local: false, personal: false);
                    if (to?.workspaceId case final id?) await onGive(id);
                  },
                  child: Text(l10n.dateGiveGroup),
                ),
            ],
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
