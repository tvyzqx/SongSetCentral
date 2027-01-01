import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/metronome_engine.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/info_pill.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/practice/data/gamification_logic.dart';
import 'package:songsetcentral/features/practice/data/gamification_repository.dart';
import 'package:songsetcentral/features/practice/data/practice_list.dart';
import 'package:songsetcentral/features/practice/data/practice_repository.dart';
import 'package:songsetcentral/features/practice/data/practice_stats.dart';
import 'package:songsetcentral/features/setlists/setlist_builder_screen.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/song_actions.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Practising: the personal list with how well each song is known, and the
/// history. Below the list are the tools.
class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: areaHeader(
          context,
          l10n.practiceTitle,
          actions: [
            IconButton(
              tooltip: l10n.practiceAddSongs,
              icon: const Icon(LucideIcons.plus),
              onPressed: () => addPracticeSongs(context, ref),
            ),
          ],
        ),
        body: Column(
          children: [
            StudioTabBar(labels: [l10n.practiceList, l10n.historyTitle]),
            Expanded(
              child: TabBarView(
                children: [
                  const _PracticeList(),
                  ListView(
                    padding: AppTokens.pagePadding,
                    children: [
                      ref.watch(recentPracticeSessionsProvider).when(
                            data: (list) => _History(sessions: list),
                            loading: () => const LoadingState(),
                            error: (_, _) => const ErrorState(),
                          ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chooses songs of the library for the practice list.
Future<void> addPracticeSongs(BuildContext context, WidgetRef ref) async {
  final repo = ref.read(practiceListRepositoryProvider);
  final chosen = await showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => SongPickerSheet(
      offered: (ref, songs) {
        final there =
            ref.watch(practiceSongIdsProvider).value?.toSet() ?? const {};
        return [
          for (final s in songs)
            if (!there.contains(s.id)) s,
        ];
      },
    ),
  );
  if (chosen != null && chosen.isNotEmpty) await repo.add(chosen);
}

String _sessionPath(Song song) =>
    '/practice/session?songId=${Uri.encodeQueryComponent(song.id)}';

/// Asks for the tempo to reach with a song; empty means the song's.
Future<void> _chooseTempo(
    BuildContext context, WidgetRef ref, Song song, int? own) async {
  final repo = ref.read(practiceListRepositoryProvider);
  final chosen = await showDialog<({int? bpm})>(
    context: context,
    builder: (_) => _TempoDialog(own: own, usual: song.bpm),
  );
  if (chosen != null) await repo.setTempo(song.id, chosen.bpm);
}

class _TempoDialog extends StatefulWidget {
  const _TempoDialog({required this.own, required this.usual});

  final int? own;
  final int? usual;

  @override
  State<_TempoDialog> createState() => _TempoDialogState();
}

class _TempoDialogState extends State<_TempoDialog> {
  late final _bpm = TextEditingController(text: '${widget.own ?? ''}');
  bool _bad = false;

  @override
  void dispose() {
    _bpm.dispose();
    super.dispose();
  }

  void _save() {
    final text = _bpm.text.trim();
    final bpm = int.tryParse(text);
    if (text.isNotEmpty &&
        (bpm == null ||
            bpm < MetronomeEngine.minBpm ||
            bpm > MetronomeEngine.maxBpm)) {
      setState(() => _bad = true);
      return;
    }
    Navigator.pop(context, (bpm: bpm));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.practiceTargetTempo),
      content: TextField(
        controller: _bpm,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: 'BPM',
          hintText: widget.usual?.toString(),
          helperText: widget.usual == null
              ? l10n.practiceTempoNone
              : l10n.practiceTempoUsual(widget.usual!),
          helperMaxLines: 3,
          errorText: _bad
              ? l10n.practiceTempoRange(
                  MetronomeEngine.minBpm, MetronomeEngine.maxBpm)
              : null,
        ),
        onChanged: (_) {
          if (_bad) setState(() => _bad = false);
        },
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.songCancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.songSave)),
      ],
    );
  }
}

class _PracticeList extends ConsumerWidget {
  const _PracticeList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final songs = ref.watch(practiceSongsProvider);
    final tempos = ref.watch(practiceTemposProvider).value ?? const {};
    final sessions =
        ref.watch(recentPracticeSessionsProvider).value ?? const [];
    final byId = {for (final s in songs) s.id: s};
    // Where one stopped last; else the top of the list.
    final next = sessions.map((s) => byId[s.songId]).nonNulls.firstOrNull ??
        songs.firstOrNull;
    final last = sessions.where((s) => s.songId == next?.id).firstOrNull;
    final locale = Localizations.localeOf(context).toString();

    Widget tool(IconData icon, String title, String path) => StudioRow(
          icon: icon,
          title: title,
          chevron: true,
          onTap: () => context.push(path),
        );

    return ListView(
      padding: const EdgeInsets.only(bottom: AppTokens.space24),
      children: [
        if (next != null)
          StudioRow(
            leading: const SongTile(),
            title: next.title,
            subtitle: last == null
                ? next.artist
                : l10n.practiceLast(
                    DateFormat.MMMd(locale).format(last.startedAt),
                    formatPracticeDuration(last.durationSeconds),
                  ),
            trailing: FilledButton.icon(
              style: goldButtonStyle,
              icon: const Icon(Icons.play_arrow, size: 20),
              label: Text(
                  last == null ? l10n.practiceStart : l10n.practiceContinue),
              onPressed: () => context.push(_sessionPath(next)),
            ),
          ),
        SectionTitle(l10n.practiceMyList),
        if (songs.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: Text(
              l10n.practiceListEmpty,
              style: TextStyle(color: context.palette.muted),
            ),
          ),
        for (final song in songs)
          StudioRow(
            leading: const SongTile(),
            title: song.title,
            subtitle: song.artist,
            onTap: () => context.push(_sessionPath(song)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: MasteryChip(song.masteryLevel)),
                if (tempos[song.id] ?? song.bpm case final bpm?)
                  Padding(
                    padding: const EdgeInsets.only(left: AppTokens.space8),
                    child: Text(
                      '♩ = $bpm',
                      semanticsLabel: tempos[song.id] == null
                          ? '$bpm BPM'
                          : '${l10n.practiceTargetTempo}: $bpm BPM',
                      style: tempos[song.id] == null
                          ? null
                          : TextStyle(
                              color: Theme.of(context).colorScheme.tertiary,
                              fontWeight: FontWeight.w700,
                            ),
                    ),
                  ),
                PopupMenuButton<VoidCallback>(
                  tooltip: l10n.menuMore,
                  onSelected: (run) => run(),
                  itemBuilder: (_) => [
                    menuItem(() => chooseMastery(context, ref, song),
                        LucideIcons.checkCircle, l10n.songMastery),
                    menuItem(
                        () => _chooseTempo(
                            context, ref, song, tempos[song.id]),
                        LucideIcons.gauge,
                        l10n.practiceTargetTempo),
                    menuItem(() => context.push('/songs/${song.id}'),
                        LucideIcons.bookOpen, l10n.songOpen),
                    menuItem(() => togglePractice(context, ref, song.id),
                        LucideIcons.minus, l10n.practiceListRemove),
                  ],
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(AppTokens.space12),
          child: OutlinedButton.icon(
            onPressed: () => addPracticeSongs(context, ref),
            icon: const Icon(LucideIcons.plus, size: 18),
            label: Text(l10n.practiceAddSongs),
          ),
        ),
        SectionTitle(l10n.practiceTools),
        tool(LucideIcons.clock, l10n.practiceFree, '/practice/session'),
        tool(LucideIcons.timer, l10n.metronomeTitle, '/practice/metronome'),
        tool(LucideIcons.activity, l10n.tunerTitle, '/practice/tuner'),
        tool(LucideIcons.grid, l10n.chordsTitle, '/practice/chords'),
        tool(LucideIcons.gauge, l10n.speedTrainerTitle, '/practice/speed'),
        tool(LucideIcons.target, l10n.intonationTitle, '/practice/intonation'),
        tool(LucideIcons.moveVertical, l10n.rangeTitle, '/practice/range'),
        tool(LucideIcons.dumbbell, l10n.exercisesTitle, '/practice/vocal'),
        StudioRow(
          icon: LucideIcons.lightbulb,
          title: l10n.learnTitle,
          subtitle: l10n.learnHint,
          chevron: true,
          onTap: () => context.push('/practice/learn'),
        ),
      ],
    );
  }
}

class _History extends ConsumerWidget {
  const _History({required this.sessions});

  final List<PracticeSession> sessions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    if (sessions.isEmpty) {
      return Text(
        l10n.practiceNoSessions,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: context.palette.muted,
        ),
      );
    }

    final now = DateTime.now();
    final game = ref.watch(gamificationProvider).value;
    final streak = game?.currentStreak ??
        practiceStreakDays(sessions.map((s) => s.startedAt), today: now);
    final xp = game?.xp ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Week(sessions: sessions, now: now),
        const SizedBox(height: AppTokens.space24),
        _LevelCard(
          xp: xp,
          onTap: () => context.push('/practice/achievements'),
        ),
        const SizedBox(height: AppTokens.space12),
        SizedBox(
          width: double.infinity,
          child: _StatTile(
            label: l10n.practiceStreak,
            value: '$streak',
            icon: LucideIcons.flame,
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        GlassCard(
          padding: EdgeInsets.zero,
          child: ListTile(
            leading: const Icon(LucideIcons.barChart3),
            title: Text(l10n.progressTitle),
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () => context.push('/practice/progress'),
          ),
        ),
        const SizedBox(height: AppTokens.space24),
        Text(
          l10n.practiceRecentSessions,
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppTokens.space12),
        for (final s in sessions)
          _SessionTile(
            session: s,
            onDelete: () =>
                ref.read(practiceRepositoryProvider).deleteSession(s.id),
          ),
      ],
    );
  }
}

/// The current week: time, sessions and the minutes of each day.
class _Week extends StatelessWidget {
  const _Week({required this.sessions, required this.now});

  final List<PracticeSession> sessions;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final monday = startOfWeek(now);
    final week = sessions.where((s) => !s.startedAt.isBefore(monday)).toList();
    final minutes = [
      for (var d = 0; d < 7; d++)
        week
                .where((s) => s.startedAt.weekday == d + 1)
                .fold(0, (sum, s) => sum + s.durationSeconds) /
            60,
    ];
    final most = minutes.reduce((a, b) => a > b ? a : b);

    Widget figure(String value, String label) => Expanded(
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                Text(label, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.practiceThisWeek,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: AppTokens.space8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            figure(
              formatPracticeDuration(
                  week.fold(0, (sum, s) => sum + s.durationSeconds)),
              l10n.practiceTime,
            ),
            figure('${week.length}', l10n.progressSessions),
          ],
        ),
        const SizedBox(height: AppTokens.space16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (d, m) in minutes.indexed)
              Expanded(
                child: Semantics(
                  label: '${DateFormat.EEEE(locale).format(
                      DateTime(monday.year, monday.month, monday.day + d))}: '
                      '${m.round()} ${l10n.progressMinutes}',
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      if (m > 0)
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(m < 1 ? '<1' : '${m.round()}',
                              style: theme.textTheme.labelSmall),
                        ),
                      Container(
                        height: most == 0 ? 2 : 2 + 96 * m / most,
                        margin: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space8,
                            vertical: AppTokens.space4),
                        decoration: BoxDecoration(
                          color: m == 0
                              ? context.palette.border
                              : AppColors.gold,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(AppTokens.radiusS)),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(DateFormat.E(locale).format(DateTime(
                            monday.year, monday.month, monday.day + d))),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.xp, this.onTap});

  final int xp;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final level = levelForXp(xp);
    final progress = levelProgress(xp);
    final intoLevel = xpIntoCurrentLevel(xp);

    return GlassCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppTokens.radiusM),
                ),
                child: const Icon(LucideIcons.star, color: Colors.white),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${l10n.practiceLevel} $level',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '$intoLevel / $xpPerLevel XP',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: context.palette.muted),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(LucideIcons.award, color: context.palette.muted),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTokens.radiusPill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: context.palette.border,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const SizedBox(height: AppTokens.space8),
          Text(
            value,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            style: theme.textTheme.labelMedium
                ?.copyWith(color: context.palette.muted),
          ),
        ],
      ),
    );
  }
}

class _SessionTile extends ConsumerWidget {
  const _SessionTile({required this.session, required this.onDelete});

  final PracticeSession session;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final song = ref
        .watch(songsStreamProvider)
        .value
        ?.where((s) => s.id == session.songId)
        .firstOrNull;
    final locale = Localizations.localeOf(context).toString();
    return StudioRow(
      leading: const SongTile(),
      title: song?.title ?? l10n.practiceFree,
      subtitle: [
        DateFormat.MMMd(locale).add_Hm().format(session.startedAt),
        if (session.tempoBpm != null) '${session.tempoBpm} BPM',
        if (session.notes?.isNotEmpty ?? false) session.notes!,
      ].join(' · '),
      trailing: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(formatPracticeDuration(session.durationSeconds)),
          IconButton(
            tooltip: l10n.a11yDelete,
            onPressed: onDelete,
            icon: Icon(LucideIcons.trash2,
                size: 18, color: context.palette.muted),
          ),
        ],
      ),
    );
  }
}
