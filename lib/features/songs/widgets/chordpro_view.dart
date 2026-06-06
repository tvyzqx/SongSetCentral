import 'package:flutter/material.dart';

import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/performance_markup.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';

/// Renders a [ChordProDocument] as chords sitting above their lyrics, grouped
/// by section. [showChords] is toggled off for the singer (voice) view.
class ChordProView extends StatelessWidget {
  const ChordProView({
    super.key,
    required this.document,
    this.showChords = true,
    this.chordColor,
    this.fontScale = 1.0,
    this.stageMode = false,
  });

  final ChordProDocument document;
  final bool showChords;
  final Color? chordColor;
  final double fontScale;
  final bool stageMode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cColor = chordColor ??
        (stageMode ? AppColorsStage.chord : theme.colorScheme.secondary);
    final lyricColor =
        stageMode ? AppColorsStage.textStrong : theme.colorScheme.onSurface;

    final lyricStyle = TextStyle(
      fontSize: 17 * fontScale,
      height: 1.35,
      color: lyricColor,
      fontWeight: stageMode ? FontWeight.w600 : FontWeight.w500,
    );
    final chordStyle = TextStyle(
      fontSize: 14 * fontScale,
      height: 1.1,
      color: cColor,
      fontWeight: FontWeight.w800,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final section in document.sections) ...[
          _SectionHeader(section: section, stageMode: stageMode),
          const SizedBox(height: AppTokens.space4),
          if (section.kind == 'tab')
            _TabSection(
              section: section,
              fontScale: fontScale,
              color: lyricColor,
            )
          else
            for (final line in section.lines)
              _Line(
                line: line,
                lyricStyle: lyricStyle,
                chordStyle: chordStyle,
                showChords: showChords,
                mutedColor: context.palette.muted,
                fontScale: fontScale,
                stageMode: stageMode,
              ),
          const SizedBox(height: AppTokens.space16),
        ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.section, required this.stageMode});

  final ChordProSection section;
  final bool stageMode;

  @override
  Widget build(BuildContext context) {
    final label = section.label ?? _kindLabel(section.kind);
    if (label == null) return const SizedBox.shrink();
    final color = stageMode
        ? AppColorsStage.accent
        : Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
      ),
    );
  }

  static String? _kindLabel(String kind) {
    return switch (kind) {
      'chorus' => 'Chorus',
      'bridge' => 'Bridge',
      'tab' => 'Tab',
      _ => null,
    };
  }
}

/// Renders a tab/notation section verbatim in a horizontally scrollable
/// monospace block so ASCII alignment is preserved.
class _TabSection extends StatelessWidget {
  const _TabSection({
    required this.section,
    required this.fontScale,
    required this.color,
  });

  final ChordProSection section;
  final double fontScale;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = section.lines.map((l) => l.rawText).join('\n');
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 14 * fontScale,
          height: 1.3,
          color: color,
        ),
      ),
    );
  }
}

/// A pill badge for a performance marker (dynamics / repeat / jump), coloured
/// by kind so it reads at a glance during practice or on stage.
class _MarkerBadge extends StatelessWidget {
  const _MarkerBadge({
    required this.marker,
    required this.fontScale,
    required this.stageMode,
  });

  final PerformanceMarker marker;
  final double fontScale;
  final bool stageMode;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = stageMode
        ? AppColorsStage.accent
        : switch (marker.kind) {
            PerformanceMarkerKind.dynamics => scheme.secondary,
            PerformanceMarkerKind.repeat => scheme.tertiary,
            PerformanceMarkerKind.jump => scheme.primary,
          };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: stageMode ? 0.22 : 0.14),
        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Text(
        marker.label,
        style: TextStyle(
          color: color,
          fontSize: 13 * fontScale,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.line,
    required this.lyricStyle,
    required this.chordStyle,
    required this.showChords,
    required this.mutedColor,
    required this.fontScale,
    required this.stageMode,
  });

  final ChordProLine line;
  final TextStyle lyricStyle;
  final TextStyle chordStyle;
  final bool showChords;
  final Color mutedColor;
  final double fontScale;
  final bool stageMode;

  @override
  Widget build(BuildContext context) {
    if (line.isMarker) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: _MarkerBadge(
          marker: line.marker!,
          fontScale: fontScale,
          stageMode: stageMode,
        ),
      );
    }

    if (line.isComment) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Text(
          line.comment ?? '',
          style: lyricStyle.copyWith(
            fontStyle: FontStyle.italic,
            color: mutedColor,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          for (final seg in line.segments)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showChords)
                  Text(seg.chord ?? '', style: chordStyle),
                Text(
                  seg.text.isEmpty ? ' ' : seg.text,
                  style: lyricStyle,
                ),
              ],
            ),
        ],
      ),
    );
  }
}
