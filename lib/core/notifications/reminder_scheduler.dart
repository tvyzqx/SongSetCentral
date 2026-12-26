import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:songsetcentral/core/locale/locale_settings.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/notifications/notification_service.dart';
import 'package:songsetcentral/core/notifications/reminders.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';

class ReminderSettingsNotifier extends AsyncNotifier<ReminderSettings> {
  static const _on = 'reminders_on';
  static const _events = 'reminders_events';
  static const _rehearsals = 'reminders_rehearsals';
  static const _replies = 'reminders_replies';

  @override
  Future<ReminderSettings> build() async {
    final prefs = await ref.watch(sharedPreferencesProvider.future);
    int? hours(String key, int usual) => switch (prefs.getInt(key)) {
          null => usual,
          0 => null,
          final h => h,
        };
    return ReminderSettings(
      on: prefs.getBool(_on) ?? false,
      eventHours: hours(_events, 24),
      rehearsalHours: hours(_rehearsals, 3),
      replies: prefs.getBool(_replies) ?? true,
    );
  }

  Future<void> save(ReminderSettings s) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setBool(_on, s.on);
    await prefs.setInt(_events, s.eventHours ?? 0);
    await prefs.setInt(_rehearsals, s.rehearsalHours ?? 0);
    await prefs.setBool(_replies, s.replies);
    state = AsyncData(s);
  }
}

final reminderSettingsProvider =
    AsyncNotifierProvider<ReminderSettingsNotifier, ReminderSettings>(
        ReminderSettingsNotifier.new);

/// Reads what there is to be reminded of.
Future<List<Reminder>> readReminders(
    AppDatabase db, ReminderSettings settings, DateTime now) async {
  if (!settings.on) return const [];
  final me = {
    'local-user',
    for (final s in await db.select(db.servers).get()) ?s.userId,
  };
  return planReminders(
    settings: settings,
    now: now,
    events: await (db.select(db.events)
          ..where((t) =>
              t.deleted.equals(false) & t.startsAt.isBiggerThanValue(now)))
        .get(),
    rehearsals: await (db.select(db.rehearsals)
          ..where((t) =>
              t.deleted.equals(false) & t.startsAt.isBiggerThanValue(now)))
        .get(),
    polls: await (db.select(db.availabilityPolls)
          ..where((t) => t.deleted.equals(false) & t.closed.equals(false)))
        .get(),
    replied: {
      for (final r in await (db.select(db.eventRsvps)
            ..where((t) => t.deleted.equals(false) & t.userId.isIn(me)))
          .get())
        r.eventId: r.status,
    },
    answered: {
      for (final r in await (db.select(db.availabilityResponses)
            ..where((t) => t.deleted.equals(false) & t.userId.isIn(me)))
          .get())
        r.pollId,
    },
    notAsked: {
      for (final g in await (db.select(db.workspaces)
            ..where((t) => t.myRole.isNull() & t.serverId.isNotNull()))
          .get())
        g.id,
    },
  );
}

/// Keeps what the device has planned in step with dates, replies and
/// settings. Everything is planned anew each time: simple, and nothing old can
/// be left over. The state is how many are planned.
class ReminderScheduler extends AsyncNotifier<int> {
  Timer? _soon;

  @override
  Future<int> build() async {
    final db = ref.watch(appDatabaseProvider);
    final settings = await ref.watch(reminderSettingsProvider.future);
    final locale = await ref.watch(localeSettingsProvider.future);
    final service = ref.watch(notificationServiceProvider);
    if (!NotificationService.supported) return 0;
    final changes = db
        .tableUpdates(TableUpdateQuery.onAllTables([
          db.events, db.rehearsals, db.availabilityPolls, db.eventRsvps, //
          db.availabilityResponses, db.workspaces, //
        ]))
        .listen((_) {
      _soon?.cancel();
      _soon = Timer(const Duration(seconds: 5), ref.invalidateSelf);
    });
    ref.onDispose(() {
      _soon?.cancel();
      changes.cancel();
    });
    try {
      final list = await readReminders(db, settings, DateTime.now());
      final platform = WidgetsBinding.instance.platformDispatcher.locale;
      final code = (locale ?? platform).languageCode == 'de' ? 'de' : 'en';
      final l10n = lookupAppLocalizations(Locale(code));
      await service.replaceAll([
        for (final r in list) (r, reminderText(l10n, code, r)),
      ]);
      return list.length;
    } catch (e, st) {
      talker.handle(e, st, 'Reminders could not be planned');
      return 0;
    }
  }
}

String reminderText(AppLocalizations l10n, String locale, Reminder r) {
  final at = r.start == null
      ? null
      : DateFormat.yMMMEd(locale).add_Hm().format(r.start!);
  return switch (r.kind) {
    ReminderKind.reply => [?at, l10n.reminderReplyOpen].join(' · '),
    ReminderKind.poll => l10n.reminderPollOpen,
    _ => at ?? '',
  };
}

final reminderSchedulerProvider =
    AsyncNotifierProvider<ReminderScheduler, int>(ReminderScheduler.new);
