import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/merge.dart';
import 'package:songsetcentral/core/sync/record_mapping.dart';
import 'package:songsetcentral/core/sync/server_repository.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart' show serverRepositoryProvider;
import 'package:songsetcentral/core/sync/sync_engine.dart' show PlainTable;
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/songs/data/version_rights.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Shows both states of everything that was changed here and on the server,
/// and lets the person choose field by field. Also says why the server refused
/// a record.
class ConflictCard extends ConsumerStatefulWidget {
  const ConflictCard({
    super.key,
    required this.conflictJson,
    required this.syncError,
    required this.mine,
    required this.onResolve,
  });

  ConflictCard.song(Song s, ServerRepository repo, {super.key})
      : conflictJson = s.conflictJson,
        syncError = s.syncError,
        mine = songFieldsOf(s, const {}),
        onResolve = ((theirs) => repo.resolveSong(s.id, theirs));

  ConflictCard.version(SongVersion v, ServerRepository repo, {super.key})
      : conflictJson = v.conflictJson,
        syncError = v.syncError,
        mine = versionFieldsOf(v),
        onResolve = ((theirs) => repo.resolveVersion(v.id, theirs));

  final String? conflictJson;
  final String? syncError;
  final Fields mine;

  /// Called with the fields where the server's value counts.
  final Future<void> Function(Set<String> theirs) onResolve;

  @override
  ConsumerState<ConflictCard> createState() => _ConflictCardState();
}

/// The same for a date, a rehearsal or a poll.
class DateConflict extends ConsumerWidget {
  const DateConflict(
    this.table,
    this.id, {
    super.key,
    required this.conflictJson,
    required this.syncError,
  });

  final PlainTable table;
  final String id;
  final String? conflictJson;
  final String? syncError;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (conflictJson == null && syncError == null) {
      return const SizedBox.shrink();
    }
    return FutureBuilder<Fields>(
      future: ref.read(serverRepositoryProvider).dateFields(table, id),
      builder: (context, snap) => !snap.hasData
          ? const SizedBox.shrink()
          : ConflictCard(
              key: ValueKey(conflictJson),
              conflictJson: conflictJson,
              syncError: syncError,
              mine: snap.data!,
              onResolve: (theirs) => ref
                  .read(serverRepositoryProvider)
                  .resolveDate(table, id, theirs),
            ),
    );
  }
}

class _ConflictCardState extends ConsumerState<ConflictCard> {
  final Set<String> _theirs = {};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final conflict = ServerRepository.conflictOf(widget.conflictJson);
    if (conflict.isEmpty) {
      final error = widget.syncError;
      if (error == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: AppTokens.space12),
        child: GlassCard(
          child: Row(
            children: [
              Icon(LucideIcons.alertTriangle, color: context.palette.warning),
              const SizedBox(width: AppTokens.space12),
              Expanded(child: Text(refusalText(context, error))),
            ],
          ),
        ),
      );
    }
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space12),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(LucideIcons.gitMerge, color: context.palette.warning),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Text(l10n.conflictTitle,
                      style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space4),
            Text(l10n.conflictBody),
            for (final field in conflict.keys)
              if (field != 'sequence_base') ...[
              const SizedBox(height: AppTokens.space16),
              Text(_fieldName(context, field),
                  style: theme.textTheme.labelLarge),
              const SizedBox(height: AppTokens.space4),
              RadioGroup<bool>(
                groupValue: _theirs.contains(field),
                onChanged: (theirs) => setState(() =>
                    theirs! ? _theirs.add(field) : _theirs.remove(field)),
                child: Column(
                  children: [
                    RadioListTile<bool>(
                      contentPadding: EdgeInsets.zero,
                      value: false,
                      title: Text(l10n.conflictMine),
                      subtitle:
                          Text(_show(context, field, widget.mine[field])),
                    ),
                    RadioListTile<bool>(
                      contentPadding: EdgeInsets.zero,
                      value: true,
                      title: Text(l10n.conflictTheirs),
                      subtitle: Text(_show(context, field, conflict[field])),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppTokens.space12),
            FilledButton(
              onPressed: () => widget.onResolve({
                ..._theirs,
                // What the order was made for belongs to the order.
                if (_theirs.contains('sequence') ||
                    !conflict.containsKey('sequence'))
                  'sequence_base',
              }),
              child: Text(l10n.conflictApply),
            ),
          ],
        ),
      ),
    );
  }
}

String _fieldName(BuildContext context, String field) {
  final l10n = context.l10n;
  return switch (field) {
    'title' => l10n.fieldTitle,
    'name' => l10n.fieldName,
    'chordpro' => l10n.fieldText,
    'meta.artist' => l10n.fieldArtist,
    'meta.composer' => l10n.fieldComposer,
    'meta.lyricist' => l10n.fieldLyricist,
    'meta.copyright' => l10n.fieldCopyright,
    'meta.language' => l10n.fieldLanguage,
    'meta.key' || 'song_key' || 'transpose' => l10n.versionKey,
    'meta.bpm' || 'tempo' => l10n.versionTempo,
    'meta.genre' => l10n.fieldGenre,
    'meta.difficulty' => l10n.fieldDifficulty,
    'meta.duration' => l10n.fieldDuration,
    'time_signature' => l10n.versionTimeSignature,
    'style' => l10n.versionStyle,
    'sequence' || 'sequence_base' => l10n.sequenceTitle,
    'notes' => l10n.versionNotes,
    'score_file' => l10n.conflictOwnScore,
    'gig_date' => l10n.fieldGigDate,
    'venue' => l10n.fieldVenue,
    'items' => l10n.fieldItems,
    'type' => l10n.eventTypeLabel,
    'starts_at' => l10n.fieldStart,
    'ends_at' => l10n.fieldEnd,
    'location' => l10n.eventFieldLocation,
    'meeting_point' => l10n.eventFieldMeetingPoint,
    'contact' => l10n.eventFieldContact,
    'clothing' => l10n.eventFieldClothing,
    'equipment' => l10n.eventFieldEquipment,
    'travel' => l10n.eventFieldTravel,
    'parking' => l10n.eventFieldParking,
    'catering' => l10n.eventFieldCatering,
    'agenda' => l10n.rehearsalAgendaLabel,
    'goals' => l10n.rehearsalGoalsLabel,
    'follow_up' => l10n.rehearsalFollowUpLabel,
    'tasks' => l10n.fieldTasks,
    'options' => l10n.fieldOptions,
    'closed' => l10n.pollClosed,
    'event' => l10n.eventsTitle,
    'template' => l10n.setlistTemplate,
    'archived' => l10n.setlistArchived,
    'cast' => l10n.conflictCast,
    'plan' => l10n.conflictPlan,
    'body' => l10n.boardText,
    'pinned' => l10n.boardPin,
    'joined' => l10n.songTabCombined,
    'capo' => l10n.viewCapo,
    _ => field,
  };
}

String _show(BuildContext context, String field, Object? value) {
  final l10n = context.l10n;
  if (sameValue(value, null)) return l10n.conflictEmpty;
  switch (field) {
    case 'sequence':
      final steps = [
        for (final s in value! as List) ?SequenceStep.fromJson(s),
      ];
      return [
        for (final s in steps)
          s.repeat > 1 ? '${s.repeat}× ${s.label}' : s.label,
      ].join(' · ');
    case 'items':
      return l10n.conflictSongs((value! as List).length);
    case 'cast' when value is List:
      return l10n.castCount(value.length);
    case 'plan' when value is Map:
      return l10n.conflictSongs((value['order'] as List? ?? const []).length);
    case 'tasks' || 'options':
      return '${(value! as List).length}';
    case 'closed' || 'template' || 'archived' || 'pinned' || 'joined':
      return l10n.yes;
    case 'gig_date' || 'starts_at' || 'ends_at':
      final date = parseServerDate(value);
      return date == null
          ? '$value'
          : DateFormat.yMMMd(Localizations.localeOf(context).toString())
              .add_Hm()
              .format(date);
    case 'transpose':
      return (value! as num) > 0 ? '+$value' : '$value';
    case 'score_file':
      return l10n.versionOwnNotes;
    case 'edit_policy':
      return switch (value) {
        policyLocked => l10n.versionPolicyLocked,
        policyAll => l10n.versionPolicyAll,
        _ => l10n.versionPolicyLeaders,
      };
    default:
      return '$value';
  }
}
