import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:table_calendar/table_calendar.dart';

import 'package:songsetcentral/core/accessibility/semantic_labels.dart';
import 'package:songsetcentral/core/home/home_widget_service.dart';
import 'package:songsetcentral/core/notifications/notification_service.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/events/data/event_calendar_export.dart';
import 'package:songsetcentral/features/events/data/events_repository.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/groups/date_widgets.dart';
import 'package:songsetcentral/features/events/event_detail_screen.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Calendar of rehearsals and gigs (Phase 7 groundwork). Uses `table_calendar`
/// with day markers driven by the offline-first events table; full event detail
/// (logistics, RSVPs, setlists) arrives later.
class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key});

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  CalendarFormat _format = CalendarFormat.month;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final eventsAsync = ref.watch(eventsStreamProvider);

    // Keep the home-screen widget's "next event" in sync.
    ref.listen(eventsStreamProvider, (_, next) {
      next.whenData((events) {
        final now = DateTime.now();
        final upcoming = events
            .where((e) => e.startsAt.isAfter(now))
            .toList()
          ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
        final nextEvent = upcoming.isEmpty ? null : upcoming.first;
        ref.read(homeWidgetServiceProvider).updateNextEvent(
              title: nextEvent?.title,
              startsAt: nextEvent?.startsAt,
            );
      });
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.eventsTitle),
        actions: [
          if ((eventsAsync.value?.isNotEmpty ?? false))
            IconButton(
              icon: const Icon(LucideIcons.calendarPlus),
              tooltip: l10n.eventsExportAll,
              onPressed: () => _exportAll(context, eventsAsync.value!),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addEvent(context),
        icon: const Icon(LucideIcons.calendarPlus),
        label: Text(l10n.eventAdd),
      ),
      body: eventsAsync.when(
        loading: () => const LoadingState(),
        error: (_, _) => const ErrorState(),
        data: (events) {
          final dayEvents =
              events.where((e) => isSameDay(e.startsAt, _selectedDay)).toList();
          final theme = Theme.of(context);

          return ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.space16,
                  AppTokens.space12,
                  AppTokens.space16,
                  0,
                ),
                child: GlassCard(
                  child: TableCalendar<Event>(
                    locale: Localizations.localeOf(context).toString(),
                    firstDay: DateTime.utc(2020),
                    lastDay: DateTime.utc(2035, 12, 31),
                    focusedDay: _focusedDay,
                    calendarFormat: _format,
                    startingDayOfWeek:
                        MaterialLocalizations.of(context).firstDayOfWeekIndex ==
                                0
                            ? StartingDayOfWeek.sunday
                            : StartingDayOfWeek.monday,
                    availableCalendarFormats: {
                      CalendarFormat.month: l10n.calendarMonth,
                      CalendarFormat.twoWeeks: l10n.calendarTwoWeeks,
                      CalendarFormat.week: l10n.calendarWeek,
                    },
                    selectedDayPredicate: (d) => isSameDay(d, _selectedDay),
                    eventLoader: (day) => events
                        .where((e) => isSameDay(e.startsAt, day))
                        .toList(),
                    onDaySelected: (selected, focused) => setState(() {
                      _selectedDay = selected;
                      _focusedDay = focused;
                    }),
                    onFormatChanged: (f) => setState(() => _format = f),
                    onPageChanged: (focused) => _focusedDay = focused,
                    calendarStyle: CalendarStyle(
                      todayDecoration: BoxDecoration(
                        color: theme.colorScheme.tertiary.withValues(alpha: 0.4),
                        shape: BoxShape.circle,
                      ),
                      selectedDecoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      markerDecoration: BoxDecoration(
                        color: theme.colorScheme.tertiary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    headerStyle: HeaderStyle(
                      formatButtonShowsNext: false,
                      formatButtonPadding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.space12,
                          vertical: AppTokens.space16),
                      leftChevronIcon: Icon(LucideIcons.chevronLeft,
                          semanticLabel: l10n.calendarBack),
                      rightChevronIcon: Icon(LucideIcons.chevronRight,
                          semanticLabel: l10n.calendarNext),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.space8),
              if (dayEvents.isEmpty)
                EmptyState(
                  icon: LucideIcons.calendarDays,
                  title: l10n.eventsEmptyTitle,
                  message: l10n.eventsEmptyMessage,
                  actionLabel: l10n.eventAdd,
                  onAction: () => _addEvent(context),
                ),
              for (final event in dayEvents)
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppTokens.space16,
                      AppTokens.space8, AppTokens.space16, AppTokens.space4),
                  child: _EventTile(event: event),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _exportAll(BuildContext context, List<Event> events) async {
    final l10n = context.l10n;
    final ics = [
      for (final e in events)
        eventToIcsEvent(e, description: buildEventDescription(l10n, e)),
    ];
    await shareIcsCalendar(
      ics,
      filename: 'songsetcentral-calendar',
      subject: l10n.eventsTitle,
    );
  }

  Future<void> _addEvent(BuildContext context) async {
    final l10n = context.l10n;
    final controller = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.eventAdd),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.fieldTitle),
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
    if (title == null || title.isEmpty || !context.mounted) return;
    final group = await chooseDateGroup(context, ref);
    if (group == null) return;
    // Default the start to 20:00 on the selected day.
    final start = DateTime(
      _selectedDay.year,
      _selectedDay.month,
      _selectedDay.day,
      20,
    );
    final id = await ref
        .read(eventsRepositoryProvider)
        .createEvent(
          title: title,
          startsAt: start,
          workspaceId:
              group.isEmpty ? EventsRepository.localWorkspace : group,
        );
    // Schedule a reminder 24h before (no-op for past dates / denied perms).
    await ref.read(notificationServiceProvider).scheduleEventReminder(
          eventId: id,
          title: title,
          body: l10n.eventReminderBody,
          eventStart: start,
        );
  }
}

class _EventTile extends ConsumerWidget {
  const _EventTile({required this.event});

  final Event event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final time = DateFormat.Hm().format(event.startsAt);
    final l10n = context.l10n;
    final group = ref.watch(groupNameProvider(event.workspaceId));
    final mine = ref
        .watch(repliesProvider((event.id, event.workspaceId)))
        .value
        ?.mine
        ?.status;
    final info = [
      time,
      eventTypeLabel(l10n, event.type),
      ?group,
      ?switch (mine) {
        'yes' => l10n.eventRsvpYes,
        'maybe' => l10n.eventRsvpMaybe,
        'no' => l10n.eventRsvpNo,
        _ => null,
      },
    ].join(' · ');
    return GlassCard(
      onTap: () => context.push('/collaborate/events/${event.id}'),
      child: Row(
        children: [
          Icon(LucideIcons.calendar, color: theme.colorScheme.primary),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Semantics(
              label: joinSemantics([event.title, info]),
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(event.title,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text(info,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: context.palette.muted)),
                  ],
                ),
              ),
            ),
          ),
          if (ref.watch(mayPlanProvider(event.workspaceId))) IconButton(
            tooltip: context.l10n.a11yDelete,
            icon: const Icon(LucideIcons.trash2, size: 18),
            onPressed: () {
              ref.read(eventsRepositoryProvider).deleteEvent(event.id);
              ref.read(notificationServiceProvider).cancelEventReminder(event.id);
            },
          ),
        ],
      ),
    );
  }
}
