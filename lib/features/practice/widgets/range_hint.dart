import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart';
import 'package:songsetcentral/features/practice/core/practice_range_provider.dart';
import 'package:songsetcentral/features/practice/core/sing_along.dart';
import 'package:songsetcentral/features/songs/widgets/key_capo.dart'
    show signedSteps;
import 'package:songsetcentral/l10n/l10n.dart';

/// Says when a part lies too high or too low for the person's voice, and by how
/// much to move the song. Nothing when it fits or no range is known.
class RangeHint extends ConsumerWidget {
  const RangeHint({
    super.key,
    required this.score,
    required this.partId,
    this.onMove,
  });

  final SongScore score;
  final String partId;

  /// Moves the song by so many semitones.
  final ValueChanged<int>? onMove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voice = ref.watch(voiceRangeProvider);
    final span = partSpan(score, partId);
    if (voice == null || span == null) return const SizedBox.shrink();
    final fit = rangeFit(span, (low: voice.lowMidi, high: voice.highMidi));
    if (fit.fits) return const SizedBox.shrink();
    final l10n = context.l10n;
    final text = fit.tooHigh > 0 && fit.tooLow > 0
        ? l10n.rangeWide
        : fit.tooHigh > 0
            ? l10n.rangeTooHigh(fit.tooHigh)
            : l10n.rangeTooLow(fit.tooLow);
    final move = fit.move;
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space12, vertical: AppTokens.space4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppTokens.space8,
        children: [
          Icon(LucideIcons.alertTriangle,
              size: 16, color: context.palette.warning),
          Text('$text ${l10n.rangePart(noteName(span.low), noteName(span.high))}'),
          if (move != null && move != 0 && onMove != null)
            TextButton(
              onPressed: () => onMove!(move),
              child: Text(l10n.rangeMove(signedSteps(move))),
            ),
        ],
      ),
    );
  }
}
