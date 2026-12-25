import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/notifications/notification_service.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/unsaved_guard.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/events/data/events_repository.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Edits an event's title, type, schedule and logistics (Phase 7). Writes the
/// full form back through [EventsRepository.updateEvent] and reschedules the
/// 24h-before reminder so a moved start time keeps a correct notification.
class EventEditScreen extends ConsumerStatefulWidget {
  const EventEditScreen({super.key, required this.event});

  final Event event;

  @override
  ConsumerState<EventEditScreen> createState() => _EventEditScreenState();
}

class _EventEditScreenState extends ConsumerState<EventEditScreen> {
  late final TextEditingController _title;
  late final TextEditingController _location;
  late final TextEditingController _meetingPoint;
  late final TextEditingController _contact;
  late final TextEditingController _clothing;
  late final TextEditingController _equipment;
  late final TextEditingController _travel;
  late final TextEditingController _parking;
  late final TextEditingController _catering;
  late final TextEditingController _notes;

  late String _type;
  late DateTime _startsAt;
  DateTime? _endsAt;

  static const _types = ['gig', 'service', 'rehearsal', 'other'];

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _title = TextEditingController(text: e.title);
    _location = TextEditingController(text: e.location ?? '');
    _meetingPoint = TextEditingController(text: e.meetingPoint ?? '');
    _contact = TextEditingController(text: e.contact ?? '');
    _clothing = TextEditingController(text: e.clothing ?? '');
    _equipment = TextEditingController(text: e.equipment ?? '');
    _travel = TextEditingController(text: e.travel ?? '');
    _parking = TextEditingController(text: e.parking ?? '');
    _catering = TextEditingController(text: e.catering ?? '');
    _notes = TextEditingController(text: e.notes ?? '');
    _type = _types.contains(e.type) ? e.type : 'gig';
    _startsAt = e.startsAt;
    _endsAt = e.endsAt;
    _saved = _state();
  }

  List<TextEditingController> get _fields => [
        _title, _location, _meetingPoint, _contact, _clothing, _equipment, //
        _travel, _parking, _catering, _notes,
      ];

  /// Everything that can be changed here, to notice unsaved input.
  late final String _saved;
  String _state() =>
      [for (final c in _fields) c.text, _type, _startsAt, _endsAt].join('\u0000');

  @override
  void dispose() {
    for (final c in _fields) {
      c.dispose();
    }
    super.dispose();
  }

  String _typeLabel(AppLocalizations l10n, String type) => switch (type) {
        'service' => l10n.eventTypeService,
        'rehearsal' => l10n.eventTypeRehearsal,
        'other' => l10n.eventTypeOther,
        _ => l10n.eventTypeGig,
      };

  Future<DateTime?> _pickDateTime(DateTime? initial) async {
    final base = initial ?? _startsAt;
    final date = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035, 12, 31),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final title = _title.text.trim();
    if (title.isEmpty) return;
    await ref.read(eventsRepositoryProvider).updateEvent(
          id: widget.event.id,
          title: title,
          type: _type,
          startsAt: _startsAt,
          endsAt: _endsAt,
          location: _location.text,
          meetingPoint: _meetingPoint.text,
          contact: _contact.text,
          clothing: _clothing.text,
          equipment: _equipment.text,
          travel: _travel.text,
          parking: _parking.text,
          catering: _catering.text,
          notes: _notes.text,
        );
    // Reschedule the reminder for the (possibly new) start time.
    final notifier = ref.read(notificationServiceProvider);
    await notifier.cancelEventReminder(widget.event.id);
    await notifier.scheduleEventReminder(
      eventId: widget.event.id,
      title: title,
      body: l10n.eventReminderBody,
      eventStart: _startsAt,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final page = Scaffold(
      appBar: AppBar(
        title: Text(l10n.eventEdit),
        actions: [
          TextButton(
            style: headerButtonStyle,
            onPressed: _save,
            child: Text(l10n.songSave),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.space16,
          AppTokens.space16,
          AppTokens.space16,
          AppTokens.space16 + 48,
        ),
        children: [
          TextField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l10n.fieldTitle),
          ),
          const SizedBox(height: AppTokens.space16),
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration: InputDecoration(labelText: l10n.eventTypeLabel),
            items: [
              for (final t in _types)
                DropdownMenuItem(value: t, child: Text(_typeLabel(l10n, t))),
            ],
            onChanged: (v) => setState(() => _type = v ?? _type),
          ),
          const SizedBox(height: AppTokens.space16),
          _DateTimeTile(
            icon: LucideIcons.calendarClock,
            label: l10n.eventStartLabel,
            value: DateFormat.yMMMEd().add_Hm().format(_startsAt),
            onTap: () async {
              final picked = await _pickDateTime(_startsAt);
              if (picked != null) setState(() => _startsAt = picked);
            },
          ),
          _DateTimeTile(
            icon: LucideIcons.clock,
            label: l10n.eventEndLabel,
            value: _endsAt == null
                ? l10n.eventNoEnd
                : DateFormat.yMMMEd().add_Hm().format(_endsAt!),
            onTap: () async {
              final picked = await _pickDateTime(_endsAt);
              if (picked != null) setState(() => _endsAt = picked);
            },
            onClear:
                _endsAt == null ? null : () => setState(() => _endsAt = null),
          ),
          const SizedBox(height: AppTokens.space12),
          Text(l10n.eventLogisticsHeading,
              style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: AppTokens.space8),
          _field(_location, l10n.eventFieldLocation, LucideIcons.mapPin),
          _field(_meetingPoint, l10n.eventFieldMeetingPoint, LucideIcons.users),
          _field(_contact, l10n.eventFieldContact, LucideIcons.userCheck),
          _field(_clothing, l10n.eventFieldClothing, LucideIcons.shirt),
          _field(_equipment, l10n.eventFieldEquipment, LucideIcons.briefcase),
          _field(_travel, l10n.eventFieldTravel, LucideIcons.car),
          _field(_parking, l10n.eventFieldParking, LucideIcons.parkingCircle),
          _field(_catering, l10n.eventFieldCatering, LucideIcons.utensils),
          _field(_notes, l10n.eventFieldNotes, LucideIcons.stickyNote,
              maxLines: 3),
        ],
      ),
    );
    return UnsavedGuard(
      fields: _fields,
      changed: () => _state() != _saved,
      child: page,
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 18),
        ),
      ),
    );
  }
}

class _DateTimeTile extends StatelessWidget {
  const _DateTimeTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, size: 18),
      title: Text(label),
      subtitle: Text(value),
      trailing: onClear == null
          ? const Icon(LucideIcons.chevronRight, size: 18)
          : IconButton(
              tooltip: context.l10n.a11yClear,
              icon: const Icon(LucideIcons.x, size: 18),
              onPressed: onClear,
            ),
      onTap: onTap,
    );
  }
}
