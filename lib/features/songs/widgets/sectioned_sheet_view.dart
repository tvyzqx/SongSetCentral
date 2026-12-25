import 'package:flutter/material.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_view.dart';

/// Renders a chord sheet as an indexable list of sections so the player can
/// jump straight to a part (intro / chorus / solo …) — the groundwork for
/// performance navigation and the "follow the leader" page-sync. Built on
/// `scrollable_positioned_list` for O(1) scroll-to-index.
class SectionedSheetView extends StatefulWidget {
  const SectionedSheetView({
    super.key,
    required this.document,
    this.showChords = true,
    this.fontScale = 1,
  });

  final ChordProDocument document;
  final bool showChords;
  final double fontScale;

  @override
  State<SectionedSheetView> createState() => _SectionedSheetViewState();
}

class _SectionedSheetViewState extends State<SectionedSheetView> {
  final ItemScrollController _scrollController = ItemScrollController();

  void _jumpTo(int index) {
    if (!_scrollController.isAttached) return;
    _scrollController.scrollTo(
      index: index,
      duration: AppTokens.animMed,
      curve: Curves.easeOutCubic,
      alignment: 0.02,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sections = widget.document.sections;
    final showJumpBar = sections.length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showJumpBar) _SectionJumpBar(sections: sections, onJump: _jumpTo),
        Expanded(
          child: ScrollablePositionedList.builder(
            itemScrollController: _scrollController,
            itemCount: sections.length,
            padding: const EdgeInsets.fromLTRB(
              AppTokens.space16,
              AppTokens.space8,
              AppTokens.space16,
              AppTokens.space48,
            ),
            itemBuilder: (context, i) {
              // Render one section by reusing ChordProView on a single-section
              // document, so headers/tab handling stay identical to the editor.
              final single = ChordProDocument(
                sections: [sections[i]],
                directives: const {},
              );
              return ChordProView(
                document: single,
                showChords: widget.showChords,
                fontScale: widget.fontScale,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SectionJumpBar extends StatelessWidget {
  const _SectionJumpBar({required this.sections, required this.onJump});

  final List<ChordProSection> sections;
  final ValueChanged<int> onJump;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space16),
        itemCount: sections.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppTokens.space8),
        itemBuilder: (context, i) {
          final s = sections[i];
          final label = s.label ?? _kindLabel(s.kind, i);
          return Align(
            child: ActionChip(
              visualDensity: VisualDensity.compact,
              label: Text(label),
              onPressed: () => onJump(i),
            ),
          );
        },
      ),
    );
  }

  static String _kindLabel(String kind, int index) {
    return switch (kind) {
      'chorus' => 'Chorus',
      'verse' => 'Verse',
      'bridge' => 'Bridge',
      'tab' => 'Tab',
      _ => '${index + 1}',
    };
  }
}
