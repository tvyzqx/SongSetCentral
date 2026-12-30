import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/audio/sound_delay.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// "+180 ms", "0 ms".
String _millis(AppLocalizations l10n, double seconds) {
  final ms = (seconds * 1000).round();
  return l10n.soundSyncMillis('${ms > 0 ? '+' : ''}$ms');
}

/// Opens [SoundSyncSheet] and says what is set.
class SoundSyncButton extends ConsumerWidget {
  const SoundSyncButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(LucideIcons.timer),
      title: Text(l10n.soundSync),
      subtitle: Text(_millis(l10n, ref.watch(soundDelayProvider))),
      trailing: const Icon(LucideIcons.chevronRight, size: 18),
      onTap: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        constraints: const BoxConstraints(maxWidth: 640),
        builder: (_) => const SoundSyncSheet(),
      ),
    );
  }
}

/// Brings what is seen and what is heard together: a dot crosses a line with
/// every click. Move the slider until both are one, or tap along.
class SoundSyncSheet extends ConsumerStatefulWidget {
  const SoundSyncSheet({super.key});

  @override
  ConsumerState<SoundSyncSheet> createState() => _SoundSyncSheetState();
}

class _SoundSyncSheetState extends ConsumerState<SoundSyncSheet>
    with SingleTickerProviderStateMixin {
  late final SongPlayer _player = ref.read(songPlayerProvider);
  late final Ticker _ticker = createTicker(_tick);
  final _now = ValueNotifier(0.0); // where the player is
  Duration _last = Duration.zero;
  final List<double> _taps = [];
  bool _measured = false;
  bool _failed = false;

  static const _clicks = 300;
  static const _needed = 8;

  @override
  void initState() {
    super.initState();
    _ticker;
    _play();
  }

  Future<void> _play() async {
    try {
      await _player.play(PlaybackSchedule(
        notes: [
          for (var i = 1; i <= _clicks; i++)
            ScheduledNote(
              startSeconds: i.toDouble(),
              durationSeconds: 0.1,
              channel: 9,
              program: 0,
              key: 76,
              velocity: 110,
            ),
        ],
        totalSeconds: _clicks + 1,
        channelPrograms: const {},
      ));
      // Closed while it was made.
      if (!mounted) {
        await _player.stop();
        return;
      }
      _ticker.start();
    } on PlaybackException catch (e, st) {
      talker.handle(e, st, 'Sound and picture');
      if (mounted) setState(() => _failed = true);
    }
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    final at = _player.position;
    if (at == null) return; // over
    _now.value = followSound(_now.value, dt, at.inMicroseconds / 1e6);
  }

  void _tap() {
    _taps.add(_now.value);
    // The first ones are for finding into it.
    final delay = delayOfTaps(_taps.skip(2).toList(), least: _needed - 2);
    setState(() => _measured = delay != null);
    if (delay != null) {
      ref.read(soundDelayProvider.notifier).set(delay);
      _taps.clear();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _player.stop();
    _now.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final muted = text.bodySmall?.copyWith(color: context.palette.muted);
    final delay = ref.watch(soundDelayProvider);
    final set = ref.read(soundDelayProvider.notifier).set;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            AppTokens.space16, 0, AppTokens.space16, AppTokens.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(l10n.soundSync,
                      style: text.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                ),
                IconButton(
                  tooltip: l10n.a11yClose,
                  icon: const Icon(LucideIcons.x),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Text(_failed ? l10n.playbackError : l10n.soundSyncHint),
            const SizedBox(height: AppTokens.space12),
            ExcludeSemantics(
              child: SizedBox(
                height: 72,
                child: CustomPaint(
                  painter: _SyncPainter(
                    now: _now,
                    delay: delay,
                    dot: colors.primary,
                    line: colors.onSurface,
                    lit: AppColors.gold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.space12),
            Text(_millis(l10n, delay),
                textAlign: TextAlign.center, style: text.titleMedium),
            Slider(
              key: const ValueKey('soundDelay'),
              value: delay,
              min: soundDelayMin,
              max: soundDelayMax,
              divisions: 60,
              label: _millis(l10n, delay),
              semanticFormatterCallback: (v) => _millis(l10n, v),
              onChanged: set,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(child: Text(l10n.soundSyncEarlier, style: muted)),
                if (delay != 0)
                  TextButton(
                      onPressed: () => set(0),
                      child: Text(l10n.settingsReset)),
                Flexible(child: Text(l10n.soundSyncLater, style: muted)),
              ],
            ),
            const SizedBox(height: AppTokens.space12),
            Listener(
              // The moment of touching, not that of letting go.
              onPointerDown: _failed ? null : (_) => _tap(),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(64)),
                onPressed: _failed ? null : () {},
                icon: const Icon(LucideIcons.pointer),
                label: Text(_taps.isEmpty
                    ? l10n.soundSyncTap
                    : l10n.soundSyncTapMore(_needed - _taps.length)),
              ),
            ),
            const SizedBox(height: AppTokens.space4),
            Text(_measured ? l10n.soundSyncMeasured : l10n.soundSyncTapHint,
                style: muted),
          ],
        ),
      ),
    );
  }
}

class _SyncPainter extends CustomPainter {
  _SyncPainter({
    required this.now,
    required this.delay,
    required this.dot,
    required this.line,
    required this.lit,
  }) : super(repaint: now);

  final ValueNotifier<double> now;
  final double delay;
  final Color dot;
  final Color line;
  final Color lit;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.center(Offset.zero);
    final seen = now.value - delay;
    // From half a second before a click to half a second after it.
    final off = seen - seen.roundToDouble();
    if (seen > 0.5 && off >= 0 && off < 0.12) {
      canvas.drawCircle(middle, 30, Paint()..color = lit);
    }
    canvas.drawLine(
        Offset(middle.dx, 0),
        Offset(middle.dx, size.height),
        Paint()
          ..color = line
          ..strokeWidth = 2);
    canvas.drawCircle(Offset(middle.dx + off * size.width, middle.dy), 11,
        Paint()..color = dot);
  }

  @override
  bool shouldRepaint(_SyncPainter old) => old.delay != delay;
}
