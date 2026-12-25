import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/mic_pitch_stream.dart';
import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';
import 'package:songsetcentral/core/notation/verovio_view.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/features/practice/core/exercise_run_config.dart';
import 'package:songsetcentral/features/practice/core/live_feedback.dart'
    show keyTonicName;
import 'package:songsetcentral/features/practice/core/pitch_range.dart';
import 'package:songsetcentral/features/practice/core/practice_exercise.dart';
import 'package:songsetcentral/features/practice/core/practice_exercise_generator.dart';
import 'package:songsetcentral/features/practice/core/practice_profile.dart';
import 'package:songsetcentral/features/practice/core/practice_range_provider.dart';
import 'package:songsetcentral/features/practice/data/exercise_run_config_prefs.dart';
import 'package:songsetcentral/features/practice/data/range_history.dart';
import 'package:songsetcentral/features/practice/live_feedback_screen.dart';
import 'package:songsetcentral/features/songs/data/song_view.dart' show NotationLens;
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Range-oriented practice exercises for one [PracticeProfile]. Pick an
/// exercise → it's generated as a [SongScore] sweeping from the middle of the
/// user's stored range to the chosen extreme(s) and back, rendered with Verovio
/// and played through the per-part synth. The session card shapes generation:
/// Üben (stay in range) vs. Entwickeln (+1/+2 semitones past both ends), sweep
/// direction/order, clef, reference tone and breathing pauses. The range is set
/// with steppers or — when the profile captures by ear — by singing/playing in.
class ExerciseTrainerScreen extends ConsumerStatefulWidget {
  const ExerciseTrainerScreen({super.key, required this.profile});

  final PracticeProfile profile;

  @override
  ConsumerState<ExerciseTrainerScreen> createState() =>
      _ExerciseTrainerScreenState();
}

class _ExerciseTrainerScreenState extends ConsumerState<ExerciseTrainerScreen> {
  PracticeExercise? _selected;
  double _tempoFactor = 1.0;
  int _fifths = 0; // key the exercise is generated in (0 = C major)
  int _transpose = 0; // semitone shift derived from [_fifths]
  late String _profileId = widget.profile.id;
  final _scrollController = ScrollController();

  PracticeProfile get _profile => profileById(_profileId);

  @override
  void dispose() {
    _scrollController.dispose();
    ref.read(songPlayerProvider).stop();
    super.dispose();
  }

  void _switchProfile(String id) {
    if (id == _profileId) return;
    ref.read(songPlayerProvider).stop();
    setState(() {
      _profileId = id;
      _selected = null;
    });
  }

  /// Picks an exercise and reveals its preview (so it's obvious the tap worked
  /// even when the list is long — the preview sits below the tiles).
  void _select(PracticeExercise e) {
    setState(() => _selected = e);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  /// Maps a chosen key signature (circle-of-fifths) to a semitone shift, folded
  /// to the nearest octave so the exercise stays close to the captured range.
  void _setKey(int fifths) {
    final pc = (7 * fifths) % 12;
    var t = (pc + 12) % 12;
    if (t > 6) t -= 12;
    setState(() {
      _fifths = fifths;
      _transpose = t;
    });
  }

  ExerciseRunConfig get _config =>
      ref.read(exerciseRunConfigProvider(_profileId)).value ??
      const ExerciseRunConfig();

  void _saveConfig(ExerciseRunConfig config) =>
      ref.read(exerciseRunConfigProvider(_profileId).notifier).save(config);

  /// Whether the profile's single staff allows the treble/bass override
  /// (guitar renders tab, piano keeps its fixed grand staff).
  bool get _clefSelectable =>
      !_profile.voicing.isFretted && !_profile.voicing.isGrandStaff;

  SongScore _generate(PitchRange range, ExerciseRunConfig config) {
    var voicing = _profile.voicing;
    if (config.clef != null && _clefSelectable) {
      voicing = config.clef == StaffClef.bass
          ? voicing.withClef(sign: 'F', line: 4)
          : voicing.withClef(sign: 'G', line: 2);
    }
    return generateExercise(
      _selected!,
      range,
      voicing: voicing,
      config: config,
      bpm: _profile.bpm,
      transpose: _transpose,
      keyFifths: _fifths,
    );
  }

  Future<void> _togglePlay(SongScore score) async {
    final l10n = context.l10n;
    final player = ref.read(songPlayerProvider);
    final status = player.status.value;
    if (status == PlaybackStatus.playing || status == PlaybackStatus.loading) {
      await player.stop();
      return;
    }
    // The reference tone is a playback-only lead-in; notation, live practice
    // and save keep the plain score.
    final playScore = _config.referenceTone
        ? withLeadInTone(score, midi: firstMidiNote(score) ?? 60)
        : score;
    final schedule = buildPlaybackSchedule(playScore, tempoFactor: _tempoFactor);
    if (schedule.isEmpty) return;
    try {
      await player.play(schedule);
    } on PlaybackException catch (e) {
      _snack(e.reason == PlaybackException.noSoundfont
          ? l10n.playbackNoSoundfont
          : l10n.playbackError);
    }
  }

  void _practiceLive(SongScore score, String name) {
    context.push(
      '/practice/live',
      extra: LiveFeedbackArgs(
        score: score,
        partId: score.parts.isNotEmpty ? score.parts.first.id : null,
        fifths: _fifths,
        title: name,
      ),
    );
  }

  Future<void> _save(SongScore score, String name) async {
    final l10n = context.l10n;
    final score2 = SongScore(
      work: Work(title: name),
      global: score.global,
      parts: score.parts,
    );
    await ref
        .read(songRepositoryProvider)
        .importSongScore(score2, fallbackTitle: name);
    _snack(l10n.vocalSaved);
  }

  Future<void> _captureRange() async {
    await ref.read(songPlayerProvider).stop();
    if (!mounted) return;
    final byMidi = _profile.rangeCapture == RangeCapture.midiIn;
    final result = await showModalBottomSheet<PitchRange>(
      context: context,
      isScrollControlled: true,
      builder: (_) => byMidi
          ? const _MidiCaptureSheet()
          : _CaptureRangeSheet(bySinging: _profile.id == 'voice'),
    );
    if (result != null) {
      await ref.read(practiceRangeProvider(_profile.id).notifier).set(result);
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rangeAsync = ref.watch(practiceRangeProvider(_profile.id));
    final range = rangeAsync.value ?? PitchRange.defaultRange;
    final rangeCtl = ref.read(practiceRangeProvider(_profile.id).notifier);
    final config = ref.watch(exerciseRunConfigProvider(_profileId)).value ??
        const ExerciseRunConfig();
    final history =
        ref.watch(rangeHistoryProvider(_profileId)).value ?? const [];
    final score = _selected == null ? null : _generate(range, config);
    final selectedName =
        _selected == null ? '' : _exName(l10n, _selected!.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.exercisesTitle),
        actions: [
          PopupMenuButton<String>(
            initialValue: _profileId,
            onSelected: _switchProfile,
            itemBuilder: (context) => [
              for (final p in kPracticeProfiles)
                PopupMenuItem<String>(
                  value: p.id,
                  child: Text(_profileTitle(l10n, p.id)),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_profileTitle(l10n, _profile.id)),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        controller: _scrollController,
        padding: AppTokens.pagePadding,
        children: [
          _RangeCard(
            range: range,
            history: history,
            canCapture: _profile.rangeCapture == RangeCapture.micPitch ||
                _profile.rangeCapture == RangeCapture.midiIn,
            captureLabel: _profile.id == 'voice'
                ? l10n.vocalSingRange
                : l10n.vocalPlayRange,
            onLow: (d) => rangeCtl.setLow(range.lowMidi + d),
            onHigh: (d) => rangeCtl.setHigh(range.highMidi + d),
            onCapture: _captureRange,
          ),
          const SizedBox(height: AppTokens.space16),
          _SessionCard(
            config: config,
            showClef: _clefSelectable,
            onChanged: _saveConfig,
          ),
          const SizedBox(height: AppTokens.space16),
          _SectionHeader(title: l10n.exerciseSectionExercises),
          for (final e in _profile.exercises)
            _ExerciseTile(
              name: _exName(l10n, e.id),
              description: _exDesc(l10n, e.id),
              icon: _shapeIcon(e.shape),
              selected: _selected?.id == e.id,
              onTap: () => _select(e),
            ),
          const SizedBox(height: AppTokens.space16),
          if (score == null)
            Padding(
              padding: const EdgeInsets.all(AppTokens.space16),
              child: Text(
                l10n.vocalPickExercise,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    ),
              ),
            )
          else
            _PreviewCard(
              key: ValueKey('${_selected!.id}_${range.lowMidi}_'
                  '${range.highMidi}_${_transpose}_${config.hashCode}'),
              score: score,
              exerciseName: selectedName,
              lens: _profile.defaultLens,
              tempoFactor: _tempoFactor,
              fifths: _fifths,
              onKey: _setKey,
              playStatus: ref.watch(songPlayerProvider).status,
              onTempo: (v) => setState(() => _tempoFactor = v),
              onPlayStop: _togglePlay,
              onSave: _save,
            ),
        ],
      ),
      bottomNavigationBar: score == null
          ? null
          : _StartBar(
              playStatus: ref.watch(songPlayerProvider).status,
              onPlayStop: () => _togglePlay(score),
              onPracticeLive: () => _practiceLive(score, selectedName),
            ),
    );
  }
}

/// Sticky bottom bar shown once an exercise is selected, so practice can start
/// without scrolling down to the preview.
class _StartBar extends StatelessWidget {
  const _StartBar({
    required this.playStatus,
    required this.onPlayStop,
    required this.onPracticeLive,
  });

  final ValueListenable<PlaybackStatus> playStatus;
  final VoidCallback onPlayStop;
  final VoidCallback onPracticeLive;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Material(
      elevation: 8,
      color: theme.colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space16, vertical: AppTokens.space8),
          child: Row(
            children: [
              ValueListenableBuilder<PlaybackStatus>(
                valueListenable: playStatus,
                builder: (context, status, _) {
                  final busy = status == PlaybackStatus.playing ||
                      status == PlaybackStatus.loading;
                  return OutlinedButton.icon(
                    onPressed: onPlayStop,
                    icon: Icon(
                        busy ? Icons.stop_rounded : Icons.play_arrow_rounded),
                    label: Text(busy ? l10n.playbackStop : l10n.playbackPlay),
                  );
                },
              ),
              const SizedBox(width: AppTokens.space8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onPracticeLive,
                  icon: const Icon(LucideIcons.activity, size: 18),
                  label: Text(l10n.liveFeedbackPracticeButton),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── range card ───────────────────────────────────────────────────────────────

class _RangeCard extends StatelessWidget {
  const _RangeCard({
    required this.range,
    required this.history,
    required this.canCapture,
    required this.captureLabel,
    required this.onLow,
    required this.onHigh,
    required this.onCapture,
  });

  final PitchRange range;
  final List<RangeHistoryEntry> history;
  final bool canCapture;
  final String captureLabel;
  final ValueChanged<int> onLow; // delta in semitones
  final ValueChanged<int> onHigh;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.vocalRangeLabel, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppTokens.space12),
            Row(
              children: [
                Expanded(
                  child: _NoteStepper(
                    label: l10n.vocalRangeLow,
                    midi: range.lowMidi,
                    onDelta: onLow,
                  ),
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: _NoteStepper(
                    label: l10n.vocalRangeHigh,
                    midi: range.highMidi,
                    onDelta: onHigh,
                  ),
                ),
              ],
            ),
            if (canCapture) ...[
              const SizedBox(height: AppTokens.space12),
              OutlinedButton.icon(
                onPressed: onCapture,
                icon: const Icon(LucideIcons.mic),
                label: Text(captureLabel),
              ),
            ],
            if (_distinctDays(history) >= 2) ...[
              const SizedBox(height: AppTokens.space12),
              _RangeHistoryStrip(history: history),
            ],
          ],
        ),
      ),
    );
  }

  static int _distinctDays(List<RangeHistoryEntry> entries) => {
        for (final e in entries) (e.date.year, e.date.month, e.date.day),
      }.length;
}

/// Tiny low/high-over-time sparkline showing how the stored range has grown.
class _RangeHistoryStrip extends StatelessWidget {
  const _RangeHistoryStrip({required this.history});

  final List<RangeHistoryEntry> history;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final first = history.first;
    final since = MaterialLocalizations.of(context)
        .formatShortDate(first.date);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 40,
          child: CustomPaint(
            size: Size.infinite,
            painter: _RangeHistoryPainter(
              history: history,
              lowColor: theme.colorScheme.tertiary,
              highColor: theme.colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(height: AppTokens.space4),
        Text(
          l10n.rangeHistorySince(
              since, noteName(first.lowMidi), noteName(first.highMidi)),
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.outline),
        ),
      ],
    );
  }
}

class _RangeHistoryPainter extends CustomPainter {
  const _RangeHistoryPainter({
    required this.history,
    required this.lowColor,
    required this.highColor,
  });

  final List<RangeHistoryEntry> history;
  final Color lowColor;
  final Color highColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (history.length < 2) return;
    var min = history.first.lowMidi;
    var max = history.first.highMidi;
    for (final e in history) {
      if (e.lowMidi < min) min = e.lowMidi;
      if (e.highMidi > max) max = e.highMidi;
    }
    final span = (max - min).clamp(1, 127);
    double x(int i) => i / (history.length - 1) * size.width;
    double y(int midi) => size.height - (midi - min) / span * size.height;

    void polyline(int Function(RangeHistoryEntry) value, Color color) {
      final path = Path()..moveTo(x(0), y(value(history.first)));
      for (var i = 1; i < history.length; i++) {
        path.lineTo(x(i), y(value(history[i])));
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }

    polyline((e) => e.lowMidi, lowColor);
    polyline((e) => e.highMidi, highColor);
  }

  @override
  bool shouldRepaint(_RangeHistoryPainter old) =>
      old.history != history ||
      old.lowColor != lowColor ||
      old.highColor != highColor;
}

// ── session settings ─────────────────────────────────────────────────────────

/// Everything that shapes generation for the whole session: Üben/Entwickeln,
/// sweep direction/order, clef override, reference tone and breathing pauses.
class _SessionCard extends StatelessWidget {
  const _SessionCard({
    required this.config,
    required this.showClef,
    required this.onChanged,
  });

  final ExerciseRunConfig config;
  final bool showClef;
  final ValueChanged<ExerciseRunConfig> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final develop = config.mode == PracticeMode.develop;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.exerciseSessionTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppTokens.space12),
            Row(
              children: [
                SegmentedButton<PracticeMode>(
                  segments: [
                    ButtonSegment(
                      value: PracticeMode.train,
                      label: Text(l10n.exerciseModeTrain),
                    ),
                    ButtonSegment(
                      value: PracticeMode.develop,
                      label: Text(l10n.exerciseModeDevelop),
                    ),
                  ],
                  selected: {config.mode},
                  onSelectionChanged: (s) =>
                      onChanged(config.copyWith(mode: s.first)),
                ),
                if (develop) ...[
                  const SizedBox(width: AppTokens.space8),
                  SegmentedButton<int>(
                    segments: [
                      for (final n in const [1, 2])
                        ButtonSegment(
                          value: n,
                          label: Text(l10n.exerciseDevelopAmount(n)),
                        ),
                    ],
                    selected: {config.developSemitones},
                    onSelectionChanged: (s) =>
                        onChanged(config.copyWith(developSemitones: s.first)),
                  ),
                ],
              ],
            ),
            if (develop)
              Padding(
                padding: const EdgeInsets.only(top: AppTokens.space4),
                child: Text(
                  l10n.exerciseModeDevelopHint(config.developSemitones),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
              ),
            const SizedBox(height: AppTokens.space8),
            SegmentedButton<SweepDirection>(
              segments: [
                ButtonSegment(
                  value: SweepDirection.up,
                  icon: const Icon(LucideIcons.arrowUp, size: 16),
                  label: Text(l10n.exerciseDirectionUp),
                ),
                ButtonSegment(
                  value: SweepDirection.down,
                  icon: const Icon(LucideIcons.arrowDown, size: 16),
                  label: Text(l10n.exerciseDirectionDown),
                ),
                ButtonSegment(
                  value: SweepDirection.both,
                  icon: const Icon(LucideIcons.arrowUpDown, size: 16),
                  label: Text(l10n.exerciseDirectionBoth),
                ),
              ],
              selected: {config.direction},
              onSelectionChanged: (s) =>
                  onChanged(config.copyWith(direction: s.first)),
            ),
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (config.direction == SweepDirection.both)
                  SegmentedButton<SweepOrder>(
                    segments: [
                      ButtonSegment(
                        value: SweepOrder.upFirst,
                        label: Text(l10n.exerciseOrderUpFirst),
                      ),
                      ButtonSegment(
                        value: SweepOrder.downFirst,
                        label: Text(l10n.exerciseOrderDownFirst),
                      ),
                    ],
                    selected: {config.order},
                    onSelectionChanged: (s) =>
                        onChanged(config.copyWith(order: s.first)),
                  ),
                if (showClef)
                  SegmentedButton<StaffClef>(
                    segments: [
                      ButtonSegment(
                        value: StaffClef.treble,
                        label: Text(l10n.liveFeedbackClefTreble),
                      ),
                      ButtonSegment(
                        value: StaffClef.bass,
                        label: Text(l10n.liveFeedbackClefBass),
                      ),
                    ],
                    selected: {config.clef ?? StaffClef.treble},
                    onSelectionChanged: (s) =>
                        onChanged(config.copyWith(clef: s.first)),
                  ),
                FilterChip(
                  avatar: config.referenceTone
                      ? null
                      : const Icon(LucideIcons.music2, size: 16),
                  label: Text(l10n.exerciseReferenceTone),
                  selected: config.referenceTone,
                  onSelected: (v) =>
                      onChanged(config.copyWith(referenceTone: v)),
                ),
                PopupMenuButton<int>(
                  tooltip: l10n.exercisePauseOff,
                  initialValue: config.pauseMeasures,
                  onSelected: (v) =>
                      onChanged(config.copyWith(pauseMeasures: v)),
                  itemBuilder: (context) => [
                    for (final n in const [0, 1, 2])
                      PopupMenuItem<int>(
                        value: n,
                        child: Text(n == 0
                            ? l10n.exercisePauseOff
                            : l10n.exercisePauseMeasures(n)),
                      ),
                  ],
                  child: Chip(
                    avatar: const Icon(LucideIcons.pause, size: 16),
                    label: Text(config.pauseMeasures == 0
                        ? l10n.exercisePauseOff
                        : l10n.exercisePauseMeasures(config.pauseMeasures)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteStepper extends StatelessWidget {
  const _NoteStepper({
    required this.label,
    required this.midi,
    required this.onDelta,
  });

  final String label;
  final int midi;
  final ValueChanged<int> onDelta;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(label, style: theme.textTheme.labelMedium),
        const SizedBox(height: AppTokens.space4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: () => onDelta(-1),
              icon: const Icon(Icons.remove_circle_outline),
            ),
            SizedBox(
              width: 52,
              child: Text(
                noteName(midi),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
            ),
            IconButton(
              onPressed: () => onDelta(1),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
      ],
    );
  }
}

// ── exercise list ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space8),
      child: Text(title, style: theme.textTheme.titleMedium),
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  const _ExerciseTile({
    required this.name,
    required this.description,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String description;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    return Card(
      margin: const EdgeInsets.only(bottom: AppTokens.space8),
      color: selected ? color.withValues(alpha: 0.12) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusM),
        side: selected ? BorderSide(color: color, width: 1.5) : BorderSide.none,
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.16),
          foregroundColor: color,
          child: Icon(icon),
        ),
        title: Text(name),
        subtitle: Text(description),
        trailing: selected ? Icon(Icons.check_circle, color: color) : null,
        onTap: onTap,
      ),
    );
  }
}

// ── preview + playback ───────────────────────────────────────────────────────

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    super.key,
    required this.score,
    required this.exerciseName,
    required this.lens,
    required this.tempoFactor,
    required this.fifths,
    required this.onKey,
    required this.playStatus,
    required this.onTempo,
    required this.onPlayStop,
    required this.onSave,
  });

  final SongScore score;
  final String exerciseName;
  final NotationLens lens;
  final double tempoFactor;
  final int fifths;
  final ValueChanged<int> onKey;
  final ValueListenable<PlaybackStatus> playStatus;
  final ValueChanged<double> onTempo;
  final Future<void> Function(SongScore) onPlayStop;
  final Future<void> Function(SongScore, String) onSave;

  static const List<double> _tempoSteps = [0.5, 0.75, 1.0, 1.25, 1.5];

  Widget _preview(BuildContext context) {
    final l10n = context.l10n;
    if (lens == NotationLens.tab) {
      final raw = songScorePartToTab(score, score.parts.first.id);
      final tab = (raw ?? '')
          .split('\n')
          .where((l) => !l.trimLeft().startsWith('{'))
          .join('\n')
          .trim();
      if (tab.isEmpty) return Center(child: Text(l10n.notationNoTab));
      return SingleChildScrollView(
        padding: const EdgeInsets.all(AppTokens.space8),
        child: SelectableText(
          tab,
          style: const TextStyle(fontFamily: 'monospace', height: 1.4),
        ),
      );
    }
    if (!verovioViewSupported) {
      return Center(child: Text(l10n.notationUnsupported));
    }
    return VerovioView(musicXml: songScoreToMusicXml(score));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final span = scoreMidiSpan(score);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (span != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space8),
                child: Text(
                  l10n.vocalReaches(noteName(span.low), noteName(span.high)),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.radiusS),
              child: SizedBox(
                height: 220,
                child: _preview(context),
              ),
            ),
            const SizedBox(height: AppTokens.space12),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ValueListenableBuilder<PlaybackStatus>(
                  valueListenable: playStatus,
                  builder: (context, status, _) {
                    final busy = status == PlaybackStatus.playing ||
                        status == PlaybackStatus.loading;
                    return FilledButton.icon(
                      onPressed: () => onPlayStop(score),
                      icon: status == PlaybackStatus.loading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : Icon(busy
                              ? Icons.stop_rounded
                              : Icons.play_arrow_rounded),
                      label: Text(busy ? l10n.playbackStop : l10n.playbackPlay),
                    );
                  },
                ),
                PopupMenuButton<double>(
                  tooltip: l10n.playbackTempo,
                  initialValue: tempoFactor,
                  onSelected: onTempo,
                  itemBuilder: (context) => [
                    for (final f in _tempoSteps)
                      PopupMenuItem<double>(
                        value: f,
                        child: Text(l10n.playbackTempoValue((f * 100).round())),
                      ),
                  ],
                  child: Chip(
                    avatar: const Icon(Icons.speed_outlined, size: 16),
                    label: Text(
                        l10n.playbackTempoValue((tempoFactor * 100).round())),
                  ),
                ),
                PopupMenuButton<int>(
                  tooltip: l10n.liveFeedbackKey,
                  initialValue: fifths,
                  onSelected: onKey,
                  itemBuilder: (context) => [
                    for (var f = -7; f <= 7; f++)
                      PopupMenuItem<int>(
                        value: f,
                        child: Text(
                            '${keyTonicName(f)} ${l10n.liveFeedbackKeyMajor}'),
                      ),
                  ],
                  child: Chip(
                    avatar: const Icon(LucideIcons.music, size: 16),
                    label: Text(
                        '${keyTonicName(fifths)} ${l10n.liveFeedbackKeyMajor}'),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => onSave(score, exerciseName),
                  icon: const Icon(Icons.library_add_outlined),
                  label: Text(l10n.vocalSaveAsSong),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── sing-your-range sheet ────────────────────────────────────────────────────

class _CaptureRangeSheet extends ConsumerStatefulWidget {
  const _CaptureRangeSheet({required this.bySinging});

  final bool bySinging;

  @override
  ConsumerState<_CaptureRangeSheet> createState() => _CaptureRangeSheetState();
}

class _CaptureRangeSheetState extends ConsumerState<_CaptureRangeSheet> {
  static const _minMidi = 35; // B1
  static const _maxMidi = 84; // C6
  static const _holdDuration = Duration(milliseconds: 900);

  final _tracker = MicPitchTracker();

  // Which end we're currently singing toward (null = both captured, idle).
  _RangeEnd? _capturing = _RangeEnd.low;
  int? _low;
  int? _high;
  double? _currentMidi; // live readout
  bool _micDenied = false;

  double? _candidate; // pitch we're holding toward a lock
  DateTime? _stableSince;
  double _holdProgress = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _tracker.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final granted =
        await ref.read(permissionServiceProvider).ensureMicrophone();
    if (!granted) {
      if (mounted) setState(() => _micDenied = true);
      return;
    }
    await _tracker.start(_onPitch);
  }

  void _onPitch(MicPitch pitch) {
    if (!mounted) return;
    if (!pitch.voiced) {
      setState(() {
        _currentMidi = null;
        _candidate = null;
        _stableSince = null;
        _holdProgress = 0;
      });
      return;
    }
    final midi = 69 + 12 * (math.log(pitch.hz / 440.0) / math.ln2);
    if (midi < _minMidi || midi > _maxMidi) return;
    final now = DateTime.now();
    setState(() {
      _currentMidi = midi;
      // When both ends are locked we keep showing the readout but don't
      // auto-lock — the user re-arms a specific end by tapping its chip.
      if (_capturing == null) {
        _candidate = null;
        _stableSince = null;
        _holdProgress = 0;
        return;
      }
      if (_candidate == null || (midi - _candidate!).abs() > 0.7) {
        _candidate = midi;
        _stableSince = now;
        _holdProgress = 0;
      } else {
        final held = now.difference(_stableSince!);
        _holdProgress =
            (held.inMilliseconds / _holdDuration.inMilliseconds).clamp(0.0, 1.0);
        if (held >= _holdDuration) _lock(midi.round());
      }
    });
  }

  void _lock(int midi) {
    _candidate = null;
    _stableSince = null;
    _holdProgress = 0;
    if (_capturing == _RangeEnd.low) {
      _low = midi;
    } else if (_capturing == _RangeEnd.high) {
      _high = midi;
    }
    // First pass captures the other end next; re-singing a single end goes idle.
    if (_low == null) {
      _capturing = _RangeEnd.low;
    } else if (_high == null) {
      _capturing = _RangeEnd.high;
    } else {
      _capturing = null;
    }
  }

  void _lockNow() {
    final m = _currentMidi;
    if (m != null && _capturing != null) setState(() => _lock(m.round()));
  }

  /// Re-arms one end for a fresh take, keeping the other as captured.
  void _recapture(_RangeEnd end) => setState(() {
        _capturing = end;
        _candidate = null;
        _stableSince = null;
        _holdProgress = 0;
      });

  void _redo() => setState(() {
        _low = null;
        _high = null;
        _capturing = _RangeEnd.low;
        _candidate = null;
        _stableSince = null;
        _holdProgress = 0;
      });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final bothSet = _low != null && _high != null;
    final instruction = _micDenied
        ? l10n.vocalMicDenied
        : switch (_capturing) {
            _RangeEnd.low => l10n.rangeCaptureLow,
            _RangeEnd.high => l10n.rangeCaptureHigh,
            null => l10n.rangeCaptureDone,
          };

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppTokens.space24,
        AppTokens.space24,
        AppTokens.space24,
        AppTokens.space24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.vocalSingRange, style: theme.textTheme.titleLarge),
          const SizedBox(height: AppTokens.space8),
          Text(instruction, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppTokens.space24),
          if (!_micDenied) ...[
            Center(
              child: Text(
                _currentMidi == null ? '—' : noteName(_currentMidi!.round()),
                style: theme.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: _holdProgress > 0
                      ? theme.colorScheme.primary
                      : theme.textTheme.displaySmall?.color,
                ),
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            // Hold-to-lock progress.
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.radiusPill),
              child: LinearProgressIndicator(
                value: _capturing == null ? 1 : _holdProgress,
                minHeight: 6,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: AppTokens.space12),
            // Tap a chip to re-sing just that end without resetting the other.
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _CapturedChip(
                  label: l10n.vocalRangeLow,
                  midi: _low,
                  active: _capturing == _RangeEnd.low,
                  onTap: () => _recapture(_RangeEnd.low),
                ),
                _CapturedChip(
                  label: l10n.vocalRangeHigh,
                  midi: _high,
                  active: _capturing == _RangeEnd.high,
                  onTap: () => _recapture(_RangeEnd.high),
                ),
              ],
            ),
            if (_capturing != null) ...[
              const SizedBox(height: AppTokens.space12),
              OutlinedButton.icon(
                onPressed: _currentMidi == null ? null : _lockNow,
                icon: const Icon(LucideIcons.check, size: 18),
                label: Text(_capturing == _RangeEnd.high
                    ? l10n.rangeCaptureLockHigh
                    : l10n.rangeCaptureLockLow),
              ),
            ],
          ],
          const SizedBox(height: AppTokens.space24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: bothSet ? _redo : () => Navigator.pop(context),
                  child:
                      Text(bothSet ? l10n.rangeCaptureRedo : l10n.songCancel),
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: FilledButton(
                  onPressed: bothSet
                      ? () => Navigator.pop(
                            context,
                            PitchRange(
                              lowMidi: math.min(_low!, _high!),
                              highMidi: math.max(_low!, _high!),
                            ),
                          )
                      : null,
                  child: Text(l10n.vocalSingUse),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Which end of the vocal range a capture take is aimed at.
enum _RangeEnd { low, high }

class _CapturedChip extends StatelessWidget {
  const _CapturedChip({
    required this.label,
    required this.midi,
    this.active = false,
    this.onTap,
  });

  final String label;
  final int? midi;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusM),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space16, vertical: AppTokens.space8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTokens.radiusM),
          border: Border.all(
            color: active ? theme.colorScheme.primary : Colors.transparent,
            width: 1.5,
          ),
          color: active
              ? theme.colorScheme.primary.withValues(alpha: 0.10)
              : null,
        ),
        child: Column(
          children: [
            Text(label, style: theme.textTheme.labelMedium),
            const SizedBox(height: AppTokens.space4),
            Text(
              midi == null ? '—' : noteName(midi!),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: midi == null
                    ? theme.colorScheme.outline
                    : theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── play-in-your-range sheet (MIDI instruments) ──────────────────────────────

class _MidiCaptureSheet extends ConsumerStatefulWidget {
  const _MidiCaptureSheet();

  @override
  ConsumerState<_MidiCaptureSheet> createState() => _MidiCaptureSheetState();
}

class _MidiCaptureSheetState extends ConsumerState<_MidiCaptureSheet> {
  final _midi = MidiCommand();
  StreamSubscription<MidiPacket>? _sub;
  final _connected = <MidiDevice>[];
  int? _low;
  int? _high;
  int? _current;
  bool _noDevice = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _sub?.cancel();
    for (final d in _connected) {
      _midi.disconnectDevice(d);
    }
    _midi.teardown();
    super.dispose();
  }

  Future<void> _start() async {
    final devices = await _midi.devices ?? [];
    for (final d in devices) {
      try {
        await _midi.connectToDevice(d);
        _connected.add(d);
      } catch (_) {/* skip unconnectable device */}
    }
    if (_connected.isEmpty && mounted) setState(() => _noDevice = true);
    _sub = _midi.onMidiDataReceived?.listen(_onData);
  }

  void _onData(MidiPacket packet) {
    final data = packet.data;
    if (data.length < 3) return;
    final isNoteOn = (data[0] & 0xF0) == 0x90 && data[2] > 0;
    if (!isNoteOn) return;
    final note = data[1];
    if (note < 12 || note > 108) return; // ignore out-of-band
    setState(() {
      _current = note;
      _low = (_low == null || note < _low!) ? note : _low;
      _high = (_high == null || note > _high!) ? note : _high;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppTokens.space24,
        AppTokens.space24,
        AppTokens.space24,
        AppTokens.space24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.vocalPlayRange, style: theme.textTheme.titleLarge),
          const SizedBox(height: AppTokens.space8),
          Text(
            _noDevice ? l10n.vocalMidiNoDevice : l10n.vocalPlayHint,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppTokens.space24),
          if (!_noDevice) ...[
            Center(
              child: Text(
                _current == null ? '—' : noteName(_current!),
                style: theme.textTheme.displaySmall,
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            Center(
              child: Text(
                (_low == null || _high == null)
                    ? l10n.vocalSingNothing
                    : l10n.vocalSingCaptured(noteName(_low!), noteName(_high!)),
                style: theme.textTheme.titleMedium
                    ?.copyWith(color: theme.colorScheme.primary),
              ),
            ),
          ],
          const SizedBox(height: AppTokens.space24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.songCancel),
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: FilledButton(
                  onPressed: (_low != null && _high != null)
                      ? () => Navigator.pop(
                          context, PitchRange(lowMidi: _low!, highMidi: _high!))
                      : null,
                  child: Text(l10n.vocalSingUse),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── id → l10n + icon mapping ─────────────────────────────────────────────────

String _profileTitle(AppLocalizations l10n, String id) => switch (id) {
      'voice' => l10n.profileVoice,
      'flute' => l10n.profileFlute,
      'guitar' => l10n.profileGuitar,
      'piano' => l10n.profilePiano,
      _ => l10n.exercisesTitle,
    };

String _exName(AppLocalizations l10n, String id) => switch (id) {
      'five_note' => l10n.vocalExFiveNoteName,
      'major_arpeggio' => l10n.vocalExMajorArpeggioName,
      'octave_scale' => l10n.vocalExOctaveScaleName,
      'agility_run' => l10n.vocalExAgilityRunName,
      'sustain' => l10n.vocalExSustainName,
      'octave_leap' => l10n.vocalExOctaveLeapName,
      'siren_octave' => l10n.vocalExSirenOctaveName,
      'scale_5' => l10n.exScale5Name,
      'scale_8' => l10n.exScale8Name,
      'arpeggio' => l10n.exArpeggioName,
      'agility' => l10n.exAgilityName,
      'octave' => l10n.exOctaveName,
      'scale_3' => l10n.exScale3Name,
      _ => id,
    };

String _exDesc(AppLocalizations l10n, String id) => switch (id) {
      'five_note' => l10n.vocalExFiveNoteDesc,
      'major_arpeggio' => l10n.vocalExMajorArpeggioDesc,
      'octave_scale' => l10n.vocalExOctaveScaleDesc,
      'agility_run' => l10n.vocalExAgilityRunDesc,
      'sustain' => l10n.vocalExSustainDesc,
      'octave_leap' => l10n.vocalExOctaveLeapDesc,
      'siren_octave' => l10n.vocalExSirenOctaveDesc,
      'scale_5' => l10n.exScale5Desc,
      'scale_8' => l10n.exScale8Desc,
      'arpeggio' => l10n.exArpeggioDesc,
      'agility' => l10n.exAgilityDesc,
      'octave' => l10n.exOctaveDesc,
      'scale_3' => l10n.exScale3Desc,
      _ => '',
    };

IconData _shapeIcon(ExerciseShape shape) => switch (shape) {
      ExerciseShape.scale => Icons.stairs_outlined,
      ExerciseShape.arpeggio => Icons.graphic_eq,
      ExerciseShape.sustain => Icons.timelapse_outlined,
      ExerciseShape.agility => Icons.bolt_outlined,
      ExerciseShape.leap => Icons.swap_vert,
    };
