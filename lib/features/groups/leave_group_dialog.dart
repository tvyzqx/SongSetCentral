import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/group_rules.dart';
import 'package:songsetcentral/features/groups/data/leave_group.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/songs/data/keep_copies.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Leaves [group], after asking which of its songs stay as copies. What was
/// marked before (see [KeepCopies]) stays in any case. Where the group allows
/// no copies, nothing is asked and marks do not count.
Future<void> leaveGroup(BuildContext context, WidgetRef ref, Workspace group,
    WorkspaceMember me) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  // The page of the group is empty as soon as it is left.
  final router = GoRouter.of(context);
  final leaver = ref.read(groupLeaverProvider);
  final plan = await leaver.plan(group);
  final may = mayCopyFrom(
      group, ref.read(organizationProvider(group.organizationId)));
  final marked = may ? ref.read(keepCopiesProvider) : const <String, String>{};
  if (!context.mounted) return;
  final chosen = {if (may) for (final s in plan.going) s.id};
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(builder: (context, setState) {
      final fixed = {
        for (final s in plan.going)
          if (marked.containsKey(s.id)) s.id,
      };
      final muted = Theme.of(context)
          .textTheme
          .bodySmall
          ?.copyWith(color: context.palette.muted);
      return AlertDialog(
        title: Text(l10n.groupLeave),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (plan.going.isEmpty)
                  Text(l10n.leaveNoSongs)
                else if (!may)
                  Text(l10n.leaveNoCopies(plan.going.length))
                else ...[
                  Text(l10n.leaveSongs(plan.going.length)),
                  const SizedBox(height: AppTokens.space8),
                  Wrap(
                    spacing: AppTokens.space8,
                    children: [
                      TextButton(
                        onPressed: () => setState(
                            () => chosen.addAll([for (final s in plan.going) s.id])),
                        child: Text(l10n.leaveKeepAll),
                      ),
                      TextButton(
                        onPressed: () => setState(() => chosen
                          ..clear()
                          ..addAll(fixed)),
                        child: Text(l10n.leaveKeepNone),
                      ),
                    ],
                  ),
                  for (final s in plan.going)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: chosen.contains(s.id),
                      title: Text(s.title),
                      subtitle:
                          fixed.contains(s.id) ? Text(l10n.leaveMarked) : null,
                      onChanged: fixed.contains(s.id)
                          ? null
                          : (v) => setState(() =>
                              v! ? chosen.add(s.id) : chosen.remove(s.id)),
                    ),
                ],
                const SizedBox(height: AppTokens.space8),
                Text(may ? l10n.leaveSets : l10n.leaveSetsOnly, style: muted),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.groupLeave),
          ),
        ],
      );
    }),
  );
  if (ok != true || !context.mounted) return;
  final sync = ref.read(syncControllerProvider.notifier);
  var missing = 0;
  final failed = <String>[];
  final left = await tryOnline(
    context,
    () => sync.alone(group.serverId!, () async {
      await sync.online(
        group.serverId!,
        thenSync: false,
        (api) => api.update('memberships', me.remoteId!, {'deleted': true}),
      );
      // Out of the group; the next sync takes the rest away.
      Future<void> each(Song s, Future<void> Function() run) async {
        try {
          await run();
        } catch (e, st) {
          talker.handle(e, st, 'Keeping a copy');
          failed.add(s.title);
        }
      }

      for (final s in plan.going) {
        if (!chosen.contains(s.id) && !marked.containsKey(s.id)) continue;
        await each(s, () async {
          missing += await leaver.keep(s, group, wanted: marked[s.id]);
        });
      }
      for (final s in plan.staying) {
        if (marked[s.id] case final v?) {
          await each(s, () => leaver.keepVersion(s, group, wanted: v));
        }
      }
    }),
  );
  if (!left) return;
  if (failed.isNotEmpty || missing > 0) {
    messenger.showSnackBar(SnackBar(
        content: Text(failed.isNotEmpty
            ? l10n.leaveFailed(failed.join(', '))
            : l10n.leaveMissing(missing))));
  }
  router.go('/collaborate');
}
