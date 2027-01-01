import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/utils/ids.dart';
import 'package:songsetcentral/core/widgets/unsaved_guard.dart';
import 'package:songsetcentral/features/groups/places.dart';
import 'package:songsetcentral/features/polls/data/availability_poll.dart';
import 'package:songsetcentral/features/polls/data/poll_repository.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Creates an availability poll (Phase 7): a title plus a list of candidate
/// dates members will vote on. Saving needs a title and at least one date.
class PollCreateScreen extends ConsumerStatefulWidget {
  const PollCreateScreen({super.key});

  @override
  ConsumerState<PollCreateScreen> createState() => _PollCreateScreenState();
}

class _PollCreateScreenState extends ConsumerState<PollCreateScreen> {
  final _title = TextEditingController();
  final _options = <PollOption>[];

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _addOption() async {
    final base = _options.isEmpty
        ? DateTime.now().add(const Duration(days: 1))
        : _options.last.at.add(const Duration(days: 1));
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
    final at =
        DateTime(date.year, date.month, date.day, time.hour, time.minute);
    setState(() {
      _options.add(PollOption(id: newId(), at: at));
      _options.sort((a, b) => a.at.compareTo(b.at));
    });
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty || _options.isEmpty) return;
    // Nobody answers a poll that stays on this device.
    final group = await chooseGroup(context, ref,
        title: context.l10n.dateFor, local: false);
    if (group == null) return;
    final id = await ref.read(pollRepositoryProvider).createPoll(
          title: title,
          options: List.of(_options),
          workspaceId: group.workspaceId ?? PollRepository.localWorkspace,
        );
    if (mounted) {
      // Replace this create screen with the new poll's detail view.
      context.pushReplacement('/collaborate/polls/$id');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canSave = _title.text.trim().isNotEmpty && _options.isNotEmpty;
    final page = Scaffold(
      appBar: AppBar(
        title: Text(l10n.pollCreate),
        actions: [
          TextButton(
            style: headerButtonStyle,
            onPressed: canSave ? _save : null,
            child: HeaderLabel(l10n.songSave),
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
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l10n.pollTitleLabel),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppTokens.space20),
          Text(l10n.pollOptionsHeading,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: context.palette.muted,
                    letterSpacing: 1.2,
                  )),
          const SizedBox(height: AppTokens.space8),
          if (_options.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
              child: Text(l10n.pollNoOptions,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: context.palette.muted)),
            )
          else
            for (final o in _options)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading:
                    const Icon(LucideIcons.calendarClock, size: 18),
                title: Text(DateFormat.yMMMEd().add_Hm().format(o.at)),
                trailing: IconButton(
                  tooltip: context.l10n.a11yRemove,
                  icon: const Icon(LucideIcons.x, size: 18),
                  onPressed: () => setState(() => _options.remove(o)),
                ),
              ),
          const SizedBox(height: AppTokens.space8),
          OutlinedButton.icon(
            onPressed: _addOption,
            icon: const Icon(LucideIcons.calendarPlus, size: 18),
            label: Text(l10n.pollAddOption),
          ),
        ],
      ),
    );
    return UnsavedGuard(
      fields: [_title],
      changed: () => _title.text.trim().isNotEmpty || _options.isNotEmpty,
      child: page,
    );
  }
}
