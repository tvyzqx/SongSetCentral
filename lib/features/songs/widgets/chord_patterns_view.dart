import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/chord_patterns.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';

/// The chord patterns of [song] as they are shown [by] semitones higher.
List<ChordPattern> patternsShown(Song song, int by) {
  final doc = ChordProDocument.parse(song.bodyChordPro);
  if (by == 0 || doc.patterns.isEmpty) return doc.patterns;
  final key = song.songKey ?? '';
  return transposeText(doc, by,
          targetKey: key.isEmpty ? null : transposeKey(key, by))
      .patterns;
}

/// "Verse  G D Em C": the patterns above a song, until the person hides them
/// for it. A chord opens its sheet, on stage when it is held.
class PatternsBar extends ConsumerWidget {
  const PatternsBar({
    super.key,
    required this.songId,
    required this.patterns,
    required this.onChord,
    this.stage = false,
    this.scale = 1,
    this.padding = EdgeInsets.zero,
  });

  final String songId;
  final List<ChordPattern> patterns;
  final ValueChanged<String> onChord;
  final bool stage;
  final double scale;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (patterns.isEmpty ||
        !(ref.watch(songViewProvider(songId)).value?.patterns ?? true)) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final colors = stage ? StageColors.of(context) : null;
    final size = (stage ? 18.0 : 16.0) * scale;
    final chord = TextStyle(
      color: colors?.chord ?? theme.colorScheme.primary,
      fontSize: size,
      fontWeight: FontWeight.w700,
    );
    final quiet = TextStyle(
        color: colors?.muted ?? context.palette.muted, fontSize: size * 0.85);

    Widget token(String t) {
      final known = Chord.tryParse(t) != null ||
          RegExp('^[b#]?[1-7]').hasMatch(t) && !RegExp(r'^\d+x').hasMatch(t);
      final text = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Text(spelled(t), style: known ? chord : quiet),
      );
      if (!known) return text;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: stage ? null : () => onChord(t),
        onLongPress: stage ? () => onChord(t) : null,
        child: text,
      );
    }

    // Little room (a small phone with large text, a phone on its side): one
    // line to push along, the music keeps the rest.
    final height = MediaQuery.sizeOf(context).height;
    final oneLine = height / MediaQuery.textScalerOf(context).scale(1) < 480;
    final lines = [
      for (final p in patterns)
        Semantics(
          // One line to hear, as the lines of a song are.
          label: [
            if (p.name.isNotEmpty) '${p.name}:',
            for (final t in p.tokens) spelled(t),
          ].join(' '),
          excludeSemantics: true,
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (p.name.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(p.name, style: quiet),
                ),
              for (final t in p.tokens) token(t),
            ],
          ),
        ),
    ];
    if (oneLine) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(spacing: AppTokens.space20, children: lines),
      );
    }
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height / 4),
      child: SingleChildScrollView(
        padding: padding,
        child: Wrap(spacing: AppTokens.space20, children: lines),
      ),
    );
  }
}
