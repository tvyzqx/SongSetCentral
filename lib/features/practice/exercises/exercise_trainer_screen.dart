import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:pitch_detector_dart/pitch_detector.dart';
import 'package:record/record.dart';

import 'package:songsetcentral/core/audio/pcm.dart';
import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';
import 'package:songsetcentral/core/notation/verovio_view.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart';
import 'package:songsetcentral/features/practice/core/practice_exercise.dart';
import 'package:songsetcentral/features/practice/core/practice_exercise_generator.dart';
import 'package:songsetcentral/features/practice/core/practice_profile.dart';
import 'package:songsetcentral/features/practice/core/practice_range_provider.dart';
import 'package:songsetcentral/features/songs/data/song_view.dart' show NotationLens;
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Range-oriented practice exercises for one [PracticeProfile] (voice today;
/// instruments later). Pick an exercise → it's generated as a [SongScore] that
/// follows the user's stored range (normal patterns stay inside it,
/// range-builders push past it), rendered with Verovio and played through the
/// per-part synth. The range is set with steppers or — when the profile captures
/// by ear — by singing (mic + pitch detection).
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
  late String _profileId = widget.profile.id;

  PracticeProfile get _profile => profileById(_profileId);

  @override
  void dispose() {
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

  SongScore _generate(PitchRange range) => generateExercise(
        _selected!,
        range,
        voicing: _profile.voicing,
        bpm: _profile.bpm,
      );

  Future<void> _togglePlay(SongScore score) async {
    final l10n = context.l10n;
    final player = ref.read(songPlayerProvider);
    final status = player.status.value;
    if (status == PlaybackStatus.playing || status == PlaybackStatus.loading) {
      await player.stop();
      return;
    }
    final schedule = buildPlaybackSchedule(score, tempoFactor: _tempoFactor);
    if (schedule.isEmpty) return;
    try {
      await player.play(schedule);
    } on PlaybackException catch (e) {
      _snack(e.reason == PlaybackException.noSoundfont
          ? l10n.playbackNoSoundfont
          : l10n.playbackError);
    }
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
          _SectionHeader(title: l10n.vocalSectionNormal),
          for (final e in _profile.normalExercises)
            _ExerciseTile(
              name: _exName(l10n, e.id),
              description: _exDesc(l10n, e.id),
              icon: _shapeIcon(e.shape),
              selected: _selected?.id == e.id,
              onTap: () => setState(() => _selected = e),
            ),
          const SizedBox(height: AppTokens.space16),
          _SectionHeader(
              title: l10n.vocalSectionRange, hint: l10n.vocalSectionRangeHint),
          for (final e in _profile.rangeBuilders)
            _ExerciseTile(
              name: _exName(l10n, e.id),
              description: _exDesc(l10n, e.id),
              icon: _shapeIcon(e.shape),
              selected: _selected?.id == e.id,
              accent: true,
              onTap: () => setState(() => _selected = e),
            ),
          const SizedBox(height: AppTokens.space16),
          if (_selected == null)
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
              key: ValueKey(
                  '${_selected!.id}_${range.lowMidi}_${range.highMidi}'),
              score: _generate(range),
              exerciseName: _exName(l10n, _selected!.id),
              lens: _profile.defaultLens,
              tempoFactor: _tempoFactor,
              playStatus: ref.watch(songPlayerProvider).status,
              onTempo: (v) => setState(() => _tempoFactor = v),
              onPlayStop: _togglePlay,
              onSave: _save,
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
    required this.selected,
    required this.onTap,
    this.accent = false,
  });

  final String name;
  final String description;
  final IconData icon;
  final bool selected;
  final bool accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color =
        accent ? theme.colorScheme.tertiary : theme.colorScheme.primary;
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
    required this.playStatus,
    required this.onTempo,
    required this.onPlayStop,
    required this.onSave,
  });

  final SongScore score;
  final String exerciseName;
  final NotationLens lens;
  final double tempoFactor;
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
            Row(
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
                const SizedBox(width: AppTokens.space8),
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
                const Spacer(),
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
  static const _sampleRate = 44100;
  static const _bufferSize = 2048;
  static const _windowBytes = _bufferSize * 2;
  static const _minMidi = 35; // B1
  static const _maxMidi = 84; // C6

  final _recorder = AudioRecorder();
  final _detector =
      PitchDetector(audioSampleRate: _sampleRate * 1.0, bufferSize: _bufferSize);
  StreamSubscription<Uint8List>? _sub;
  final _window = BytesBuilder(copy: false);
  bool _processing = false;

  int? _low;
  int? _high;
  int? _current;
  bool _micDenied = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final granted =
        await ref.read(permissionServiceProvider).ensureMicrophone();
    if (!granted) {
      if (mounted) setState(() => _micDenied = true);
      return;
    }
    final stream = await _recorder.startStream(const RecordConfig(
      encoder: AudioEncoder.pcm16bits,
      sampleRate: _sampleRate,
      numChannels: 1,
    ));
    _sub = stream.listen(_onChunk);
  }

  void _onChunk(Uint8List chunk) {
    _window.add(chunk);
    if (_window.length < _windowBytes || _processing) return;
    final bytes = _window.takeBytes();
    final start = bytes.length - _windowBytes;
    final frame = Uint8List.sublistView(bytes, start < 0 ? 0 : start);
    _processing = true;
    _detect(frame).whenComplete(() => _processing = false);
  }

  Future<void> _detect(Uint8List frame) async {
    final result = await _detector.getPitchFromFloatBuffer(pcm16ToFloat(frame));
    if (!mounted || !result.pitched || result.pitch <= 0) return;
    final midi = (69 + 12 * (math.log(result.pitch / 440.0) / math.ln2)).round();
    if (midi < _minMidi || midi > _maxMidi) return;
    setState(() {
      _current = midi;
      _low = (_low == null || midi < _low!) ? midi : _low;
      _high = (_high == null || midi > _high!) ? midi : _high;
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
          Text(widget.bySinging ? l10n.vocalSingRange : l10n.vocalPlayRange,
              style: theme.textTheme.titleLarge),
          const SizedBox(height: AppTokens.space8),
          Text(
            _micDenied
                ? l10n.vocalMicDenied
                : (widget.bySinging ? l10n.vocalSingHint : l10n.vocalPlayHint),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppTokens.space24),
          if (!_micDenied) ...[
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

String _exDesc(AppLocalizations l10n, String id) => switch (id) {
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
