import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/calendar/ics.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/files/share_file.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/sync/sync_engine.dart' show PlainTable;
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/events/data/event_calendar_export.dart';
import 'package:songsetcentral/features/events/data/events_repository.dart';
import 'package:songsetcentral/features/groups/conflict_card.dart';
import 'package:songsetcentral/features/groups/cast_view.dart';
import 'package:songsetcentral/features/groups/data/cast.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/groups/date_widgets.dart';
import 'package:songsetcentral/features/events/event_edit_screen.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Full event view (Phase 7): logistics, the local user's RSVP and the
/// setlists attached to the event. Editing logistics opens [EventEditScreen].
class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final eventAsync = ref.watch(eventProvider(eventId));
    final event = eventAsync.value;
    final mayPlan =
        event == null || ref.watch(mayPlanProvider(event.workspaceId));

    return Scaffold(
      appBar: AppBar(
        title: Text(eventAsync.value?.title ?? l10n.eventsTitle),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.calendarPlus),
            tooltip: l10n.eventExportIcs,
            onPressed: eventAsync.value == null
                ? null
                : () => _exportIcs(context, eventAsync.value!),
          ),
          if (mayPlan) IconButton(
            icon: const Icon(LucideIcons.pencil),
            tooltip: l10n.eventEdit,
            onPressed: eventAsync.value == null
                ? null
                : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        fullscreenDialog: true,
                        builder: (_) =>
                            EventEditScreen(event: eventAsync.value!),
                      ),
                    ),
          ),
          if (mayPlan) IconButton(
            icon: const Icon(LucideIcons.trash2),
            tooltip: l10n.setlistDelete,
            onPressed: eventAsync.value == null
                ? null
                : () => _confirmDelete(context, ref, eventAsync.value!),
          ),
        ],
      ),
      body: eventAsync.when(
        loading: () => const LoadingState(),
        error: (_, _) => const ErrorState(),
        data: (event) {
          if (event == null) {
            return Center(child: Text(l10n.eventsEmptyTitle));
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.space16,
              AppTokens.space12,
              AppTokens.space16,
              96,
            ),
            children: [
              DateConflict(PlainTable.events, eventId,
                  conflictJson: event.conflictJson, syncError: event.syncError),
              _HeaderCard(event: event),
              const SizedBox(height: AppTokens.space12),
              RepliesCard(targetId: eventId, workspaceId: event.workspaceId),
              if (ref.watch(groupNameProvider(event.workspaceId)) != null) ...[
                const SizedBox(height: AppTokens.space12),
                CastCard(
                  workspaceId: event.workspaceId,
                  cast: CastEntry.decode(event.castJson),
                  eventId: event.id,
                  onSave: mayPlan
                      ? (c) => ref
                          .read(castRepositoryProvider)
                          .saveEvent(event.id, c)
                      : null,
                ),
              ],
              const SizedBox(height: AppTokens.space12),
              _LogisticsCard(event: event),
              const SizedBox(height: AppTokens.space12),
              _SetlistsCard(event: event, mayPlan: mayPlan),
              const SizedBox(height: AppTokens.space12),
              _DocumentsCard(eventId: eventId),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, Event event) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.eventDeleteTitle),
        content: Text(l10n.eventDeleteBody(event.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.setlistDelete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(eventsRepositoryProvider).deleteEvent(event.id);
    if (context.mounted) context.pop();
  }

  Future<void> _exportIcs(BuildContext context, Event event) async {
    final l10n = context.l10n;
    final ics = eventToIcsEvent(
      event,
      description: buildEventDescription(l10n, event),
    );
    await shareIcsCalendar(
      [ics],
      filename: 'event-${event.id}',
      subject: event.title,
    );
  }
}

/// Builds the localised multi-line DESCRIPTION for calendar export. `location`
/// is omitted here — it goes into the dedicated iCalendar LOCATION field.
String buildEventDescription(AppLocalizations l10n, Event event) {
  return joinDescriptionLines([
    (l10n.eventTypeLabel, eventTypeLabel(l10n, event.type)),
    (l10n.eventFieldMeetingPoint, event.meetingPoint),
    (l10n.eventFieldContact, event.contact),
    (l10n.eventFieldClothing, event.clothing),
    (l10n.eventFieldEquipment, event.equipment),
    (l10n.eventFieldTravel, event.travel),
    (l10n.eventFieldParking, event.parking),
    (l10n.eventFieldCatering, event.catering),
    (l10n.eventFieldNotes, event.notes),
  ]);
}

/// Localized label for an event `type` code.
String eventTypeLabel(AppLocalizations l10n, String type) => switch (type) {
      'service' => l10n.eventTypeService,
      'rehearsal' => l10n.eventTypeRehearsal,
      'other' => l10n.eventTypeOther,
      _ => l10n.eventTypeGig,
    };

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final dateLine = DateFormat.yMMMMEEEEd().format(event.startsAt);
    final startTime = DateFormat.Hm().format(event.startsAt);
    final endTime =
        event.endsAt == null ? null : DateFormat.Hm().format(event.endsAt!);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space12, vertical: 4),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppTokens.radiusS),
            ),
            child: Text(
              eventTypeLabel(l10n, event.type),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          Text(event.title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppTokens.space12),
          Consumer(
            builder: (context, ref, _) => DateGroupLine(
              kind: LocalKind.event,
              id: event.id,
              workspaceId: event.workspaceId,
              onGive: (g) =>
                  ref.read(eventsRepositoryProvider).giveTo(event.id, g),
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Row(
            children: [
              Icon(LucideIcons.calendarClock,
                  size: 18, color: theme.colorScheme.tertiary),
              const SizedBox(width: AppTokens.space8),
              Expanded(
                child: Text(
                  endTime == null
                      ? '$dateLine · $startTime'
                      : '$dateLine · $startTime–$endTime',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LogisticsCard extends StatelessWidget {
  const _LogisticsCard({required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final rows = <(IconData, String, String)>[
      if (event.location != null)
        (LucideIcons.mapPin, l10n.eventFieldLocation, event.location!),
      if (event.meetingPoint != null)
        (LucideIcons.users, l10n.eventFieldMeetingPoint, event.meetingPoint!),
      if (event.contact != null)
        (LucideIcons.userCheck, l10n.eventFieldContact, event.contact!),
      if (event.clothing != null)
        (LucideIcons.shirt, l10n.eventFieldClothing, event.clothing!),
      if (event.equipment != null)
        (LucideIcons.briefcase, l10n.eventFieldEquipment, event.equipment!),
      if (event.travel != null)
        (LucideIcons.car, l10n.eventFieldTravel, event.travel!),
      if (event.parking != null)
        (LucideIcons.parkingCircle, l10n.eventFieldParking, event.parking!),
      if (event.catering != null)
        (LucideIcons.utensils, l10n.eventFieldCatering, event.catering!),
      if (event.notes != null)
        (LucideIcons.stickyNote, l10n.eventFieldNotes, event.notes!),
    ];

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.eventLogisticsHeading,
              style: theme.textTheme.labelMedium?.copyWith(
                color: context.palette.muted,
                letterSpacing: 1.2,
              )),
          const SizedBox(height: AppTokens.space12),
          if (rows.isEmpty)
            Text(l10n.eventLogisticsEmpty,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: context.palette.muted))
          else
            for (final (icon, label, value) in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 18, color: theme.colorScheme.tertiary),
                    const SizedBox(width: AppTokens.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label,
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: context.palette.muted)),
                          Text(value, style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _SetlistsCard extends ConsumerWidget {
  const _SetlistsCard({required this.event, required this.mayPlan});

  final Event event;
  final bool mayPlan;
  String get eventId => event.id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final setlistsAsync = ref.watch(setlistsForEventProvider(eventId));

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.eventSetlistsHeading,
              style: theme.textTheme.labelMedium?.copyWith(
                color: context.palette.muted,
                letterSpacing: 1.2,
              )),
          const SizedBox(height: AppTokens.space8),
          setlistsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(AppTokens.space8),
              child: LoadingState(),
            ),
            error: (_, _) => const ErrorState(),
            data: (setlists) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (setlists.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: AppTokens.space8),
                      child: Text(l10n.eventSetlistsEmpty,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: context.palette.muted)),
                    )
                  else
                    for (final s in setlists)
                      _LinkedSetlistRow(setlist: s, mayPlan: mayPlan),
                  const SizedBox(height: AppTokens.space8),
                  if (mayPlan) Wrap(
                    children: [
                      TextButton.icon(
                        onPressed: () => _attach(context, ref),
                        icon: const Icon(LucideIcons.link2, size: 18),
                        label: Text(l10n.eventAttachSetlist),
                      ),
                      const SizedBox(width: AppTokens.space8),
                      TextButton.icon(
                        onPressed: () => _createForEvent(context, ref),
                        icon: const Icon(LucideIcons.listPlus, size: 18),
                        label: Text(l10n.setlistCreate),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _createForEvent(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.eventCreateSetlist),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.setlistNameLabel),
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
    final id = await ref
        .read(setlistRepositoryProvider)
        .createSetlist(
          name: name,
          eventId: eventId,
          workspaceId: event.workspaceId,
          gigDate: event.startsAt,
        );
    if (context.mounted) context.push('/setlists/$id');
  }

  Future<void> _attach(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final all = [
      for (final s
          in await ref.read(setlistRepositoryProvider).watchSetlists().first)
        if (!s.archived) s,
    ];
    // Only setlists not already tied to an event can be attached.
    final available = all
        .where((s) =>
            s.eventId == null &&
            !s.template &&
            s.workspaceId == event.workspaceId)
        .toList();
    if (!context.mounted) return;
    final chosen = await showModalBottomSheet<Setlist>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppTokens.space16, 0,
                    AppTokens.space16, AppTokens.space8),
                child: Text(l10n.eventAttachPickTitle,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              if (available.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppTokens.space16),
                  child: Text(l10n.eventAttachNoneAvailable,
                      style: TextStyle(color: context.palette.muted)),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final s in available)
                        ListTile(
                          leading: const Icon(LucideIcons.listMusic),
                          title: Text(s.name),
                          onTap: () => Navigator.pop(context, s),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
    if (chosen == null) return;
    await ref.read(setlistRepositoryProvider).setEvent(chosen.id, eventId);
  }
}

/// Files attached to an event: run sheets, stage plans, PDFs and links.
class _DocumentsCard extends ConsumerWidget {
  const _DocumentsCard({required this.eventId});

  final String eventId;

  static IconData _iconFor(String kind) => switch (kind) {
        'runsheet' => LucideIcons.listChecks,
        'stageplan' => LucideIcons.layoutGrid,
        'info' => LucideIcons.info,
        _ => LucideIcons.fileText,
      };

  static String _kindLabel(AppLocalizations l10n, String kind) => switch (kind) {
        'runsheet' => l10n.eventDocKindRunsheet,
        'stageplan' => l10n.eventDocKindStageplan,
        'info' => l10n.eventDocKindLink,
        _ => l10n.eventDocKindDocument,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final docsAsync = ref.watch(eventDocumentsProvider(eventId));

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.eventDocumentsHeading,
              style: theme.textTheme.labelMedium?.copyWith(
                color: context.palette.muted,
                letterSpacing: 1.2,
              )),
          const SizedBox(height: AppTokens.space8),
          docsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(AppTokens.space8),
              child: LoadingState(),
            ),
            error: (_, _) => const ErrorState(),
            data: (docs) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (docs.isEmpty)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: AppTokens.space8),
                    child: Text(l10n.eventDocumentsEmpty,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: context.palette.muted)),
                  )
                else
                  for (final d in docs)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(_iconFor(d.kind),
                          color: theme.colorScheme.primary),
                      title: Text(d.title),
                      subtitle: Text(_kindLabel(l10n, d.kind)),
                      trailing: IconButton(
                        icon: const Icon(LucideIcons.trash2, size: 18),
                        tooltip: l10n.a11yDelete,
                        onPressed: () => ref
                            .read(eventsRepositoryProvider)
                            .deleteDocument(d.id),
                      ),
                      onTap: () => _open(ref, d),
                    ),
                const SizedBox(height: AppTokens.space8),
                TextButton.icon(
                  onPressed: () => _showAddSheet(context, ref),
                  icon: const Icon(LucideIcons.filePlus, size: 18),
                  label: Text(l10n.eventDocumentAdd),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _open(WidgetRef ref, EventDocument d) async {
    // A key of the file store, or a path from before it.
    final path = d.localPath;
    if (path != null && path.isNotEmpty) {
      final files = ref.read(fileStoreProvider);
      final bytes = path.startsWith('/') || path.contains(':')
          ? await files.readPath(path)
          : await files.read(path);
      if (bytes != null) {
        await shareBytes(bytes, name: d.title, mimeType: mimeTypeOf(d.title));
        return;
      }
    }
    if (d.remoteUrl != null && d.remoteUrl!.isNotEmpty) {
      final uri = Uri.tryParse(d.remoteUrl!);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  Future<void> _showAddSheet(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.listChecks),
              title: Text(l10n.eventDocKindRunsheet),
              onTap: () {
                Navigator.pop(context);
                _pickFile(ref, 'runsheet');
              },
            ),
            ListTile(
              leading: const Icon(LucideIcons.layoutGrid),
              title: Text(l10n.eventDocKindStageplan),
              onTap: () {
                Navigator.pop(context);
                _pickFile(ref, 'stageplan');
              },
            ),
            ListTile(
              leading: const Icon(LucideIcons.fileText),
              title: Text(l10n.eventDocKindDocument),
              onTap: () {
                Navigator.pop(context);
                _pickFile(ref, 'pdf');
              },
            ),
            ListTile(
              leading: const Icon(LucideIcons.link),
              title: Text(l10n.eventDocKindLink),
              onTap: () async {
                Navigator.pop(context);
                await _addLink(context, ref);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFile(WidgetRef ref, String kind) async {
    final file = await pickFile();
    if (file == null) return;
    final key = FileStore.newKey(FileStore.localSpace, file.name);
    await ref.read(fileStoreProvider).write(key, file.bytes);
    await ref.read(eventsRepositoryProvider).addDocument(
          eventId: eventId,
          title: file.name,
          kind: kind,
          localPath: key,
        );
  }

  Future<void> _addLink(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final urlCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.eventDocKindLink),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: InputDecoration(labelText: l10n.fieldTitle),
            ),
            const SizedBox(height: AppTokens.space8),
            TextField(
              controller: urlCtrl,
              autofocus: true,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(labelText: l10n.attachmentLinkUrl),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.songSave),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final url = urlCtrl.text.trim();
    if (url.isEmpty) return;
    await ref.read(eventsRepositoryProvider).addDocument(
          eventId: eventId,
          title: titleCtrl.text.trim().isEmpty ? url : titleCtrl.text.trim(),
          kind: 'info',
          remoteUrl: url,
        );
  }
}

class _LinkedSetlistRow extends ConsumerWidget {
  const _LinkedSetlistRow({required this.setlist, required this.mayPlan});

  final Setlist setlist;
  final bool mayPlan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final count =
        ref.watch(setlistItemsProvider(setlist.id)).value?.length ?? 0;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(LucideIcons.listMusic, color: theme.colorScheme.primary),
      title: Text(setlist.name),
      subtitle: Text(l10n.setlistSongCount(count)),
      trailing: !mayPlan ? null : IconButton(
        icon: const Icon(LucideIcons.link2Off, size: 18),
        tooltip: l10n.eventDetachSetlist,
        onPressed: () =>
            ref.read(setlistRepositoryProvider).setEvent(setlist.id, null),
      ),
      onTap: () => context.push('/setlists/${setlist.id}'),
    );
  }
}
