import 'package:flutter/material.dart';
import 'package:flutter_guitar_chord/flutter_guitar_chord.dart';

import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/guitar_chords.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';

/// Horizontally scrollable strip of guitar chord diagrams for every chord used
/// in [document] (after any transpose). Realises the "chord-diagram visual
/// language" from the design direction. Chords we can't voice are skipped, so
/// the strip hides itself entirely when nothing is diagrammable.
class ChordDiagramsBar extends StatelessWidget {
  const ChordDiagramsBar({super.key, required this.document});

  final ChordProDocument document;

  @override
  Widget build(BuildContext context) {
    final symbols = uniqueChordSymbols([
      for (final section in document.sections)
        for (final line in section.lines)
          for (final segment in line.segments) segment.chord,
    ]);

    final shaped = [
      for (final s in symbols)
        if (guitarChordShape(s) case final shape?) (symbol: s, shape: shape),
    ];
    if (shaped.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final muted = context.palette.muted;
    final ink = theme.colorScheme.onSurface;

    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
        itemCount: shaped.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppTokens.space12),
        itemBuilder: (context, i) {
          final entry = shaped[i];
          return SizedBox(
            width: 78,
            child: FlutterGuitarChord(
              chordName: spelled(entry.symbol),
              baseFret: entry.shape.baseFret,
              frets: entry.shape.frets,
              fingers: entry.shape.fingers,
              totalString: 6,
              labelColor: ink,
              tabForegroundColor: theme.colorScheme.onPrimary,
              tabBackgroundColor: theme.colorScheme.primary,
              barColor: muted,
              stringColor: muted,
              firstFrameColor: ink,
              mutedColor: muted,
            ),
          );
        },
      ),
    );
  }
}
