import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/metronome_engine.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/practice/data/gamification_repository.dart';
import 'package:songsetcentral/features/practice/data/practice_list.dart';
import 'package:songsetcentral/features/practice/data/practice_repository.dart';
import 'package:songsetcentral/features/practice/data/practice_stats.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/notation_view.dart';
import 'package:songsetcentral/features/songs/widgets/sectioned_sheet_view.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Practice session runner (Phase 5): start / pause / resume a session, watch
/// the elapsed time tick, then save it (with an optional note) to
/// `practice_sessions` or discard it.
class PracticeSessionScreen extends ConsumerStatefulWidget {
  const PracticeSessionScreen({super.key, this.songId});

  /// Optional song this session is tied to (when launched from a song).
  final String? songId;

  @override
  ConsumerState<PracticeSessionScreen> createState() =>
      _PracticeSessionScreenState();
}

class _PracticeSessionScreenState
    extends ConsumerState<PracticeSessionScreen> {
  final _stopwatch = Stopwatch();
  Timer? _ticker;
  DateTime? _startedAt;
  bool _saving = false;

  bool get _isRunning => _stopwatch.isRunning;
  bool get _hasStarted => _startedAt != null;
  int get _elapsedSeconds => _stopwatch.elapsed.inSeconds;

  late final MetronomeEngine _metronome = ref.read(metronomeEngineProvider);

  /// Whether the metronome was used in this session; then its tempo is noted.
  bool _clicked = false;

  @override
  void initState() {
    super.initState();
    final songId = widget.songId;
    if (songId == null) return;
    _beginTempo(songId);
  }

  /// Begins at the own target tempo of the practice list, else at the song's,
  /// unless the metronome is in use already.
  Future<void> _beginTempo(String songId) async {
    final song = ref.read(songRepositoryProvider).getSong(songId);
    final own =
        await ref.read(practiceListRepositoryProvider).tempoOf(songId);
    final bpm = own ?? (await song)?.bpm;
    if (mounted && bpm != null && !_metronome.isRunning) _metronome.bpm = bpm;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    // After this frame: other widgets may still be listening to it.
    if (_clicked) Future.microtask(_metronome.stop);
    super.dispose();
  }

  void _start() {
    _startedAt ??= DateTime.now();
    _stopwatch.start();
    _ticker ??= Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
    setState(() {});
  }

  void _pause() {
    _stopwatch.stop();
    setState(() {});
  }

  Future<void> _discard() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.practiceSessionDiscardTitle),
        content: Text(l10n.practiceSessionDiscardBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.practiceSessionDiscard),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    _stopwatch.stop();
    if (_metronome.isRunning) _metronome.stop();
    setState(() {});
    final l10n = context.l10n;
    final seconds = _elapsedSeconds;
    final note = await _askNote();
    if (!mounted) return;
    setState(() => _saving = true);
    await ref.read(practiceRepositoryProvider).logSession(
          startedAt: _startedAt ?? DateTime.now(),
          durationSeconds: seconds,
          songId: widget.songId,
          tempoBpm: _clicked ? _metronome.bpm : null,
          notes: (note != null && note.trim().isNotEmpty) ? note.trim() : null,
        );
    await ref
        .read(gamificationRepositoryProvider)
        .applySession(durationSeconds: seconds);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${l10n.practiceSessionSaved} · '
            '${formatPracticeDuration(seconds)}'),
      ),
    );
    Navigator.of(context).pop();
  }

  Future<String?> _askNote() {
    final controller = TextEditingController();
    final l10n = context.l10n;
    return showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.practiceSessionSaveTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          minLines: 1,
          decoration: InputDecoration(
            hintText: l10n.practiceSessionNoteHint,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  String get _status => _isRunning
      ? context.l10n.practiceSessionRunning
      : _hasStarted
          ? context.l10n.practiceSessionPaused
          : context.l10n.practiceSessionReady;

  Widget _playButton(double size) => PlayButton(
        tooltip: _isRunning ? context.l10n.a11yPause : context.l10n.practiceStart,
        size: size,
        icon: _isRunning ? LucideIcons.pause : LucideIcons.play,
        onPressed: _saving ? null : (_isRunning ? _pause : _start),
      );

  Widget _finishButton() => FilledButton.icon(
        onPressed: (_saving || _elapsedSeconds == 0) ? null : _save,
        icon: const Icon(LucideIcons.check, size: 18),
        label: Text(context.l10n.practiceSessionFinish),
      );

  Widget _clock(TextStyle? style) => Text(
        formatTimerClock(_elapsedSeconds),
        style: style?.copyWith(
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final songId = widget.songId;
    final song = songId == null ? null : ref.watch(songProvider(songId)).value;
    final page = Scaffold(
      appBar: AppBar(
        title: Text(song?.title ?? l10n.practiceSessionTitle,
            overflow: TextOverflow.ellipsis),
        actions: [
          if (_hasStarted)
            IconButton(
              tooltip: l10n.practiceSessionDiscard,
              icon: const Icon(LucideIcons.trash2),
              onPressed: _saving ? null : _discard,
            ),
        ],
      ),
      body: song == null ? _timerOnly() : _withSong(song),
    );
    return PopScope(
      canPop: !_hasStarted,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) _discard();
      },
      child: page,
    );
  }

  /// The music with a bar for time and tempo below.
  Widget _withSong(Song song) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Expanded(child: _Music(song: song)),
        const Divider(),
        SafeArea(
          top: false,
          child: ConstrainedBox(
            // Large text: the bar scrolls instead of covering the music.
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.45),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space12, vertical: AppTokens.space8),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: AppTokens.space4,
                children: [
                  _TempoControl(
                    engine: _metronome,
                    onToggle: () {
                      _clicked = true;
                      _metronome.toggle();
                    },
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        label: _status,
                        child: _clock(theme.textTheme.titleLarge),
                      ),
                      const SizedBox(width: AppTokens.space12),
                      _playButton(52),
                      if (_hasStarted) ...[
                        const SizedBox(width: AppTokens.space12),
                        Flexible(child: _finishButton()),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _timerOnly() {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: AppTokens.pagePadding,
        child: Column(
          children: [
            Text(
              _status,
              style: theme.textTheme.labelLarge
                  ?.copyWith(color: context.palette.muted),
            ),
            const SizedBox(height: AppTokens.space16),
            FittedBox(child: _clock(theme.textTheme.displayLarge)),
            const SizedBox(height: AppTokens.space32),
            _playButton(88),
            if (_hasStarted) ...[
              const SizedBox(height: AppTokens.space24),
              _finishButton(),
            ],
          ],
        ),
      ),
    );
  }
}

/// Text with chords or notes, whichever the song has; a choice when both.
class _Music extends StatefulWidget {
  const _Music({required this.song});

  final Song song;

  @override
  State<_Music> createState() => _MusicState();
}

class _MusicState extends State<_Music> {
  late bool _notes = (widget.song.scoreDoc ?? '').isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final song = widget.song;
    final notes = (song.scoreDoc ?? '').isNotEmpty;
    final text = hasChordProText(song.bodyChordPro);
    if (!notes && !text) {
      return Center(
        child: Padding(
          padding: AppTokens.pagePadding,
          child: Text(l10n.songNoSheet, textAlign: TextAlign.center),
        ),
      );
    }
    return Column(
      children: [
        if (notes && text)
          Padding(
            padding: const EdgeInsets.only(top: AppTokens.space8),
            child: WrappingChoice<bool>(
              segments: [
                ButtonSegment(value: true, label: Text(l10n.songTabCombined)),
                ButtonSegment(value: false, label: Text(l10n.songTabSheet)),
              ],
              selected: {_notes},
              onSelectionChanged: (s) => setState(() => _notes = s.first),
            ),
          ),
        Expanded(
          child: notes && _notes
              ? NotationView(
                  songId: song.id, mode: NotationMode.combined)
              : SectionedSheetView(
                  document: ChordProDocument.parse(song.bodyChordPro)),
        ),
      ],
    );
  }
}

/// The metronome: slower, tempo, faster, on or off.
class _TempoControl extends StatelessWidget {
  const _TempoControl({required this.engine, required this.onToggle});

  final MetronomeEngine engine;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          IconButton.filledTonal(
            tooltip: l10n.metronomeTitle,
            isSelected: engine.isRunning,
            icon: const Icon(LucideIcons.timer),
            onPressed: onToggle,
          ),
          IconButton(
            tooltip: l10n.a11yDecrease,
            icon: const Icon(LucideIcons.minus),
            onPressed: () => engine.bpm = engine.bpm - 2,
          ),
          Text('${engine.bpm} BPM'),
          IconButton(
            tooltip: l10n.a11yIncrease,
            icon: const Icon(LucideIcons.plus),
            onPressed: () => engine.bpm = engine.bpm + 2,
          ),
        ],
      ),
    );
  }
}
