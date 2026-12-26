import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:songsetcentral/core/notifications/notification_service.dart';
import 'package:songsetcentral/core/notifications/reminder_scheduler.dart';
import 'package:songsetcentral/core/notifications/reminders.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Whether and when this device reminds of dates.
class RemindersCard extends ConsumerWidget {
  const RemindersCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted =
        theme.textTheme.bodySmall?.copyWith(color: context.palette.muted);
    if (!NotificationService.supported) {
      return GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.remindersNotHere),
            TextButton(
              onPressed: () => context.push('/collaborate/calendar'),
              child: Text(l10n.calendarSubscribe),
            ),
          ],
        ),
      );
    }
    final s = ref.watch(reminderSettingsProvider).value ??
        const ReminderSettings();
    final notifier = ref.read(reminderSettingsProvider.notifier);
    String label(int? hours) => hours == null
        ? l10n.remindersNever
        : hours < 24
            ? l10n.remindersHours(hours)
            : l10n.remindersDays(hours ~/ 24);
    Widget choice(String title, int? value, void Function(int? hours) set) =>
        Padding(
          padding: const EdgeInsets.only(top: AppTokens.space12),
          child: DropdownButtonFormField<int?>(
            initialValue: value,
            isExpanded: true,
            decoration: InputDecoration(labelText: title),
            items: [
              for (final h in [null, ...ReminderSettings.choices])
                DropdownMenuItem(value: h, child: Text(label(h))),
            ],
            onChanged: set,
          ),
        );
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.remindersOn),
            subtitle: Text(l10n.remindersHint, style: muted),
            value: s.on,
            onChanged: (on) async {
              final messenger = ScaffoldMessenger.of(context);
              if (on &&
                  !await ref
                      .read(notificationServiceProvider)
                      .ensurePermission()) {
                messenger.showSnackBar(
                    SnackBar(content: Text(l10n.remindersDenied)));
                return;
              }
              await notifier.save(s.copyWith(on: on));
            },
          ),
          if (s.on) ...[
            choice(l10n.remindersEvents, s.eventHours,
                (h) => notifier.save(s.copyWith(eventHours: () => h))),
            choice(l10n.remindersRehearsals, s.rehearsalHours,
                (h) => notifier.save(s.copyWith(rehearsalHours: () => h))),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.remindersReplies),
              subtitle: Text(l10n.remindersRepliesHint, style: muted),
              value: s.replies,
              onChanged: (v) => notifier.save(s.copyWith(replies: v)),
            ),
            Text(
              l10n.remindersPlanned(
                  ref.watch(reminderSchedulerProvider).value ?? 0),
              style: muted,
            ),
          ],
        ],
      ),
    );
  }
}
