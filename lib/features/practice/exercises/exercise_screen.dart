import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/music/music_settings.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';
import 'package:songsetcentral/core/notation/verovio_view.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/tab_text.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/features/practice/widgets/hear_myself.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart';
import 'package:songsetcentral/features/practice/core/practice_exercise.dart';
import 'package:songsetcentral/features/practice/core/practice_exercise_generator.dart';
import 'package:songsetcentral/features/practice/core/practice_profile.dart';
import 'package:songsetcentral/features/practice/core/practice_range_provider.dart';
import 'package:songsetcentral/features/practice/exercises/exercise_trainer_screen.dart';
import 'package:songsetcentral/features/practice/sing_screen.dart';
import 'package:songsetcentral/features/songs/data/song_view.dart'
    show NotationLens;
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// What is shown of an exercise: what it is, doing it, or all its notes.
enum ExercisePage { about, start, notes }

/// One exercise in the person's range: a short example first, then the whole
/// page for doing it.
class ExerciseScreen extends ConsumerWidget {
  const ExerciseScreen({
    super.key,
    required this.profile,
    required this.exerciseId,
    this.page = ExercisePage.about,
  });

  final PracticeProfile profile;
  final String exerciseId;
  final ExercisePage page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercise =
        profile.exercises.where((e) => e.id == exerciseId).firstOrNull;
    final range = ref.watch(practiceRangeProvider(profile.id));
    if (exercise == null || range.isLoading && !range.hasValue) {
      return Scaffold(
        appBar: AppBar(),
        body: exercise == null ? const ErrorState() : const LoadingState(),
      );
    }
    final pause =
        ref.watch(singLookProvider).pauses[profile.id] ?? profile.pause;
    final score = generateExercise(
      exercise,
      range.value ?? PitchRange.defaultRange,
      voicing: profile.voicing,
      bpm: profile.bpm,
      pause: pause,
    );
    final name = exerciseName(context.l10n, exerciseId);
    return switch (page) {
      ExercisePage.about => _About(
          profile: profile,
          exercise: exercise,
          score: score,
          name: name,
          pause: pause,
        ),
      ExercisePage.start => _Doing(score: score, name: name),
      ExercisePage.notes => Scaffold(
          appBar: AppBar(title: Text(name)),
          body: SafeArea(child: ExerciseNotes(score, lens: profile.defaultLens)),
        ),
    };
  }
}

/// Keeps the score while the page is open: made anew it would begin again.
class _Doing extends StatefulWidget {
  const _Doing({required this.score, required this.name});

  final SongScore score;
  final String name;

  @override
  State<_Doing> createState() => _DoingState();
}

class _DoingState extends State<_Doing> {
  late final _score = widget.score;

  @override
  Widget build(BuildContext context) =>
      SingScreen.exercise(_score, title: widget.name);
}

/// The notes of an exercise, or its tablature.
class ExerciseNotes extends StatelessWidget {
  const ExerciseNotes(this.score, {super.key, required this.lens});

  final SongScore score;
  final NotationLens lens;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (lens == NotationLens.tab) {
      final tab = (songScorePartToTab(score, score.parts.first.id) ?? '')
          .split('\n')
          .where((l) => !l.trimLeft().startsWith('{'))
          .join('\n')
          .trim();
      if (tab.isEmpty) return Center(child: Text(l10n.notationNoTab));
      return SingleChildScrollView(
        padding: const EdgeInsets.all(AppTokens.space12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Text(
            tab,
            style: monoStyle.copyWith(height: 1.4),
          ),
        ),
      );
    }
    if (!verovioViewSupported) {
      return Center(child: Text(l10n.notationUnsupported));
    }
    return VerovioView(musicXml: songScoreToMusicXml(score));
  }
}

class _About extends ConsumerStatefulWidget {
  const _About({
    required this.profile,
    required this.exercise,
    required this.score,
    required this.name,
    required this.pause,
  });

  final PracticeProfile profile;
  final PracticeExercise exercise;
  final SongScore score;
  final String name;
  final int pause;

  @override
  ConsumerState<_About> createState() => _AboutState();
}

class _AboutState extends ConsumerState<_About> {
  // Needed when leaving, too late to look it up then.
  late final SongPlayer _player = ref.read(songPlayerProvider);
  bool _sounded = false;

  String get _path =>
      '/practice/vocal/${widget.profile.id}/${widget.exercise.id}';

  @override
  void dispose() {
    if (_sounded) _player.stop();
    super.dispose();
  }

  Future<void> _hear(SongScore example) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    if (_player.status.value == PlaybackStatus.playing ||
        _player.status.value == PlaybackStatus.loading) {
      return _player.stop();
    }
    _sounded = true;
    try {
      await _player.play(buildPlaybackSchedule(example,
          voice: ref.read(musicSettingsProvider).voice,
          tempoFactor: ref.read(singLookProvider).tempo));
    } on PlaybackException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.playbackError)));
    }
  }

  Future<void> _start() async {
    if (_sounded) await _player.stop();
    if (mounted) context.push('$_path/${ExercisePage.start.name}');
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(songRepositoryProvider).importSongScore(
          widget.score.copyWith(work: Work(title: widget.name)),
          fallbackTitle: widget.name,
        );
    messenger.showSnackBar(SnackBar(content: Text(l10n.vocalSaved)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final example = exampleOf(widget.exercise, widget.score);
    final span = scoreMidiSpan(widget.score);
    final tempo = ref.watch(singLookProvider).tempo;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.name),
        actions: [
          PopupMenuButton<VoidCallback>(
            tooltip: l10n.menuMore,
            onSelected: (run) => run(),
            itemBuilder: (context) => [
              menuItem(() => context.push('$_path/${ExercisePage.notes.name}'),
                  LucideIcons.music, l10n.exerciseAllNotes),
              menuItem(_save, LucideIcons.filePlus, l10n.vocalSaveAsSong),
            ],
          ),
        ],
      ),
      // The way to begin stays in sight, however small the screen is.
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.space12),
          child: FilledButton.icon(
            style: goldButtonStyle,
            onPressed: _start,
            icon: const Icon(LucideIcons.play, size: 18),
            label: Text(l10n.exerciseStart),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: AppTokens.pagePadding,
          children: [
            Text(exerciseDescription(l10n, widget.exercise.id),
                style: theme.textTheme.bodyLarge),
            if (span != null) ...[
              const SizedBox(height: AppTokens.space4),
              Text(l10n.vocalReaches(noteName(span.low), noteName(span.high)),
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: context.palette.muted)),
            ],
            SectionTitle(l10n.exerciseExample),
            SizedBox(
              height: widget.profile.voicing.isGrandStaff ? 260 : 190,
              child: ExerciseNotes(example, lens: widget.profile.defaultLens),
            ),
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ValueListenableBuilder<PlaybackStatus>(
                  valueListenable: _player.status,
                  builder: (context, status, _) {
                    final busy = status == PlaybackStatus.playing ||
                        status == PlaybackStatus.loading;
                    return OutlinedButton.icon(
                      onPressed: () => _hear(example),
                      icon: Icon(busy ? LucideIcons.square : LucideIcons.volume2,
                          size: 18),
                      label: Text(busy ? l10n.playbackStop : l10n.exerciseHear),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space12),
            Text(l10n.playTempo((tempo * 100).round()),
                style: theme.textTheme.titleSmall),
            Slider(
              value: tempo,
              min: 0.4,
              max: 1.2,
              divisions: 16,
              label: '${(tempo * 100).round()} %',
              semanticFormatterCallback: (v) => '${(v * 100).round()} %',
              onChanged: (v) {
                ref
                    .read(singLookProvider.notifier)
                    .set(ref.read(singLookProvider).copyWith(tempo: v));
              },
            ),
            const SizedBox(height: AppTokens.space8),
            Text(l10n.exercisePause, style: theme.textTheme.titleSmall),
            const SizedBox(height: AppTokens.space8),
            WrappingChoice<int>(
              segments: [
                for (final (beats, name) in [
                  (0, l10n.exercisePauseNone),
                  (2, l10n.exercisePauseShort),
                  (4, l10n.exercisePauseLong),
                ])
                  ButtonSegment(value: beats, label: Text(name)),
              ],
              selected: {widget.pause},
              onSelectionChanged: (s) {
                final look = ref.read(singLookProvider);
                ref.read(singLookProvider.notifier).set(look.copyWith(
                    pauses: {...look.pauses, widget.profile.id: s.first}));
              },
            ),
            const SizedBox(height: AppTokens.space8),
            const SingSound(cue: true),
            const HearMyself(),
            const SizedBox(height: AppTokens.space8),
            Text(l10n.exerciseHow,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: context.palette.muted)),
          ],
        ),
      ),
    );
  }
}
