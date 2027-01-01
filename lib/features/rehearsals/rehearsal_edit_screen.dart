import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/unsaved_guard.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/rehearsals/data/rehearsal_repository.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Edits a rehearsal's title, schedule, agenda, goals and follow-up notes
/// (Phase 7). Writes the form back through [RehearsalRepository.updateRehearsal].
class RehearsalEditScreen extends ConsumerStatefulWidget {
  const RehearsalEditScreen({super.key, required this.rehearsal});

  final Rehearsal rehearsal;

  @override
  ConsumerState<RehearsalEditScreen> createState() =>
      _RehearsalEditScreenState();
}

class _RehearsalEditScreenState extends ConsumerState<RehearsalEditScreen> {
  late final TextEditingController _title;
  late final TextEditingController _agenda;
  late final TextEditingController _goals;
  late final TextEditingController _followUp;

  DateTime? _startsAt;

  @override
  void initState() {
    super.initState();
    final r = widget.rehearsal;
    _title = TextEditingController(text: r.title);
    _agenda = TextEditingController(text: r.agenda ?? '');
    _goals = TextEditingController(text: r.goals ?? '');
    _followUp = TextEditingController(text: r.followUp ?? '');
    _startsAt = r.startsAt;
    _saved = _state();
  }

  List<TextEditingController> get _fields =>
      [_title, _agenda, _goals, _followUp];

  /// Everything that can be changed here, to notice unsaved input.
  late final String _saved;
  String _state() =>
      [for (final c in _fields) c.text, _startsAt].join('\u0000');

  @override
  void dispose() {
    for (final c in _fields) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickSchedule() async {
    final base = _startsAt ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035, 12, 31),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (time == null) return;
    setState(() => _startsAt =
        DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    await ref.read(rehearsalRepositoryProvider).updateRehearsal(
          id: widget.rehearsal.id,
          title: title,
          startsAt: _startsAt,
          agenda: _agenda.text,
          goals: _goals.text,
          followUp: _followUp.text,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final page = Scaffold(
      appBar: AppBar(
        title: Text(l10n.rehearsalEdit),
        actions: [
          TextButton(
            style: headerButtonStyle,onPressed: _save, child: HeaderLabel(l10n.songSave)),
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
            decoration: InputDecoration(labelText: l10n.rehearsalTitleLabel),
          ),
          const SizedBox(height: AppTokens.space8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.calendarClock, size: 18),
            title: Text(l10n.rehearsalScheduleLabel),
            subtitle: Text(
              _startsAt == null
                  ? l10n.rehearsalNoSchedule
                  : DateFormat.yMMMEd().add_Hm().format(_startsAt!),
            ),
            trailing: _startsAt == null
                ? const Icon(LucideIcons.chevronRight, size: 18)
                : IconButton(
                    tooltip: context.l10n.a11yClear,
                    icon: const Icon(LucideIcons.x, size: 18),
                    onPressed: () => setState(() => _startsAt = null),
                  ),
            onTap: _pickSchedule,
          ),
          const SizedBox(height: AppTokens.space8),
          _field(_agenda, l10n.rehearsalAgendaLabel, LucideIcons.listOrdered,
              maxLines: 4),
          _field(_goals, l10n.rehearsalGoalsLabel, LucideIcons.target,
              maxLines: 3),
          _field(_followUp, l10n.rehearsalFollowUpLabel, LucideIcons.stickyNote,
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
          alignLabelWithHint: true,
          prefixIcon: Icon(icon, size: 18),
        ),
      ),
    );
  }
}
