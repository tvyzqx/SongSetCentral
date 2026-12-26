import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/record_mapping.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The last states of a group's version, from the server; restoring one is a
/// normal change and goes through the usual sync.
Future<void> showVersionHistory(
  BuildContext context,
  WidgetRef ref,
  SongVersion version, {
  required bool mayRestore,
}) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _HistorySheet(version: version, mayRestore: mayRestore),
    );

class _HistorySheet extends ConsumerStatefulWidget {
  const _HistorySheet({required this.version, required this.mayRestore});

  final SongVersion version;
  final bool mayRestore;

  @override
  ConsumerState<_HistorySheet> createState() => _HistorySheetState();
}

class _HistorySheetState extends ConsumerState<_HistorySheet> {
  late final Future<(List<Record>, Map<Object?, String>)> _load = _fetch();

  Future<(List<Record>, Map<Object?, String>)> _fetch() =>
      ref.read(syncControllerProvider.notifier).online(
        widget.version.serverId!,
        (api) async {
          final states = await api.list(
            'song_version_history',
            filter: 'version = {:v}',
            params: {'v': widget.version.remoteId},
            sort: '-revision',
            perPage: 20,
          );
          final users = await api.list('users', sort: 'name');
          return (states, {for (final u in users) u['id']: '${u['name']}'});
        },
        thenSync: false,
      );

  Future<void> _restore(Record state) async {
    final messenger = ScaffoldMessenger.of(context);
    final done = context.l10n.historyRestored;
    final data = (state['data']! as Map).cast<String, Object?>();
    final v = widget.version;
    final fields = {
      ...versionFieldsOf(v),
      for (final e in data.entries)
        // Who may edit is no part of a state.
        if (e.key != 'edit_policy' && e.key != 'is_default') e.key: e.value,
    };
    await ref.read(songRepositoryProvider).updateVersion(
          v.id,
          versionCompanion(fields, v).copyWith(
            editPolicy: const Value.absent(),
            isDefault: const Value.absent(),
          ),
        );
    if (mounted) Navigator.pop(context);
    messenger.showSnackBar(SnackBar(content: Text(done)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.75),
        child: FutureBuilder(
          future: _load,
          builder: (context, snap) {
            if (snap.hasError) {
              return Padding(
                padding: AppTokens.pagePadding,
                child: Text(problemText(context, snap.error!)),
              );
            }
            if (!snap.hasData) {
              return const SizedBox(height: 160, child: LoadingState());
            }
            final (states, names) = snap.data!;
            return ListView(
              shrinkWrap: true,
              padding: AppTokens.pagePadding,
              children: [
                Text(l10n.historyTitle,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppTokens.space8),
                if (states.isEmpty) Text(l10n.historyEmpty),
                for (final (i, s) in states.indexed)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.historyBy(
                      DateFormat.yMMMd(locale).add_Hm().format(
                          parseServerDate(s['created']) ?? DateTime.now()),
                      names[s['changed_by']] ?? '–',
                    )),
                    subtitle: Text(
                      _summary(
                        (s['data']! as Map).cast<String, Object?>(),
                        i + 1 < states.length
                            ? (states[i + 1]['data']! as Map)
                                .cast<String, Object?>()
                            : null,
                      ),
                      style: TextStyle(color: context.palette.muted),
                    ),
                    trailing: i == 0
                        ? Text(l10n.historyNow)
                        : widget.mayRestore
                            ? TextButton(
                                onPressed: () => _restore(s),
                                child: Text(l10n.historyRestore),
                              )
                            : null,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// What differs from the state before.
  String _summary(Record now, Record? before) {
    final changed = [
      for (final k in now.keys)
        if ('${now[k]}' != '${before?[k] ?? ''}' &&
            '${now[k]}' != '0' &&
            '${now[k]}' != 'null' &&
            '${now[k]}' != '')
          k,
    ];
    final l10n = context.l10n;
    return [
      for (final k in changed)
        switch (k) {
          'name' => '${now[k]}',
          'song_key' => '${l10n.versionKey}: ${now[k]}',
          // In semitones, with the sign the version editor shows as well.
          'transpose' => switch (now[k]) {
              final num n when n > 0 => '${l10n.versionKey}: +$n',
              final n => '${l10n.versionKey}: $n',
            },
          'capo' => l10n.viewCapoAt((now[k]! as num).toInt()),
          'tempo' => '${now[k]} BPM',
          'time_signature' => '${now[k]}',
          'style' => '${now[k]}',
          'sequence' => l10n.sequenceTitle,
          'notes' => l10n.versionNotes,
          'chordpro' => l10n.versionOwnText,
          'score_file' => l10n.conflictOwnScore,
          _ => null,
        },
    ].nonNulls.join(' · ');
  }
}
