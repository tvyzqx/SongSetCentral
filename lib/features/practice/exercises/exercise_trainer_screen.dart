import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart';
import 'package:songsetcentral/features/practice/core/practice_exercise.dart';
import 'package:songsetcentral/features/practice/core/practice_profile.dart';
import 'package:songsetcentral/features/practice/core/practice_range_provider.dart';
import 'package:songsetcentral/features/practice/widgets/capture_range_sheet.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The practice exercises for one [PracticeProfile] and the range they follow.
/// The range is set with steppers or — when the profile captures by ear — by
/// singing. An exercise opens on its own page (`exercise_screen.dart`).
class ExerciseTrainerScreen extends ConsumerStatefulWidget {
  const ExerciseTrainerScreen({super.key, required this.profile});

  final PracticeProfile profile;

  @override
  ConsumerState<ExerciseTrainerScreen> createState() =>
      _ExerciseTrainerScreenState();
}

class _ExerciseTrainerScreenState extends ConsumerState<ExerciseTrainerScreen> {
  late String _profileId = widget.profile.id;

  PracticeProfile get _profile => profileById(_profileId);

  void _switchProfile(String id) {
    if (id == _profileId) return;
    setState(() => _profileId = id);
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
          : CaptureRangeSheet(bySinging: _profile.id == 'voice'),
    );
    if (result != null) {
      await ref.read(practiceRangeProvider(_profile.id).notifier).set(result);
    }
  }

  void _open(PracticeExercise e) =>
      context.push('/practice/vocal/${_profile.id}/${e.id}');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rangeAsync = ref.watch(practiceRangeProvider(_profile.id));
    final range = rangeAsync.value ?? PitchRange.defaultRange;
    final rangeCtl = ref.read(practiceRangeProvider(_profile.id).notifier);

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
        padding: AppTokens.pagePadding,
        children: [
          _RangeCard(
            range: range,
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
          StudioRow(
            icon: LucideIcons.lightbulb,
            title: l10n.learnTitle,
            subtitle: l10n.learnExercises,
            chevron: true,
            onTap: () => context.push('/practice/learn/area/${_profile.id}'),
          ),
          const SizedBox(height: AppTokens.space16),
          _SectionHeader(title: l10n.vocalSectionNormal),
          for (final e in _profile.normalExercises)
            _ExerciseTile(
              name: exerciseName(l10n, e.id),
              description: exerciseDescription(l10n, e.id),
              icon: _shapeIcon(e.shape),
              onTap: () => _open(e),
            ),
          const SizedBox(height: AppTokens.space16),
          _SectionHeader(
              title: l10n.vocalSectionRange, hint: l10n.vocalSectionRangeHint),
          for (final e in _profile.rangeBuilders)
            _ExerciseTile(
              name: exerciseName(l10n, e.id),
              description: exerciseDescription(l10n, e.id),
              icon: _shapeIcon(e.shape),
              accent: true,
              onTap: () => _open(e),
            ),
        ],
      ),
    );
  }
}

// ── range card ───────────────────────────────────────────────────────────────

class _RangeCard extends StatelessWidget {
  const _RangeCard({
    required this.range,
    required this.canCapture,
    required this.captureLabel,
    required this.onLow,
    required this.onHigh,
    required this.onCapture,
  });

  final PitchRange range;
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
            Wrap(
              alignment: WrapAlignment.spaceEvenly,
              runSpacing: AppTokens.space8,
              children: [
                _NoteStepper(
                  label: l10n.vocalRangeLow,
                  midi: range.lowMidi,
                  onDelta: onLow,
                ),
                _NoteStepper(
                  label: l10n.vocalRangeHigh,
                  midi: range.highMidi,
                  onDelta: onHigh,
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
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: '$label: ${context.l10n.a11yDecrease}',
              onPressed: () => onDelta(-1),
              icon: const Icon(Icons.remove_circle_outline),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 52),
              child: Text(
                noteName(midi),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: '$label: ${context.l10n.a11yIncrease}',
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
  const _SectionHeader({required this.title, this.hint});
  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(top: AppTokens.space4),
              child: Text(hint!,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline)),
            ),
        ],
      ),
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  const _ExerciseTile({
    required this.name,
    required this.description,
    required this.icon,
    required this.onTap,
    this.accent = false,
  });

  final String name;
  final String description;
  final IconData icon;
  final bool accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color =
        accent ? theme.colorScheme.tertiary : theme.colorScheme.primary;
    return Card(
      margin: const EdgeInsets.only(bottom: AppTokens.space8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.16),
          foregroundColor: color,
          child: Icon(icon),
        ),
        title: Text(name),
        subtitle: Text(description),
        trailing: const Icon(LucideIcons.chevronRight, size: 18),
        onTap: onTap,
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

String exerciseName(AppLocalizations l10n, String id) => switch (id) {
      'five_note' => l10n.vocalExFiveNoteName,
      'major_arpeggio' => l10n.vocalExMajorArpeggioName,
      'octave_scale' => l10n.vocalExOctaveScaleName,
      'agility_run' => l10n.vocalExAgilityRunName,
      'sustain' => l10n.vocalExSustainName,
      'octave_leap' => l10n.vocalExOctaveLeapName,
      'stretch_top' => l10n.vocalExStretchTopName,
      'stretch_bottom' => l10n.vocalExStretchBottomName,
      'siren_octave' => l10n.vocalExSirenOctaveName,
      'scale_5' => l10n.exScale5Name,
      'scale_8' => l10n.exScale8Name,
      'arpeggio' => l10n.exArpeggioName,
      'agility' => l10n.exAgilityName,
      'octave' => l10n.exOctaveName,
      'reach_up' => l10n.exReachUpName,
      'reach_down' => l10n.exReachDownName,
      _ => id,
    };

String exerciseDescription(AppLocalizations l10n, String id) => switch (id) {
      'five_note' => l10n.vocalExFiveNoteDesc,
      'major_arpeggio' => l10n.vocalExMajorArpeggioDesc,
      'octave_scale' => l10n.vocalExOctaveScaleDesc,
      'agility_run' => l10n.vocalExAgilityRunDesc,
      'sustain' => l10n.vocalExSustainDesc,
      'octave_leap' => l10n.vocalExOctaveLeapDesc,
      'stretch_top' => l10n.vocalExStretchTopDesc,
      'stretch_bottom' => l10n.vocalExStretchBottomDesc,
      'siren_octave' => l10n.vocalExSirenOctaveDesc,
      'scale_5' => l10n.exScale5Desc,
      'scale_8' => l10n.exScale8Desc,
      'arpeggio' => l10n.exArpeggioDesc,
      'agility' => l10n.exAgilityDesc,
      'octave' => l10n.exOctaveDesc,
      'reach_up' => l10n.exReachUpDesc,
      'reach_down' => l10n.exReachDownDesc,
      _ => '',
    };

IconData _shapeIcon(ExerciseShape shape) => switch (shape) {
      ExerciseShape.scale => Icons.stairs_outlined,
      ExerciseShape.arpeggio => Icons.graphic_eq,
      ExerciseShape.sustain => Icons.timelapse_outlined,
      ExerciseShape.agility => Icons.bolt_outlined,
      ExerciseShape.leap => Icons.swap_vert,
    };
