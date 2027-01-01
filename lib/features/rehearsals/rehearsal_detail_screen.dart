import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/features/songs/data/song_letters.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/sync/sync_engine.dart' show PlainTable;
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/conflict_card.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/groups/date_widgets.dart';
import 'package:songsetcentral/features/rehearsals/data/rehearsal_plan.dart';
import 'package:songsetcentral/features/rehearsals/data/rehearsal_repository.dart';
import 'package:songsetcentral/features/rehearsals/rehearsal_edit_screen.dart';
import 'package:songsetcentral/features/rehearsals/timetable_card.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Full rehearsal planner (Phase 7): schedule, agenda, goals and follow-up plus
/// the song selection (repertoire) and assignable to-dos. Songs and to-dos are
/// both `workspace_tasks` scoped to this rehearsal; a task carrying a `songId`
/// is a repertoire item. Editing the textual plan opens [RehearsalEditScreen].
class RehearsalDetailScreen extends ConsumerWidget {
  const RehearsalDetailScreen({super.key, required this.rehearsalId});

  final String rehearsalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final rehearsalAsync = ref.watch(rehearsalProvider(rehearsalId));
    final now = rehearsalAsync.value;
    final mayPlan = now == null || ref.watch(mayPlanProvider(now.workspaceId));

    return Scaffold(
      appBar: AppBar(
        title: Text(rehearsalAsync.value?.title ?? l10n.rehearsalsTitle),
        actions: [
          if (mayPlan) IconButton(
            icon: const Icon(LucideIcons.pencil),
            tooltip: l10n.rehearsalEdit,
            onPressed: rehearsalAsync.value == null
                ? null
                : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        fullscreenDialog: true,
                        builder: (_) => RehearsalEditScreen(
                          rehearsal: rehearsalAsync.value!,
                        ),
                      ),
                    ),
          ),
        ],
      ),
      body: rehearsalAsync.when(
        loading: () => const LoadingState(),
        error: (_, _) => const ErrorState(),
        data: (rehearsal) {
          if (rehearsal == null) {
            return Center(child: Text(l10n.rehearsalsEmptyTitle));
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.space16,
              AppTokens.space12,
              AppTokens.space16,
              96,
            ),
            children: [
              DateConflict(PlainTable.rehearsals, rehearsalId,
                  conflictJson: rehearsal.conflictJson,
                  syncError: rehearsal.syncError),
              _HeaderCard(rehearsal: rehearsal),
              const SizedBox(height: AppTokens.space12),
              RepliesCard(
                  targetId: rehearsalId, workspaceId: rehearsal.workspaceId),
              const SizedBox(height: AppTokens.space12),
              _PlanCard(rehearsal: rehearsal),
              const SizedBox(height: AppTokens.space12),
              _TasksCard(rehearsal: rehearsal, mayPlan: mayPlan),
            ],
          );
        },
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.rehearsal});

  final Rehearsal rehearsal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(rehearsal.title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppTokens.space12),
          Consumer(
            builder: (context, ref, _) => DateGroupLine(
              kind: LocalKind.rehearsal,
              id: rehearsal.id,
              workspaceId: rehearsal.workspaceId,
              onGive: (g) => ref
                  .read(rehearsalRepositoryProvider)
                  .giveTo(rehearsal.id, g),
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
                  rehearsal.startsAt == null
                      ? l10n.rehearsalNoSchedule
                      : DateFormat.yMMMMEEEEd()
                          .add_Hm()
                          .format(rehearsal.startsAt!),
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

/// Agenda / goals / follow-up. Shows a hint when nothing has been planned yet.
class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.rehearsal});

  final Rehearsal rehearsal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final sections = <(IconData, String, String?)>[
      (LucideIcons.listOrdered, l10n.rehearsalAgendaLabel, rehearsal.agenda),
      (LucideIcons.target, l10n.rehearsalGoalsLabel, rehearsal.goals),
      (LucideIcons.stickyNote, l10n.rehearsalFollowUpLabel, rehearsal.followUp),
    ];
    final filled = sections.where((s) => s.$3 != null).toList();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.rehearsalPlanHeading,
              style: theme.textTheme.labelMedium?.copyWith(
                color: context.palette.muted,
                letterSpacing: 1.2,
              )),
          const SizedBox(height: AppTokens.space12),
          if (filled.isEmpty)
            Text(l10n.rehearsalPlanEmpty,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: context.palette.muted))
          else
            for (final (icon, label, value) in filled)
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
                          Text(value!, style: theme.textTheme.bodyMedium),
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

/// Combined repertoire (song selection) + to-do list. Repertoire rows carry a
/// `songId`; plain to-dos do not. Both are checkable and contribute to the
/// progress bar.
class _TasksCard extends ConsumerWidget {
  const _TasksCard({required this.rehearsal, required this.mayPlan});

  final Rehearsal rehearsal;
  String get rehearsalId => rehearsal.id;
  final bool mayPlan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final tasksAsync = ref.watch(rehearsalTasksProvider(rehearsalId));

    return GlassCard(
      child: tasksAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(AppTokens.space16),
          child: LoadingState(),
        ),
        error: (_, _) => const ErrorState(),
        data: (tasks) {
          // A song the person may not see still is one.
          bool isSong(WorkspaceTask t) =>
              t.songId != null || t.originInstance != null;
          final songs = tasks.where(isSong).toList();
          final todos = [for (final t in tasks) if (!isSong(t)) t];
          final progress = rehearsalProgress(tasks.map((t) => t.status));

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Repertoire ------------------------------------------------
              Row(
                children: [
                  Expanded(
                    child: Text(l10n.rehearsalRepertoireHeading,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: context.palette.muted,
                          letterSpacing: 1.2,
                        )),
                  ),
                  if (mayPlan) TextButton.icon(
                    onPressed: () => _addSongs(context, ref),
                    icon: const Icon(LucideIcons.plus, size: 16),
                    label: Text(l10n.rehearsalAddSongs),
                  ),
                ],
              ),
              if (songs.isEmpty)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: AppTokens.space4),
                  child: Text(l10n.rehearsalRepertoireEmpty,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: context.palette.muted)),
                )
              else
                Timetable(
                    rehearsal: rehearsal, songs: songs, mayPlan: mayPlan),

              const SizedBox(height: AppTokens.space12),
              const Divider(height: 1),
              const SizedBox(height: AppTokens.space12),

              // To-dos ----------------------------------------------------
              Text(l10n.rehearsalTasksHeading,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: context.palette.muted,
                    letterSpacing: 1.2,
                  )),
              if (todos.isEmpty)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: AppTokens.space4),
                  child: Text(l10n.rehearsalTasksEmpty,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: context.palette.muted)),
                )
              else
                for (final t in todos)
                  _TaskRow(
                      task: t, icon: LucideIcons.listChecks, mayPlan: mayPlan),
              if (mayPlan) _AddTaskField(rehearsalId: rehearsalId),

              // Progress --------------------------------------------------
              if (!progress.isEmpty) ...[
                const SizedBox(height: AppTokens.space12),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius:
                            BorderRadius.circular(AppTokens.radiusS),
                        child: LinearProgressIndicator(
                          value: progress.fraction,
                          minHeight: 6,
                          backgroundColor:
                              context.palette.muted.withValues(alpha: 0.2),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTokens.space12),
                    Text(
                      l10n.rehearsalProgress(progress.done, progress.total),
                      style: theme.textTheme.labelMedium
                          ?.copyWith(color: context.palette.muted),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _addSongs(BuildContext context, WidgetRef ref) async {
    final selected = await showModalBottomSheet<List<({String id, String title})>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => const _SongPickerSheet(),
    );
    if (selected == null || selected.isEmpty) return;
    final repo = ref.read(rehearsalRepositoryProvider);
    for (final s in selected) {
      await repo.addSong(
        rehearsalId: rehearsalId,
        songId: s.id,
        title: s.title,
      );
    }
  }
}

class _TaskRow extends ConsumerWidget {
  const _TaskRow(
      {required this.task, required this.icon, required this.mayPlan});

  final WorkspaceTask task;
  final IconData icon;
  final bool mayPlan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final done = isTaskDone(task.status);
    return Dismissible(
      key: ValueKey(task.id),
      direction:
          mayPlan ? DismissDirection.endToStart : DismissDirection.none,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppTokens.space16),
        child: Icon(LucideIcons.trash2,
            size: 18, color: context.palette.danger),
      ),
      onDismissed: (_) =>
          ref.read(rehearsalRepositoryProvider).removeTask(task.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTokens.space4),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: Checkbox(
                value: done,
                visualDensity: VisualDensity.compact,
                onChanged: !mayPlan ? null : (_) => ref
                    .read(rehearsalRepositoryProvider)
                    .setTaskStatus(task.id, toggledTaskStatus(task.status)),
              ),
            ),
            const SizedBox(width: AppTokens.space8),
            Icon(icon, size: 16, color: context.palette.muted),
            const SizedBox(width: AppTokens.space8),
            Expanded(
              child: InkWell(
                onTap: task.songId == null
                    ? null
                    : () => context.push('/songs/${task.songId}'),
                child: Text(
                  task.title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    decoration: done ? TextDecoration.lineThrough : null,
                    color: done ? context.palette.muted : null,
                  ),
                ),
              ),
            ),
            if (mayPlan) IconButton(
              icon: const Icon(LucideIcons.x, size: 16),
              tooltip: l10n.rehearsalRemoveTask,
              visualDensity: VisualDensity.compact,
              onPressed: () =>
                  ref.read(rehearsalRepositoryProvider).removeTask(task.id),
            ),
          ],
        ),
      ),
    );
  }
}

/// Inline "add a to-do" text field at the bottom of the to-do list.
class _AddTaskField extends ConsumerStatefulWidget {
  const _AddTaskField({required this.rehearsalId});

  final String rehearsalId;

  @override
  ConsumerState<_AddTaskField> createState() => _AddTaskFieldState();
}

class _AddTaskFieldState extends ConsumerState<_AddTaskField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    await ref.read(rehearsalRepositoryProvider).addTask(
          rehearsalId: widget.rehearsalId,
          title: title,
        );
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: AppTokens.space4),
      child: Row(
        children: [
          const SizedBox(width: 28),
          const SizedBox(width: AppTokens.space8),
          Expanded(
            child: TextField(
              controller: _controller,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                isDense: true,
                hintText: l10n.rehearsalAddTaskHint,
                border: const UnderlineInputBorder(),
              ),
              onSubmitted: (_) => _submit(),
            ),
          ),
          IconButton(
            tooltip: context.l10n.a11yAdd,
            icon: const Icon(LucideIcons.plus, size: 18),
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

/// Multi-select song picker. Returns the chosen songs (id + current title) in
/// selection order.
class _SongPickerSheet extends ConsumerStatefulWidget {
  const _SongPickerSheet();

  @override
  ConsumerState<_SongPickerSheet> createState() => _SongPickerSheetState();
}

class _SongPickerSheetState extends ConsumerState<_SongPickerSheet> {
  final _selected = <String>[];
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final songsAsync = ref.watch(songsStreamProvider);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.space16,
                0,
                AppTokens.space16,
                AppTokens.space8,
              ),
              child: TextField(
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(LucideIcons.music2, size: 18),
                  hintText: l10n.setlistPickerSearch,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) =>
                    setState(() => _query = searchKey(v.trim())),
              ),
            ),
            Expanded(
              child: songsAsync.when(
                loading: () => const LoadingState(),
                error: (_, _) => const ErrorState(),
                data: (songs) {
                  final filtered = _query.isEmpty
                      ? songs
                      : songs
                          .where((s) =>
                              searchKey(s.title).contains(_query) ||
                              searchKey(s.artist ?? '').contains(_query))
                          .toList();
                  if (filtered.isEmpty) {
                    return Center(
                      child: Text(l10n.setlistPickerEmpty,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: context.palette.muted)),
                    );
                  }
                  return ListView.builder(
                    controller: scrollController,
                    itemCount: filtered.length,
                    itemBuilder: (context, i) {
                      final song = filtered[i];
                      final selectedIndex = _selected.indexOf(song.id);
                      return CheckboxListTile(
                        value: selectedIndex >= 0,
                        onChanged: (v) => setState(() {
                          if (v == true) {
                            _selected.add(song.id);
                          } else {
                            _selected.remove(song.id);
                          }
                        }),
                        title: Text(song.title),
                        subtitle: (song.artist ?? '').isEmpty
                            ? null
                            : Text(song.artist!),
                        secondary: selectedIndex >= 0
                            ? CircleAvatar(
                                radius: 12,
                                child: Text('${selectedIndex + 1}',
                                    style: theme.textTheme.labelSmall),
                              )
                            : null,
                      );
                    },
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.space16),
                child: FilledButton.icon(
                  onPressed: _selected.isEmpty
                      ? null
                      : () {
                          final songs =
                              ref.read(songsStreamProvider).value ??
                                  const <Song>[];
                          final byId = {for (final s in songs) s.id: s};
                          final result = <({String id, String title})>[
                            for (final id in _selected)
                              if (byId[id] != null)
                                (id: id, title: byId[id]!.title),
                          ];
                          Navigator.pop(context, result);
                        },
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: Text(l10n.setlistAddSelected(_selected.length)),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
