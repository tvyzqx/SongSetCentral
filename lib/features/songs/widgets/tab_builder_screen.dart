import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/instrument_tuning.dart';
import 'package:songsetcentral/core/music/tab.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Structured tab editor (Phase 2): a string × column fret grid that renders to
/// aligned ASCII tab and returns a `{start_of_tab}…{end_of_tab}` ChordPro block
/// via `Navigator.pop`. Pops `null` when cancelled. The alignment maths lives in
/// the pure `core/music/tab.dart`.
class TabBuilderScreen extends StatefulWidget {
  const TabBuilderScreen({super.key});

  @override
  State<TabBuilderScreen> createState() => _TabBuilderScreenState();
}

class _TabBuilderScreenState extends State<TabBuilderScreen> {
  static const _maxFret = 24;
  static const _maxColumns = 32;

  // Only string tunings (chromatic has no strings).
  static final _tunings =
      builtInTunings.where((t) => !t.isChromatic).toList(growable: false);

  final _labelController = TextEditingController();

  InstrumentTuning _tuning = tuningGuitarStandard;

  /// Display rows, top = highest string. `_frets[row][col]` is the fret or null.
  late List<List<int?>> _frets;

  int? _selRow;
  int? _selCol;
  bool _justEdited = false;

  @override
  void initState() {
    super.initState();
    _resetGrid(columns: 8);
  }

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  /// Display order: highest string on top (reverse of the low→high tuning).
  List<TuningString> get _displayStrings => _tuning.strings.reversed.toList();

  void _resetGrid({required int columns}) {
    _frets = [
      for (var s = 0; s < _tuning.strings.length; s++)
        List<int?>.filled(columns, null, growable: true),
    ];
    _selRow = null;
    _selCol = null;
    _justEdited = false;
  }

  int get _columns => _frets.isEmpty ? 0 : _frets.first.length;

  void _setTuning(InstrumentTuning t) {
    setState(() {
      _tuning = t;
      _resetGrid(columns: _columns == 0 ? 8 : _columns);
    });
  }

  void _addColumn() {
    if (_columns >= _maxColumns) return;
    setState(() {
      for (final row in _frets) {
        row.add(null);
      }
    });
  }

  void _removeColumn() {
    if (_columns <= 1) return;
    setState(() {
      for (final row in _frets) {
        row.removeLast();
      }
      if (_selCol != null && _selCol! >= _columns) {
        _selRow = null;
        _selCol = null;
      }
    });
  }

  void _select(int row, int col) {
    setState(() {
      _selRow = row;
      _selCol = col;
      _justEdited = false;
    });
  }

  void _digit(int d) {
    final r = _selRow, c = _selCol;
    if (r == null || c == null) return;
    setState(() {
      final cur = _frets[r][c];
      if (_justEdited && cur != null) {
        final combined = cur * 10 + d;
        _frets[r][c] = combined <= _maxFret ? combined : d;
      } else {
        _frets[r][c] = d;
      }
      _justEdited = true;
    });
  }

  void _bump(int delta) {
    final r = _selRow, c = _selCol;
    if (r == null || c == null) return;
    setState(() {
      final next = (_frets[r][c] ?? 0) + delta;
      _frets[r][c] = next.clamp(0, _maxFret);
      _justEdited = false;
    });
  }

  void _clearCell() {
    final r = _selRow, c = _selCol;
    if (r == null || c == null) return;
    setState(() {
      _frets[r][c] = null;
      _justEdited = false;
    });
  }

  String get _ascii => renderTab(
        stringLabels: _displayStrings.map((s) => s.label).toList(),
        rows: _frets,
      );

  void _save() {
    Navigator.of(context)
        .pop(wrapTabChordPro(_ascii, label: _labelController.text));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabBuilderTitle),
        actions: [
          TextButton(
            style: headerButtonStyle,
            onPressed: _save,
            child: Text(l10n.tabBuilderInsert),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: AppTokens.pagePadding,
              children: [
                _tuningSelector(l10n),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: _labelController,
                  decoration: InputDecoration(
                    labelText: l10n.tabBuilderLabel,
                    isDense: true,
                  ),
                ),
                const SizedBox(height: AppTokens.space16),
                _grid(context),
                const SizedBox(height: AppTokens.space12),
                _columnControls(l10n),
                const SizedBox(height: AppTokens.space16),
                _preview(context, l10n),
              ],
            ),
          ),
          _keypad(context, l10n),
        ],
      ),
    );
  }

  Widget _tuningSelector(AppLocalizations l10n) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _tunings.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppTokens.space8),
        itemBuilder: (context, i) {
          final t = _tunings[i];
          return ChoiceChip(
            label: Text(_tuningName(l10n, t)),
            selected: t.id == _tuning.id,
            onSelected: (_) => _setTuning(t),
          );
        },
      ),
    );
  }

  Widget _grid(BuildContext context) {
    final theme = Theme.of(context);
    final labels = _displayStrings;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var r = 0; r < labels.length; r++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  SizedBox(
                    width: 32,
                    child: Text(
                      labels[r].label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  for (var c = 0; c < _columns; c++)
                    _Cell(
                      fret: _frets[r][c],
                      selected: _selRow == r && _selCol == c,
                      onTap: () => _select(r, c),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _columnControls(AppLocalizations l10n) {
    return Row(
      children: [
        OutlinedButton.icon(
          onPressed: _columns >= _maxColumns ? null : _addColumn,
          icon: const Icon(LucideIcons.plus, size: 16),
          label: Text(l10n.tabBuilderAddColumn),
        ),
        const SizedBox(width: AppTokens.space8),
        OutlinedButton.icon(
          onPressed: _columns <= 1 ? null : _removeColumn,
          icon: const Icon(LucideIcons.minus, size: 16),
          label: Text(l10n.tabBuilderRemoveColumn),
        ),
      ],
    );
  }

  Widget _preview(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.tabBuilderPreview,
            style: theme.textTheme.labelMedium
                ?.copyWith(color: context.palette.muted),
          ),
          const SizedBox(height: AppTokens.space8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              _ascii,
              style: const TextStyle(fontFamily: 'monospace', height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _keypad(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final active = _selRow != null && _selCol != null;
    return Material(
      elevation: 8,
      color: theme.colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.space12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!active)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.space8),
                  child: Text(
                    l10n.tabBuilderSelectHint,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: context.palette.muted),
                  ),
                ),
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space8,
                alignment: WrapAlignment.center,
                children: [
                  for (var d = 0; d <= 9; d++)
                    _KeyButton(
                      label: '$d',
                      onPressed: active ? () => _digit(d) : null,
                    ),
                  _KeyButton(
                    icon: LucideIcons.minus,
                    onPressed: active ? () => _bump(-1) : null,
                  ),
                  _KeyButton(
                    icon: LucideIcons.plus,
                    onPressed: active ? () => _bump(1) : null,
                  ),
                  _KeyButton(
                    icon: LucideIcons.eraser,
                    onPressed: active ? _clearCell : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _tuningName(AppLocalizations l10n, InstrumentTuning t) {
    switch (t.id) {
      case 'guitar':
        return l10n.tuningGuitar;
      case 'guitar_drop_d':
        return l10n.tuningGuitarDropD;
      case 'bass':
        return l10n.tuningBass;
      case 'ukulele':
        return l10n.tuningUkulele;
      case 'violin':
        return l10n.tuningViolin;
      default:
        return t.name;
    }
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.fret, required this.selected, required this.onTap});

  final int? fret;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusS),
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? primary.withValues(alpha: 0.18)
                : context.palette.border.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(AppTokens.radiusS),
            border: Border.all(
              color: selected ? primary : context.palette.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Text(
            fret?.toString() ?? '–',
            style: TextStyle(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
              color: fret == null ? context.palette.muted : theme.colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({this.label, this.icon, required this.onPressed});

  final String? label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 44,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusM),
          ),
        ),
        onPressed: onPressed,
        child: icon != null
            ? Icon(icon, size: 18)
            : Text(
                label!,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}
