import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/pitch_listener.dart';
import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/music/pitch.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/features/practice/data/intonation_trainer.dart';
import 'package:songsetcentral/features/practice/widgets/note_picker.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Live intonation trainer (Phase 5): the user picks a target note, sings or
/// plays it, and gets live feedback on how far off they are plus a rolling
/// "hold steady" accuracy score. The scoring maths lives in the pure `data/intonation_trainer.dart`.
class IntonationTrainerScreen extends ConsumerStatefulWidget {
  const IntonationTrainerScreen({super.key});

  @override
  ConsumerState<IntonationTrainerScreen> createState() =>
      _IntonationTrainerScreenState();
}

class _IntonationTrainerScreenState
    extends ConsumerState<IntonationTrainerScreen> {
  static const _minMidi = 36; // C2
  static const _maxMidi = 84; // C6
  static const _holdWindow = 96; // rolling cents samples (~a few seconds)

  late final _listener = ref.read(pitchListenerProvider)();

  int _targetMidi = 69; // A4
  PitchReading? _reading;
  double? _centsToTarget;
  final Queue<double> _hold = Queue<double>();
  bool _micDenied = false;
  late final SongPlayer _player = ref.read(songPlayerProvider);
  bool _sounded = false;
  DateTime _deafUntil = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastPitchAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _player;
    _listener; // also needed when leaving without the microphone
    _start();
  }

  @override
  void dispose() {
    if (_sounded) _player.stop();
    _listener.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final granted =
        await ref.read(permissionServiceProvider).ensureMicrophone();
    if (!mounted) return;
    if (!granted) return setState(() => _micDenied = true);
    await _listener.start(_onHeard);
  }

  void _onHeard(Heard heard) {
    if (!mounted) return;
    final midi =
        DateTime.now().isBefore(_deafUntil) ? null : heard.midi;
    if (midi == null) {
      if (_reading != null &&
          DateTime.now().difference(_lastPitchAt).inMilliseconds > 900) {
        setState(() {
          _reading = null;
          _centsToTarget = null;
        });
      }
      return;
    }
    _lastPitchAt = DateTime.now();
    final hz = hzOfMidi(midi);
    final cents = centsToTarget(hz, _targetMidi);
    if (cents != null && isAttemptAtTarget(hz, _targetMidi)) {
      _hold.addLast(cents);
      while (_hold.length > _holdWindow) {
        _hold.removeFirst();
      }
    }
    setState(() {
      _reading = pitchFromFrequency(hz);
      _centsToTarget = cents;
    });
  }

  void _stepTarget(int delta) => _choose(_targetMidi + delta);

  void _choose(int midi) {
    setState(() {
      _targetMidi = midi.clamp(_minMidi, _maxMidi);
      _hold.clear();
      _centsToTarget = null;
    });
  }

  /// Lets the note sound; meanwhile the microphone hears it and not the voice.
  Future<void> _hear() async {
    const length = 1.2;
    _deafUntil = DateTime.now().add(const Duration(milliseconds: 1700));
    _sounded = true;
    try {
      await _player.play(PlaybackSchedule(
        notes: [
          ScheduledNote(
            startSeconds: 0,
            durationSeconds: length,
            channel: 0,
            program: 0,
            key: _targetMidi,
            velocity: 90,
          ),
        ],
        totalSeconds: length,
        channelPrograms: const {0: 0},
      ));
    } on PlaybackException {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.playbackError)));
    }
  }

  void _resetHold() => setState(_hold.clear);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.intonationTitle),
        actions: [
          IconButton(
            onPressed: _hold.isEmpty ? null : _resetHold,
            icon: const Icon(LucideIcons.rotateCcw),
            tooltip: l10n.intonationReset,
          ),
        ],
      ),
      body: _micDenied
          ? Center(child: _denied(context))
          : SingleChildScrollView(
              padding: AppTokens.pagePadding,
              child: Column(
                children: [
                  _targetSelector(context),
                  const SizedBox(height: AppTokens.space24),
                  _meter(context),
                  const SizedBox(height: AppTokens.space24),
                  _holdCard(context),
                ],
              ),
            ),
    );
  }

  Widget _denied(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(LucideIcons.micOff, size: 48),
        const SizedBox(height: AppTokens.space12),
        Text(l10n.intonationMicDenied, textAlign: TextAlign.center),
        const SizedBox(height: AppTokens.space16),
        FilledButton(
          onPressed: () => ref.read(permissionServiceProvider).openSettings(),
          child: Text(l10n.tunerOpenSettings),
        ),
      ],
    );
  }

  Widget _targetSelector(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final label = pitchFromFrequency(frequencyForMidi(_targetMidi))?.label ?? '–';
    return GlassCard(
      child: Column(children: [
       Row(
        children: [
          IconButton.filledTonal(
            tooltip: context.l10n.a11yDecrease,
            onPressed:
                _targetMidi > _minMidi ? () => _stepTarget(-1) : null,
            icon: const Icon(LucideIcons.minus),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  l10n.intonationTarget,
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: context.palette.muted),
                ),
                Text(
                  label,
                  style: theme.textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                NoteOnStaff(
                  midi: _targetMidi,
                  min: _minMidi,
                  max: _maxMidi,
                  onChanged: _choose,
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: context.l10n.a11yIncrease,
            onPressed:
                _targetMidi < _maxMidi ? () => _stepTarget(1) : null,
            icon: const Icon(LucideIcons.plus),
          ),
        ],
       ),
       const SizedBox(height: AppTokens.space12),
       NoteKeyboard(
         midi: _targetMidi,
         min: _minMidi,
         max: _maxMidi,
         onChanged: _choose,
       ),
       const SizedBox(height: AppTokens.space8),
       TextButton.icon(
         onPressed: _hear,
         icon: const Icon(LucideIcons.volume2, size: 18),
         label: Text(l10n.singHear),
       ),
      ]),
    );
  }

  Widget _meter(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final cents = _centsToTarget;
    final reading = _reading;
    final grade = cents == null ? null : gradeCents(cents);
    final color = _gradeColor(theme, grade);

    final String hint;
    if (reading == null || cents == null) {
      hint = l10n.intonationListening;
    } else if (grade == IntonationGrade.inTune) {
      hint = l10n.intonationInTune;
    } else if (cents < 0) {
      hint = l10n.intonationSingHigher;
    } else {
      hint = l10n.intonationSingLower;
    }

    return Column(
      children: [
        Text(
          reading?.label ?? '–',
          style: theme.textTheme.displayLarge?.copyWith(
            fontSize: 72,
            fontWeight: FontWeight.w800,
            color: reading == null ? context.palette.muted : color,
          ),
        ),
        const SizedBox(height: AppTokens.space8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (reading != null && cents != null && grade != IntonationGrade.inTune)
              Icon(
                cents < 0 ? LucideIcons.arrowUp : LucideIcons.arrowDown,
                color: color,
                size: 20,
              ),
            if (reading != null && grade == IntonationGrade.inTune)
              Icon(LucideIcons.check, color: color, size: 20),
            const SizedBox(width: AppTokens.space4),
            Flexible(
              child: Text(
                hint,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space24),
        _CentsGauge(cents: cents, color: color),
        const SizedBox(height: AppTokens.space12),
        Text(
          cents == null
              ? l10n.tunerNoSignal
              : '${cents >= 0 ? '+' : ''}${cents.toStringAsFixed(0)}¢',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: context.palette.muted),
        ),
      ],
    );
  }

  Widget _holdCard(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final score = intonationScore(_hold);
    final ratio = inTuneRatio(_hold);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.intonationHoldScore,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            l10n.intonationHoldHint,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: context.palette.muted),
          ),
          const SizedBox(height: AppTokens.space16),
          Row(
            children: [
              Expanded(
                child: _StatLine(
                  label: l10n.intonationAccuracy,
                  value: score == null ? '–' : '${score.round()}',
                  progress: score == null ? null : score / 100,
                ),
              ),
              const SizedBox(width: AppTokens.space16),
              Expanded(
                child: _StatLine(
                  label: l10n.intonationInTuneRatio,
                  value: ratio == null ? '–' : '${(ratio * 100).round()}%',
                  progress: ratio,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _gradeColor(ThemeData theme, IntonationGrade? grade) {
    switch (grade) {
      case IntonationGrade.inTune:
        return context.palette.success;
      case IntonationGrade.slightlyFlat:
      case IntonationGrade.slightlySharp:
        return theme.colorScheme.primary;
      case IntonationGrade.flat:
      case IntonationGrade.sharp:
        return theme.colorScheme.error;
      case null:
        return context.palette.muted;
    }
  }
}

class _StatLine extends StatelessWidget {
  const _StatLine({
    required this.label,
    required this.value,
    required this.progress,
  });

  final String label;
  final String value;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
        const SizedBox(height: AppTokens.space8),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppTokens.radiusPill),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: context.palette.border,
          ),
        ),
      ],
    );
  }
}

/// A horizontal ±50-cent needle gauge with a centred in-tune tick.
class _CentsGauge extends StatelessWidget {
  const _CentsGauge({required this.cents, required this.color});

  final double? cents;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final position = ((cents ?? 0) / 50).clamp(-1.0, 1.0);

    return SizedBox(
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: context.palette.border,
              borderRadius: BorderRadius.circular(AppTokens.radiusPill),
            ),
          ),
          Container(
            width: 2,
            height: 24,
            color: context.palette.success.withValues(alpha: 0.6),
          ),
          if (cents != null)
            Align(
              alignment: Alignment(position, 0),
              child: Container(
                width: 6,
                height: 40,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
