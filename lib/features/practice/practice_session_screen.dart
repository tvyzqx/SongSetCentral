import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/practice/data/gamification_repository.dart';
import 'package:songsetcentral/features/practice/data/practice_repository.dart';
import 'package:songsetcentral/features/practice/data/practice_stats.dart';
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

  @override
  void dispose() {
    _ticker?.cancel();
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.practiceSessionTitle)),
      body: Center(
        child: Padding(
          padding: AppTokens.pagePadding,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _isRunning
                    ? l10n.practiceSessionRunning
                    : _hasStarted
                        ? l10n.practiceSessionPaused
                        : l10n.practiceSessionReady,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: context.palette.muted,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: AppTokens.space16),
              Text(
                formatTimerClock(_elapsedSeconds),
                style: theme.textTheme.displayLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: AppTokens.space32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_hasStarted) ...[
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _discard,
                      icon: const Icon(LucideIcons.trash2, size: 18),
                      label: Text(l10n.practiceSessionDiscard),
                    ),
                    const SizedBox(width: AppTokens.space16),
                  ],
                  FloatingActionButton.large(
                    heroTag: 'practice-play',
                    onPressed:
                        _saving ? null : (_isRunning ? _pause : _start),
                    child: Icon(
                      _isRunning ? LucideIcons.pause : LucideIcons.play,
                    ),
                  ),
                  if (_hasStarted) ...[
                    const SizedBox(width: AppTokens.space16),
                    FilledButton.icon(
                      onPressed:
                          (_saving || _elapsedSeconds == 0) ? null : _save,
                      icon: const Icon(LucideIcons.check, size: 18),
                      label: Text(l10n.practiceSessionFinish),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
