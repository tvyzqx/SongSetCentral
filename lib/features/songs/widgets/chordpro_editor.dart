import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/tab_text.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/chords/chord_sheet.dart';
import 'package:songsetcentral/features/settings/music_card.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_view.dart';
import 'package:songsetcentral/features/songs/widgets/tab_builder_screen.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// ChordPro body editor with a quick-insert toolbar (section labels, chord
/// brackets, comments) and a toggleable live preview. The [controller] is owned
/// by the parent so its text participates in the surrounding form.
class ChordProEditor extends StatefulWidget {
  const ChordProEditor({super.key, required this.controller});

  final TextEditingController controller;

  @override
  State<ChordProEditor> createState() => _ChordProEditorState();
}

class _ChordProEditorState extends State<ChordProEditor> {
  final _focus = FocusNode();
  bool _preview = false;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  /// Inserts [snippet] at the cursor, replacing any selection. [caretBack] pulls
  /// the resulting caret back from the end of the snippet (e.g. land between the
  /// brackets of `[]`). [blockBefore] guarantees the snippet starts on its own
  /// line preceded by a blank line — used for section labels.
  void _insert(String snippet, {int caretBack = 0, bool blockBefore = false}) {
    final ctrl = widget.controller;
    final text = ctrl.text;
    var sel = ctrl.selection;
    if (!sel.isValid) {
      sel = TextSelection.collapsed(offset: text.length);
    }
    var prefix = '';
    if (blockBefore && sel.start > 0) {
      final before = text.substring(0, sel.start);
      if (!before.endsWith('\n\n')) {
        prefix = before.endsWith('\n') ? '\n' : '\n\n';
      }
    }
    final piece = '$prefix$snippet';
    final newText = text.replaceRange(sel.start, sel.end, piece);
    final caret = sel.start + piece.length - caretBack;
    ctrl.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: caret),
    );
    _focus.requestFocus();
    setState(() {});
  }

  /// Inserts [snippet] on its own line (a line-level directive such as a
  /// performance marker must stand alone), leaving the caret after it.
  void _insertOwnLine(String snippet) {
    final ctrl = widget.controller;
    final text = ctrl.text;
    var sel = ctrl.selection;
    if (!sel.isValid) sel = TextSelection.collapsed(offset: text.length);
    final before = text.substring(0, sel.start);
    final lead = before.isNotEmpty && !before.endsWith('\n') ? '\n' : '';
    final piece = '$lead$snippet\n';
    final newText = text.replaceRange(sel.start, sel.end, piece);
    ctrl.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: sel.start + piece.length),
    );
    _focus.requestFocus();
    setState(() {});
  }

  /// Opens the structured tab builder and splices the returned
  /// `{start_of_tab}…{end_of_tab}` block in as its own block.
  Future<void> _insertTab() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const TabBuilderScreen()),
    );
    if (result == null || !mounted) return;
    _insert('$result\n', blockBefore: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.songBody,
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(l10n.editorPreviewHide),
                  icon: const Icon(LucideIcons.pencil, size: 14),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(l10n.editorPreviewShow),
                  icon: const Icon(LucideIcons.eye, size: 14),
                ),
              ],
              selected: {_preview},
              onSelectionChanged: (s) => setState(() => _preview = s.first),
            ),
          ],
        ),
        const EditingNames(),
        const SizedBox(height: AppTokens.space8),
        if (_preview)
          _Preview(text: widget.controller.text)
        else ...[
          _QuickInsertBar(
            onSection: (label) =>
                _insert('$label:\n', blockBefore: true),
            onChord: () => _insert('[]', caretBack: 1),
            onComment: () => _insert('{comment: }', caretBack: 1),
            onDynamics: () => _insertOwnLine('{dynamic: mf}'),
            onRepeat: () => _insertOwnLine('{repeat: 2}'),
            onJump: () => _insertOwnLine('{jump: D.S. al Coda}'),
            onTab: _insertTab,
          ),
          const SizedBox(height: AppTokens.space8),
          TextField(
            controller: widget.controller,
            focusNode: _focus,
            maxLines: null,
            minLines: 10,
            style: monoStyle.copyWith(height: 1.5),
            decoration: InputDecoration(
              hintText: l10n.songBodyHint,
              alignLabelWithHint: true,
            ),
          ),
        ],
      ],
    );
  }
}

/// Horizontal toolbar of one-tap ChordPro snippets.
class _QuickInsertBar extends StatelessWidget {
  const _QuickInsertBar({
    required this.onSection,
    required this.onChord,
    required this.onComment,
    required this.onDynamics,
    required this.onRepeat,
    required this.onJump,
    required this.onTab,
  });

  /// Called with the canonical (English) section label to insert.
  final void Function(String label) onSection;
  final VoidCallback onChord;
  final VoidCallback onComment;
  final VoidCallback onDynamics;
  final VoidCallback onRepeat;
  final VoidCallback onJump;
  final VoidCallback onTab;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Canonical ChordPro labels stay English (the parser recognizes both), only
    // the button captions are localized.
    final sections = <({String label, String canonical})>[
      (label: l10n.secVerse, canonical: 'Verse'),
      (label: l10n.secChorus, canonical: 'Chorus'),
      (label: l10n.secPreChorus, canonical: 'Pre-Chorus'),
      (label: l10n.secBridge, canonical: 'Bridge'),
      (label: l10n.secIntro, canonical: 'Intro'),
      (label: l10n.secOutro, canonical: 'Outro'),
      (label: l10n.secSolo, canonical: 'Solo'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _InsertChip(
            icon: LucideIcons.music,
            label: l10n.editorInsertChord,
            onPressed: onChord,
            tonal: true,
          ),
          _InsertChip(
            icon: LucideIcons.messageSquare,
            label: l10n.editorInsertComment,
            onPressed: onComment,
            tonal: true,
          ),
          _InsertChip(
            icon: LucideIcons.volume2,
            label: l10n.editorInsertDynamics,
            onPressed: onDynamics,
            tonal: true,
          ),
          _InsertChip(
            icon: LucideIcons.repeat,
            label: l10n.editorInsertRepeat,
            onPressed: onRepeat,
            tonal: true,
          ),
          _InsertChip(
            icon: LucideIcons.cornerUpRight,
            label: l10n.editorInsertJump,
            onPressed: onJump,
            tonal: true,
          ),
          _InsertChip(
            icon: LucideIcons.grid,
            label: l10n.editorInsertTab,
            onPressed: onTab,
            tonal: true,
          ),
          const SizedBox(width: AppTokens.space4),
          const _Divider(),
          const SizedBox(width: AppTokens.space4),
          for (final s in sections)
            _InsertChip(
              label: s.label,
              onPressed: () => onSection(s.canonical),
            ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 24,
      color: context.palette.muted.withValues(alpha: 0.3),
    );
  }
}

class _InsertChip extends StatelessWidget {
  const _InsertChip({
    required this.label,
    required this.onPressed,
    this.icon,
    this.tonal = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool tonal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ActionChip(
        avatar: icon == null
            ? const Text('+', style: TextStyle(fontWeight: FontWeight.w800))
            : Icon(icon, size: 15),
        label: Text(label),
        visualDensity: VisualDensity.compact,
        backgroundColor:
            tonal ? theme.colorScheme.tertiary.withValues(alpha: 0.12) : null,
        side: tonal
            ? BorderSide(
                color: theme.colorScheme.tertiary.withValues(alpha: 0.35))
            : null,
        onPressed: onPressed,
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final doc = ChordProDocument.parse(text);
    final hasContent = doc.sections.any((s) => s.lines.isNotEmpty);
    if (!hasContent) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTokens.space24),
        child: Center(
          child: Text(
            context.l10n.songNoSheet,
            style: TextStyle(color: context.palette.muted),
          ),
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(AppTokens.radiusM),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.18),
        ),
      ),
      child: ChordProView(
        document: doc,
        onChord: (c) => showChordSheet(context, c),
      ),
    );
  }
}
