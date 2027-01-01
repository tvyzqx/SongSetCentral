import 'package:flutter/material.dart';

import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/performance_markup.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/tab_text.dart';
import 'package:songsetcentral/features/songs/widgets/stage_columns.dart'
    show StageBlock;
import 'package:songsetcentral/l10n/l10n.dart';

/// Renders a [ChordProDocument] as chords sitting above their lyrics, grouped
/// by section. [showChords] is toggled off for the singer (voice) view.
class ChordProView extends StatelessWidget {
  const ChordProView({
    super.key,
    required this.document,
    this.showChords = true,
    this.showText = true,
    this.chordColor,
    this.fontScale = 1.0,
    this.stageMode = false,
    this.onChord,
  });

  final ChordProDocument document;
  final bool showChords;

  /// A chord was tapped; on the stage, where a tap turns the page, it was held.
  final ValueChanged<String>? onChord;

  /// Off: only the chords, for someone who knows the words.
  final bool showText;
  final Color? chordColor;
  final double fontScale;
  final bool stageMode;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final b in blocks(context)) b.child],
      );

  /// The song in pieces that belong together: lines, the first of a section
  /// with its heading.
  List<StageBlock> blocks(BuildContext context) {
    final theme = Theme.of(context);
    final stage = StageColors.of(context);
    final cColor = chordColor ??
        (stageMode ? stage.chord : theme.colorScheme.primary);
    final lyricColor =
        stageMode ? stage.textStrong : theme.colorScheme.onSurface;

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

    final out = <StageBlock>[];
    for (final section in document.sections) {
      final lines = <Widget>[
        if (section.kind == 'tab')
          _TabSection(
            section: section,
            fontScale: fontScale,
            color: lyricColor,
          )
        else
          for (final line in section.lines)
            if (showText ||
                line.isMarker ||
                line.isComment ||
                _chordsOf(line).isNotEmpty)
              _Line(
                line: showText || line.isMarker || line.isComment
                    ? line
                    : ChordProLine(segments: _chordsOf(line)),
                lyricStyle: lyricStyle,
                chordStyle: chordStyle,
                showChords: showChords,
                mutedColor: stageMode ? stage.muted : context.palette.muted,
                fontScale: fontScale,
                stageMode: stageMode,
                onChord: onChord,
              ),
      ];
      final wide = section.kind == 'tab';
      out.add((
        begins: true,
        wide: wide,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(section: section, stageMode: stageMode),
            const SizedBox(height: AppTokens.space4),
            ?lines.firstOrNull,
            if (lines.length < 2) const SizedBox(height: AppTokens.space16),
          ],
        ),
      ));
      for (final (i, line) in lines.indexed.skip(1)) {
        out.add((
          begins: false,
          wide: wide,
          child: i < lines.length - 1
              ? line
              : Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.space16),
                  child: line,
                ),
        ));
      }
    }
    return out;
  }
}

List<ChordProSegment> _chordsOf(ChordProLine line) => [
      for (final s in line.segments)
        if (s.chord != null)
          ChordProSegment(chord: s.chord, text: s.text.isEmpty ? '' : ' '),
    ];

/// What a kind of section is called when it has no name of its own.
String? sectionKindLabel(BuildContext context, String kind) {
  final l10n = context.l10n;
  return switch (kind) {
    'chorus' => l10n.sectionChorus,
    'bridge' => l10n.sectionBridge,
    'tab' => l10n.layerTab,
    _ => null,
  };
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.section, required this.stageMode});

  final ChordProSection section;
  final bool stageMode;

  @override
  Widget build(BuildContext context) {
    final label = section.label ?? sectionKindLabel(context, section.kind);
    if (label == null) return const SizedBox.shrink();
    final color = stageMode
        ? StageColors.of(context).accent
        : Theme.of(context).colorScheme.tertiary;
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
}

/// Renders tablature as it stands: the strings stay one below the other.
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
    return TabText(
      text,
      style: DefaultTextStyle.of(context).style.copyWith(
            fontSize: 14 * fontScale,
            color: color,
            fontWeight: FontWeight.w600,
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
        ? StageColors.of(context).accent
        : switch (marker.kind) {
            PerformanceMarkerKind.dynamics => scheme.primary,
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
    this.onChord,
  });

  final ValueChanged<String>? onChord;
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

    // A line of chords alone needs no room for words.
    final words = !showChords ||
        line.segments.every((s) => s.chord == null) ||
        line.segments.any((s) => s.text.trim().isNotEmpty);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: words ? 2 : 6 * fontScale),
      // One line for screen readers, not one piece per word.
      child: MergeSemantics(
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            for (final word in chordWords(line.segments, chords: showChords))
              if (word.length == 1)
                _piece(word.single, words: words)
              else
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [for (final seg in word) _piece(seg, words: words)],
                ),
          ],
        ),
      ),
    );
  }

  Widget _piece(ChordProSegment seg, {required bool words}) {
    final piece = _drawn(seg, words: words);
    final chord = seg.chord;
    if (!showChords || onChord == null || chord == null || !_isChord(chord)) {
      return piece;
    }
    void open() => onChord!(chord);
    return MouseRegion(
      cursor: stageMode ? MouseCursor.defer : SystemMouseCursors.click,
      // With its syllable, or a finger would hardly hit it. A line is read as
      // one text; who cannot see it finds the chords in the strip and under
      // practice.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: stageMode ? null : open,
        onLongPress: stageMode ? open : null,
        child: piece,
      ),
    );
  }

  /// Also as a number: "6m", "b7".
  static bool _isChord(String s) =>
      Chord.tryParse(s) != null || RegExp('^[b#]?[1-7]').hasMatch(s);

  Widget _drawn(ChordProSegment seg, {required bool words}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showChords)
            Padding(
              padding: EdgeInsets.only(
                  right: chordGap(seg) * (chordStyle.fontSize ?? 14)),
              child: Text(spelled(seg.chord ?? ''), style: chordStyle),
            ),
          if (words)
            Text(seg.text.isEmpty ? ' ' : seg.text, style: lyricStyle),
        ],
      );
}

/// The room after a chord, in heights of its letters. Chords without words
/// between them stand clearly apart, and further where the line has a gap: what
/// was written together stays together.
double chordGap(ChordProSegment seg) {
  if (seg.chord == null) return 0;
  if (seg.text.trim().isNotEmpty) return 0.35;
  return seg.text.isEmpty ? 0.8 : 1.6 + 0.4 * (seg.text.length - 1).clamp(0, 6);
}

/// The pieces of a line by words, so that it breaks between words and not
/// where a chord happens to be. A word with a chord inside has several pieces.
List<List<ChordProSegment>> chordWords(List<ChordProSegment> segments,
    {bool chords = true}) {
  final words = <List<ChordProSegment>>[];
  var open = false; // the last word goes on
  void add(ChordProSegment piece) {
    open ? words.last.add(piece) : words.add([piece]);
    open = piece.text.isNotEmpty && !RegExp(r'\s$').hasMatch(piece.text);
  }

  for (final seg in segments) {
    var chord = seg.chord;
    var text = '';
    for (final m in RegExp(r'\s*\S+\s*').allMatches(seg.text)) {
      text += m[0]!;
      // A chord longer than its word would tear a hole into the line.
      if (chords && text.length <= (chord?.length ?? 0)) continue;
      add(ChordProSegment(chord: chord, text: text));
      chord = null;
      text = '';
    }
    if (text.isNotEmpty || chord != null || seg.text.trim().isEmpty) {
      add(ChordProSegment(chord: chord, text: text.isEmpty ? seg.text : text));
    }
  }
  return words;
}
