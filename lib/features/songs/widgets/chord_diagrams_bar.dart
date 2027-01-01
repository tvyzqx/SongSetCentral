import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/music/chord_grips.dart';
import 'package:songsetcentral/core/music/chord_settings.dart';
import 'package:songsetcentral/core/music/chord_tones.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/guitar_chords.dart'
    show uniqueChordSymbols;
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/features/chords/grip_view.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The chords of [document] as a strip of pictures for the person's
/// instrument; a tap shows more. A chord without a grip is left out, and the
/// strip hides when there is none.
class ChordDiagramsBar extends ConsumerWidget {
  const ChordDiagramsBar({
    super.key,
    required this.document,
    required this.onChord,
  });

  final ChordProDocument document;
  final ValueChanged<String> onChord;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:instrument, :left) = ref.watch(chordSettingsProvider);
    final found = [
      for (final s in uniqueChordSymbols([
        for (final section in document.sections)
          for (final line in section.lines)
            for (final segment in line.segments) segment.chord,
      ]))
        if (gripsOf(s, instrument).firstOrNull case final grip?)
          (symbol: s, grip: grip),
    ];
    if (found.isEmpty) return const SizedBox.shrink();
    final wide = instrument.kind == GripKind.keys ||
        instrument.kind == GripKind.buttons;
    final text = Theme.of(context).textTheme.titleSmall;
    final line = MediaQuery.textScalerOf(context).scale(20);

    return SizedBox(
      height: 124 + line,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: AppTokens.space4),
        itemCount: found.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppTokens.space4),
        itemBuilder: (context, i) {
          final (:symbol, :grip) = found[i];
          return Semantics(
            button: true,
            label: '${spelled(symbol)}: '
                '${gripText(context.l10n, grip, ChordTones.of(symbol))}',
            excludeSemantics: true,
            onTap: () => onChord(symbol),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppTokens.radiusM),
              onTap: () => onChord(symbol),
              child: SizedBox(
                width: wide ? 132 : 88,
                child: Column(
                  children: [
                    SizedBox(
                      height: line,
                      child: Text(spelled(symbol),
                          maxLines: 1,
                          style: text?.copyWith(fontWeight: FontWeight.w800)),
                    ),
                    Expanded(
                      child: GripView(
                        grip: grip,
                        instrument: instrument,
                        chord: ChordTones.of(symbol),
                        left: left,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
