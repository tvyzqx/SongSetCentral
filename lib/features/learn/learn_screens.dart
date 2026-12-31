import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/learn/data/learn.dart';
import 'package:songsetcentral/features/learn/learn_pictures.dart';
import 'package:songsetcentral/features/practice/exercises/exercise_trainer_screen.dart'
    show exerciseName;
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

String learnAreaName(AppLocalizations l10n, String area) => switch (area) {
      'voice' => l10n.learnVoice,
      'theory' => l10n.learnTheory,
      'practice' => l10n.learnPractice,
      'guitar' => l10n.tuningGuitar,
      'piano' => l10n.profilePiano,
      'flute' => l10n.profileFlute,
      'bass' => l10n.tuningBass,
      'drums' => l10n.learnDrums,
      _ => l10n.tuningUkulele,
    };

IconData _areaIcon(String area) => switch (area) {
      'voice' => LucideIcons.mic,
      'theory' => LucideIcons.bookOpen,
      'practice' => LucideIcons.users,
      'drums' => LucideIcons.disc,
      'piano' => Icons.piano,
      _ => LucideIcons.music,
    };

/// The cards, once they are read.
class _Content extends ConsumerWidget {
  const _Content(this.builder);

  final Widget Function(BuildContext context, LearnContent content) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(learnProvider(Localizations.localeOf(context).languageCode))
      .when(
        data: (c) => builder(context, c),
        loading: () => const LoadingState(),
        error: (_, _) => const ErrorState(),
      );
}

StudioRow _problemRow(BuildContext context, LearnProblem p) => StudioRow(
      icon: LucideIcons.helpCircle,
      title: learnText(p.title),
      chevron: true,
      onTap: () => context.push('/practice/learn/problem/${p.id}'),
    );

StudioRow _cardRow(BuildContext context, LearnCard c, Set<String> tried,
        {bool area = false}) =>
    StudioRow(
      leading: Icon(
        tried.contains(c.id) ? LucideIcons.checkCircle : LucideIcons.circle,
        color: tried.contains(c.id)
            ? context.palette.success
            : context.palette.muted,
        semanticLabel:
            tried.contains(c.id) ? context.l10n.learnTried : null,
      ),
      title: learnText(c.title),
      subtitle: [
        if (area) learnAreaName(context.l10n, c.area),
        learnText(c.gist),
      ].join(' · '),
      chevron: true,
      onTap: () => context.push('/practice/learn/card/${c.id}'),
    );

/// "Understanding": what does not work, and the ways from the beginning on.
class LearnScreen extends ConsumerStatefulWidget {
  const LearnScreen({super.key});

  @override
  ConsumerState<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends ConsumerState<LearnScreen> {
  final _search = TextEditingController();
  bool _all = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tried = ref.watch(learnTriedProvider);
    final query = _search.text.trim();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.learnTitle)),
      body: _Content((context, content) {
        final found = content.search(query);
        final problems = _all ? content.problems : _mixed(content);
        return ListView(
          padding: const EdgeInsets.only(bottom: AppTokens.space24),
          children: [
            Padding(
              padding: const EdgeInsets.all(AppTokens.space12),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: l10n.learnSearch,
                  prefixIcon: const Icon(LucideIcons.search, size: 18),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.learnSearchClear,
                          icon: const Icon(LucideIcons.x, size: 18),
                          onPressed: () => setState(_search.clear),
                        ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            if (query.isNotEmpty) ...[
              if (found.problems.isEmpty && found.cards.isEmpty)
                Padding(
                  padding: AppTokens.pagePadding,
                  child: Text(l10n.learnNothing),
                ),
              for (final p in found.problems) _problemRow(context, p),
              for (final c in found.cards)
                _cardRow(context, c, tried, area: true),
            ] else ...[
              SectionTitle(l10n.learnProblems),
              for (final p in problems) _problemRow(context, p),
              if (!_all)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => setState(() => _all = true),
                    child: Text(l10n.learnMore(content.problems.length)),
                  ),
                ),
              SectionTitle(l10n.learnWays),
              for (final area in learnAreas)
                StudioRow(
                  icon: _areaIcon(area),
                  title: learnAreaName(l10n, area),
                  subtitle: () {
                    final way = content.cards.where((c) => c.area == area);
                    return l10n.learnProgress(
                        way.where((c) => tried.contains(c.id)).length,
                        way.length);
                  }(),
                  chevron: true,
                  onTap: () => context.push('/practice/learn/area/$area'),
                ),
            ],
          ],
        );
      }),
    );
  }

  /// One of each area to begin with, singing twice.
  static List<LearnProblem> _mixed(LearnContent content) {
    final seen = <String, int>{};
    return [
      for (final p in content.problems)
        if ((seen[p.area] = (seen[p.area] ?? 0) + 1) <=
            (p.area == 'voice' ? 3 : p.area == 'flute' || p.area == 'bass' ? 0 : 1))
          p,
    ];
  }
}

/// One way: from the first card to those for people who know more.
class LearnAreaScreen extends ConsumerWidget {
  const LearnAreaScreen({super.key, required this.area});

  final String area;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tried = ref.watch(learnTriedProvider);
    return Scaffold(
      appBar: AppBar(title: Text(learnAreaName(l10n, area))),
      body: _Content((context, content) {
        final problems = content.problems.where((p) => p.area == area);
        final way = content.cards.where((c) => c.area == area);
        return ListView(
          padding: const EdgeInsets.only(bottom: AppTokens.space24),
          children: [
            if (problems.isNotEmpty) SectionTitle(l10n.learnProblems),
            for (final p in problems) _problemRow(context, p),
            for (final (level, name) in [
              (1, l10n.learnLevel1),
              (2, l10n.learnLevel2),
              (3, l10n.learnLevel3),
            ])
              if (way.any((c) => c.level == level)) ...[
                SectionTitle(name),
                for (final c in way)
                  if (c.level == level) _cardRow(context, c, tried),
              ],
          ],
        );
      }),
    );
  }
}

/// Something that does not work: what helps at once, then what is behind it.
class LearnProblemScreen extends ConsumerWidget {
  const LearnProblemScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tried = ref.watch(learnTriedProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.learnTitle)),
      body: _Content((context, content) {
        final p = content.problem(id);
        if (p == null) return const ErrorState();
        return ListView(
          padding: const EdgeInsets.only(bottom: AppTokens.space24),
          children: [
            Padding(
              padding: const EdgeInsets.all(AppTokens.space12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(learnText(p.title),
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: AppTokens.space12),
                  _Box(
                    icon: LucideIcons.zap,
                    title: l10n.learnFirst,
                    text: p.first,
                    strong: true,
                  ),
                ],
              ),
            ),
            SectionTitle(l10n.learnBehind),
            for (final c in p.cards)
              if (content.card(c) case final card?)
                _cardRow(context, card, tried),
          ],
        );
      }),
    );
  }
}

/// A part of a card that stands out.
class _Box extends StatelessWidget {
  const _Box({
    required this.icon,
    required this.title,
    required this.text,
    this.strong = false,
    this.color,
  });

  final IconData icon;
  final String title;
  final String text;
  final bool strong;

  /// Of the icon; the text is always readable.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppTokens.space12),
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: strong
            ? theme.colorScheme.secondaryContainer
            : context.palette.surfaceAlt,
        borderRadius: BorderRadius.circular(AppTokens.radiusL),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon,
              size: 20,
              color: color ??
                  (strong
                      ? theme.colorScheme.onSecondaryContainer
                      : theme.colorScheme.primary)),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: strong
                            ? theme.colorScheme.onSecondaryContainer
                            : null)),
                const SizedBox(height: AppTokens.space4),
                Text(learnText(text),
                    style: theme.textTheme.bodyLarge?.copyWith(
                        color: strong
                            ? theme.colorScheme.onSecondaryContainer
                            : null)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One card: what it is about, trying it at once, and what goes wrong.
class LearnCardScreen extends ConsumerStatefulWidget {
  const LearnCardScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<LearnCardScreen> createState() => _LearnCardScreenState();
}

class _LearnCardScreenState extends ConsumerState<LearnCardScreen> {
  // Needed when leaving, too late to look it up then.
  late final SongPlayer _player = ref.read(songPlayerProvider);
  bool _sounded = false;

  @override
  void initState() {
    super.initState();
    _player;
  }

  @override
  void dispose() {
    if (_sounded) _player.stop();
    super.dispose();
  }

  Future<void> _hear(LearnCard card) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    if (_player.status.value == PlaybackStatus.playing ||
        _player.status.value == PlaybackStatus.loading) {
      return _player.stop();
    }
    _sounded = true;
    try {
      await _player.play(learnSound(card));
    } on PlaybackException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.playbackError)));
    }
  }

  (IconData, String, String) _place(AppLocalizations l10n, String go) {
    if (go.startsWith('ex:')) {
      final path = go.substring(3);
      return (
        LucideIcons.dumbbell,
        l10n.learnGoExercise(exerciseName(l10n, path.split('/').last)),
        '/practice/vocal/$path',
      );
    }
    return switch (go) {
      'tuner' => (LucideIcons.activity, l10n.tunerTitle, '/practice/tuner'),
      'metronome' => (
          LucideIcons.timer,
          l10n.metronomeTitle,
          '/practice/metronome'
        ),
      'range' => (LucideIcons.moveVertical, l10n.rangeTitle, '/practice/range'),
      'intonation' => (
          LucideIcons.target,
          l10n.intonationTitle,
          '/practice/intonation'
        ),
      'speed' => (
          LucideIcons.gauge,
          l10n.speedTrainerTitle,
          '/practice/speed'
        ),
      _ => (LucideIcons.clock, l10n.practiceFree, '/practice/session'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final tried = ref.watch(learnTriedProvider).contains(widget.id);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.learnTitle)),
      body: _Content((context, content) {
        final card = content.card(widget.id);
        if (card == null) return const ErrorState();
        final next = content.after(card);
        return ListView(
          padding: AppTokens.pagePadding,
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(learnAreaName(l10n, card.area),
                        style: theme.textTheme.labelLarge
                            ?.copyWith(color: theme.colorScheme.tertiary)),
                    Semantics(
                      header: true,
                      child: Text(learnText(card.title),
                          style: theme.textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(height: AppTokens.space12),
                    _Box(
                      icon: LucideIcons.lightbulb,
                      title: l10n.learnGist,
                      text: card.gist,
                      strong: true,
                    ),
                    Text(learnText(card.text), style: theme.textTheme.bodyLarge),
                    if (card.pic != null) ...[
                      const SizedBox(height: AppTokens.space16),
                      LearnPicture(card),
                    ],
                    if (card.sound != null) ...[
                      const SizedBox(height: AppTokens.space12),
                      ValueListenableBuilder<PlaybackStatus>(
                        valueListenable: _player.status,
                        builder: (context, status, _) {
                          final busy = status == PlaybackStatus.playing ||
                              status == PlaybackStatus.loading;
                          return OutlinedButton.icon(
                            onPressed: () => _hear(card),
                            icon: Icon(
                                busy ? LucideIcons.square : LucideIcons.volume2,
                                size: 18),
                            label: Text(
                                busy ? l10n.playbackStop : l10n.exerciseHear),
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: AppTokens.space20),
                    Semantics(
                      header: true,
                      child: Text(l10n.learnTry,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(height: AppTokens.space8),
                    for (final (i, s) in card.steps.indexed)
                      Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppTokens.space12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: theme.colorScheme.primary,
                              child: Text('${i + 1}',
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                      color: theme.colorScheme.onPrimary,
                                      fontWeight: FontWeight.w800)),
                            ),
                            const SizedBox(width: AppTokens.space12),
                            Expanded(
                              child: Text(learnText(s),
                                  style: theme.textTheme.bodyLarge),
                            ),
                          ],
                        ),
                      ),
                    if (card.go.isNotEmpty)
                      Wrap(
                        spacing: AppTokens.space8,
                        runSpacing: AppTokens.space8,
                        children: [
                          for (final g in card.go)
                            if (_place(l10n, g) case (final icon, final name, final path))
                              FilledButton.icon(
                                style: goldButtonStyle,
                                onPressed: () {
                                  if (_sounded) _player.stop();
                                  context.push(path);
                                },
                                icon: Icon(icon, size: 18),
                                label: Text(name),
                              ),
                        ],
                      ),
                    const SizedBox(height: AppTokens.space20),
                    _Box(
                      icon: LucideIcons.alertTriangle,
                      color: context.palette.warning,
                      title: l10n.learnMistake,
                      text: card.mistake,
                    ),
                    if (card.myth case final myth?)
                      _Box(
                        icon: LucideIcons.messageCircle,
                        title: l10n.learnMyth(learnText(myth.wrong)),
                        text: myth.right,
                      ),
                    _Box(
                      icon: LucideIcons.checkCircle,
                      color: context.palette.success,
                      title: l10n.learnSign,
                      text: card.sign,
                    ),
                    if (card.care case final care?)
                      _Box(
                        icon: LucideIcons.heartPulse,
                        color: theme.colorScheme.error,
                        title: l10n.learnCare,
                        text: '$care\n${l10n.learnNoAdvice}',
                      ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(l10n.learnTried),
                      value: tried,
                      onChanged: (v) => ref
                          .read(learnTriedProvider.notifier)
                          .set(card.id, v!),
                    ),
                    if (next != null)
                      OutlinedButton.icon(
                        // In place of this one: back leads to the list.
                        onPressed: () => context
                            .pushReplacement('/practice/learn/card/${next.id}'),
                        icon: const Icon(LucideIcons.arrowRight, size: 18),
                        label: Text(l10n.learnNext(learnText(next.title))),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
