import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/practice/data/practice_list.dart';
import 'package:songsetcentral/features/rehearsals/data/rehearsal_plan.dart';
import 'package:songsetcentral/features/rehearsals/data/rehearsal_repository.dart';
import 'package:songsetcentral/features/rehearsals/data/timetable.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The songs of a rehearsal in their order, with times and what is on now.
class Timetable extends ConsumerWidget {
  const Timetable({
    super.key,
    required this.rehearsal,
    required this.songs,
    required this.mayPlan,
  });

  final Rehearsal rehearsal;
  final List<WorkspaceTask> songs;
  final bool mayPlan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final repo = ref.read(rehearsalRepositoryProvider);
    final plan = RehearsalPlan.decode(rehearsal.planJson);
    final byId = {for (final t in songs) t.id: t};
    final ids = plan.arrange(byId.keys);
    final starts = plan.starts(ids, rehearsal.startsAt);
    final total = plan.total(ids);
    final complete = ids.every(plan.minutes.containsKey);
    final now = ids.contains(plan.now) ? plan.now : null;
    final time = DateFormat.Hm(locale);

    void change(RehearsalPlan Function(RehearsalPlan p) f) =>
        repo.changePlan(rehearsal.id, f);
    void move(int from, int to) {
      if (to < 0 || to >= ids.length) return;
      final next = [...ids];
      next.insert(to, next.removeAt(from));
      change((p) => p.copyWith(order: next));
    }

    void setNow(String? id) => change((p) => p.copyWith(
          now: () => id,
          since: () => id == null ? null : DateTime.now(),
        ));

    Future<void> next() async {
      final at = ids.indexOf(now!);
      await repo.setTaskStatus(now, 'done');
      setNow(at + 1 < ids.length ? ids[at + 1] : null);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (now != null)
          _Now(
            title: byId[now]!.title,
            since: plan.since,
            minutes: plan.minutes[now],
            onOpen: byId[now]!.songId == null
                ? null
                : () => context.push('/songs/${byId[now]!.songId}'),
            onNext: mayPlan ? next : null,
            onStop: mayPlan ? () => setNow(null) : null,
          ),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: ids.length,
          onReorder: (from, to) => move(from, to > from ? to - 1 : to),
          itemBuilder: (context, i) {
            final t = byId[ids[i]]!;
            final done = isTaskDone(t.status);
            final minutes = plan.minutes[t.id];
            return Material(
              key: ValueKey(t.id),
              color: t.id == now
                  ? theme.colorScheme.secondaryContainer
                  : Colors.transparent,
              child: Row(
                children: [
                  if (mayPlan)
                    ReorderableDragStartListener(
                      index: i,
                      child: const SizedBox(
                        width: 28,
                        height: 48,
                        child: Icon(LucideIcons.gripVertical, size: 16),
                      ),
                    ),
                  SizedBox.square(
                    dimension: 48,
                    child: Checkbox(
                      value: done,
                      semanticLabel: t.title,
                      onChanged: !mayPlan
                          ? null
                          : (_) => repo.setTaskStatus(
                              t.id, toggledTaskStatus(t.status)),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: t.songId == null
                          ? null
                          : () => context.push('/songs/${t.songId}'),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.title,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                decoration:
                                    done ? TextDecoration.lineThrough : null,
                                color: done ? context.palette.muted : null,
                              ),
                            ),
                            if (starts[t.id] != null || minutes != null)
                              Text(
                                [
                                  if (starts[t.id] case final s?
                                      when complete || i == 0 || minutes != null)
                                    time.format(s),
                                  if (minutes != null)
                                    l10n.planMinutes(minutes),
                                ].join(' · '),
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: context.palette.muted),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (mayPlan)
                    PopupMenuButton<VoidCallback>(
                      tooltip: l10n.menuMore,
                      onSelected: (run) => run(),
                      itemBuilder: (_) => [
                        menuItem(() => setNow(t.id), LucideIcons.play,
                            l10n.planSetNow),
                        menuItem(() async {
                          final m = await _askMinutes(context, minutes);
                          if (m == null) return;
                          change((p) => p.copyWith(minutes: {
                                for (final e in p.minutes.entries)
                                  if (e.key != t.id) e.key: e.value,
                                if (m > 0) t.id: m,
                              }));
                        }, LucideIcons.clock, l10n.planSetMinutes),
                        if (i > 0)
                          menuItem(() => move(i, i - 1), LucideIcons.arrowUp,
                              l10n.planMoveUp),
                        if (i + 1 < ids.length)
                          menuItem(() => move(i, i + 1), LucideIcons.arrowDown,
                              l10n.planMoveDown),
                        menuItem(() => repo.removeTask(t.id), LucideIcons.x,
                            l10n.rehearsalRemoveTask),
                      ],
                    ),
                ],
              ),
            );
          },
        ),
        if (total > 0)
          Padding(
            padding: const EdgeInsets.only(top: AppTokens.space8),
            child: Text(
              [
                l10n.planTotal(total),
                if (complete && rehearsal.startsAt != null)
                  l10n.planEnds(time.format(
                      rehearsal.startsAt!.add(Duration(minutes: total)))),
              ].join(' · '),
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: context.palette.muted),
            ),
          ),
        if (songs.any((t) => t.songId != null))
          TextButton.icon(
            onPressed: () => _practice(context, ref, [
              for (final id in ids) ?byId[id]!.songId,
            ]),
            icon: const Icon(LucideIcons.target, size: 18),
            label: Text(l10n.planToPractice),
          ),
      ],
    );
  }

  Future<void> _practice(
      BuildContext context, WidgetRef ref, List<String> songs) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(practiceListRepositoryProvider);
    final there = {...await repo.watchSongIds().first};
    final fresh = {for (final s in songs) if (!there.contains(s)) s};
    await repo.add(songs);
    messenger.showSnackBar(
        SnackBar(content: Text(l10n.planPracticeAdded(fresh.length))));
  }

  /// 0 = no time; null = cancelled.
  static Future<int?> _askMinutes(BuildContext context, int? now) =>
      showDialog<int>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(context.l10n.planSetMinutes),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.space24),
              child: Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space8,
                children: [
                  ChoiceChip(
                    label: Text(context.l10n.planNoMinutes),
                    selected: now == null,
                    onSelected: (_) => Navigator.pop(context, 0),
                  ),
                  for (final m in {
                    5, 10, 15, 20, 25, 30, 40, 45, 60, 90, ?now, //
                  }.toList()
                    ..sort())
                    ChoiceChip(
                      label: Text(context.l10n.planMinutes(m)),
                      selected: now == m,
                      onSelected: (_) => Navigator.pop(context, m),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
}

/// What is on, with the time that has passed.
class _Now extends StatefulWidget {
  const _Now({
    required this.title,
    required this.since,
    required this.minutes,
    required this.onOpen,
    required this.onNext,
    required this.onStop,
  });

  final String title;
  final DateTime? since;
  final int? minutes;
  final VoidCallback? onOpen;
  final VoidCallback? onNext;
  final VoidCallback? onStop;

  @override
  State<_Now> createState() => _NowState();
}

class _NowState extends State<_Now> {
  late final Timer _timer = Timer.periodic(
      const Duration(seconds: 20), (_) => mounted ? setState(() {}) : null);

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final since = widget.since;
    final passed = since == null
        ? null
        : DateTime.now().difference(since).inMinutes.clamp(0, 999);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppTokens.space8),
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppTokens.radiusM),
      ),
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.planNow),
            Text(
              widget.title,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (passed != null)
              Text(widget.minutes == null
                  ? l10n.planMinutes(passed)
                  : '$passed / ${l10n.planMinutes(widget.minutes!)}'),
            Wrap(
              spacing: AppTokens.space8,
              children: [
                if (widget.onNext != null)
                  FilledButton(
                    style: goldButtonStyle,
                    onPressed: widget.onNext,
                    child: Text(l10n.planNext),
                  ),
                if (widget.onOpen != null)
                  TextButton(
                    onPressed: widget.onOpen,
                    child: Text(l10n.songOpen),
                  ),
                if (widget.onStop != null)
                  TextButton(
                    onPressed: widget.onStop,
                    child: Text(l10n.planStop),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
