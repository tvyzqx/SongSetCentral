import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/chord_grips.dart';
import 'package:songsetcentral/core/music/chord_settings.dart';
import 'package:songsetcentral/core/music/chord_tones.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/features/chords/chord_sheet.dart';
import 'package:songsetcentral/features/chords/grip_view.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Chords to look up, both ways: from the name to the grip, and from the grip
/// to the name.
class ChordsScreen extends StatelessWidget {
  const ChordsScreen({super.key, this.reverse = false});

  /// Opens with the way from the grip to the name.
  final bool reverse;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 2,
      initialIndex: reverse ? 1 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.chordsTitle),
        ),
        body: Column(
          children: [
            StudioTabBar(labels: [l10n.chordsTabGrip, l10n.chordsTabName]),
            const Expanded(
              child: TabBarView(
                // Sideways one goes through the grips and along the keys.
                physics: NeverScrollableScrollPhysics(),
                children: [_FromName(), _FromGrip()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _padding = EdgeInsets.fromLTRB(AppTokens.space16, AppTokens.space12,
    AppTokens.space16, AppTokens.space24);

class _FromName extends StatefulWidget {
  const _FromName();

  @override
  State<_FromName> createState() => _FromNameState();
}

class _FromNameState extends State<_FromName>
    with AutomaticKeepAliveClientMixin {
  int _root = 0;
  String _quality = '';
  int? _bass;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    final minor = _quality.startsWith('m') && !_quality.startsWith('maj');
    final name = '${chordRoot(_root, minor: minor)}$_quality'
        '${_bass == null ? '' : '/${noteOfPitchClass(_bass!)}'}';
    final choice = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WrappingChoice<int>(
          segments: [
            for (var n = 0; n < 12; n++)
              ButtonSegment(
                  value: n,
                  label: Text(spelled(chordRoot(n, minor: minor)))),
          ],
          selected: {_root},
          onSelectionChanged: (s) => setState(() {
            _root = s.first;
            if (_bass == _root) _bass = null;
          }),
        ),
        const SizedBox(height: AppTokens.space12),
        DropdownButtonFormField<String>(
          key: const ValueKey('quality'),
          initialValue: _quality,
          isExpanded: true,
          menuMaxHeight: 420,
          decoration: InputDecoration(labelText: l10n.chordsKind),
          items: [
            for (final q in chordQualities)
              DropdownMenuItem(
                value: q,
                child: Text(switch (q) {
                  '' => l10n.chordsMajor,
                  'm' => l10n.chordsMinor,
                  _ => q,
                }),
              ),
          ],
          onChanged: (q) => setState(() => _quality = q!),
        ),
        const SizedBox(height: AppTokens.space12),
        DropdownButtonFormField<int?>(
          key: ValueKey('bass$_root'),
          initialValue: _bass,
          isExpanded: true,
          menuMaxHeight: 420,
          decoration: InputDecoration(labelText: l10n.chordsBass),
          items: [
            DropdownMenuItem(value: null, child: Text(l10n.chordsBassRoot)),
            for (var n = 0; n < 12; n++)
              if (n != _root)
                DropdownMenuItem(
                    value: n, child: Text(spelled(noteOfPitchClass(n)))),
          ],
          onChanged: (n) => setState(() => _bass = n),
        ),
      ],
    );
    return LayoutBuilder(builder: (context, box) {
      if (box.maxWidth < 720) {
        return ListView(padding: _padding, children: [
          choice,
          const SizedBox(height: AppTokens.space20),
          ChordGrips(symbol: name),
        ]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
              child: SingleChildScrollView(padding: _padding, child: choice)),
          Expanded(
            child: SingleChildScrollView(
                padding: _padding, child: ChordGrips(symbol: name)),
          ),
        ],
      );
    });
  }
}

class _FromGrip extends ConsumerStatefulWidget {
  const _FromGrip();

  @override
  ConsumerState<_FromGrip> createState() => _FromGripState();
}

class _FromGripState extends ConsumerState<_FromGrip>
    with AutomaticKeepAliveClientMixin {
  /// For each string what is pressed; a bass can have several notes on one.
  List<Set<int>> _frets = const [];
  int _base = 1;
  final Set<int> _keys = {};
  final Set<BassButton> _buttons = {};

  @override
  bool get wantKeepAlive => true;

  void _clear(ChordInstrument i) {
    _frets = [for (final _ in i.strings) <int>{}];
    _keys.clear();
    _buttons.clear();
    _base = 1;
  }

  List<int> _notes(ChordInstrument i) => switch (i.kind) {
        GripKind.keys => _keys.toList()..sort(),
        GripKind.buttons => ButtonGrip([..._buttons]).notes,
        GripKind.notes => [
            for (final (s, set) in _frets.indexed)
              for (final f in set) i.strings[s] + f,
          ]..sort(),
        _ => [
            for (final (s, set) in _frets.indexed)
              for (final f in set) i.strings[s] + f,
          ],
      };

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: context.palette.muted);
    ref.listen(chordSettingsProvider.select((s) => s.instrument), (_, next) {
      setState(() => _clear(next));
    });
    final (:instrument, :left) = ref.watch(chordSettingsProvider);
    if (_frets.length != instrument.strings.length) _clear(instrument);
    final notes = _notes(instrument);
    final names = chordsOf(notes);
    final chord = names.isEmpty ? null : ChordTones.of(names.first);

    final answer = Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            names.isNotEmpty
                ? spelled(names.first)
                : {for (final n in notes) n % 12}.length < 2
                    ? l10n.chordsSet
                    : l10n.chordsUnknown,
            key: const ValueKey('chordName'),
            style: names.isEmpty
                ? text.titleMedium
                : text.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          if (names.length > 1)
            Text(l10n.chordsAlso([for (final n in names.skip(1)) spelled(n)].join('  ')),
                style: text.bodyMedium),
          if (notes.isNotEmpty)
            Text(
                l10n.chordNotes([
                  for (final pc in {for (final n in notes) n % 12})
                    spelled(chord?.nameOf(pc) ?? noteOfPitchClass(pc)),
                ].join('  ')),
                style: muted),
        ],
      ),
    );

    return ListView(
      padding: _padding,
      children: [
        const Align(
            alignment: Alignment.centerLeft, child: ChordInstrumentButton()),
        const SizedBox(height: AppTokens.space12),
        answer,
        Wrap(
          spacing: AppTokens.space8,
          children: [
            TextButton.icon(
              onPressed: notes.isEmpty
                  ? null
                  : () => playGrip(context, ref, notes, instrument),
              icon: const Icon(LucideIcons.volume2, size: 18),
              label: Text(l10n.chordListen),
            ),
            TextButton.icon(
              onPressed: notes.isEmpty
                  ? null
                  : () => setState(() {
                        final base = _base;
                        _clear(instrument);
                        _base = base;
                      }),
              icon: const Icon(LucideIcons.eraser, size: 18),
              label: Text(l10n.chordsClear),
            ),
          ],
        ),
        if (instrument.hasStrings && instrument.kind != GripKind.bowed)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: l10n.chordsDown,
                onPressed:
                    _base == 1 ? null : () => setState(() => _base--),
                icon: const Icon(LucideIcons.chevronUp),
              ),
              Flexible(child: Text(l10n.chordsFrets(_base, _base + 4))),
              IconButton(
                tooltip: l10n.chordsUp,
                onPressed:
                    _base >= 11 ? null : () => setState(() => _base++),
                icon: const Icon(LucideIcons.chevronDown),
              ),
            ],
          ),
        const SizedBox(height: AppTokens.space8),
        switch (instrument.kind) {
          GripKind.keys => _keyboard(chord),
          GripKind.buttons => _bassButtons(),
          _ => _neck(instrument, chord, left: left),
        },
        const SizedBox(height: AppTokens.space12),
        Text(
          switch (instrument.kind) {
            GripKind.keys || GripKind.buttons => l10n.chordsHintKeys,
            _ => l10n.chordsHintStrings,
          },
          style: muted,
        ),
      ],
    );
  }

  Widget _neck(ChordInstrument i, ChordTones? chord, {required bool left}) {
    final l10n = context.l10n;
    const cell = Size(48, 48);
    final rows = neckRows(i);
    final single = i.kind != GripKind.notes;
    void tap(int s, int f) => setState(() {
          final on = _frets[s].contains(f);
          // One note for each string, on a bass one after the other.
          if (single) _frets[s].clear();
          on ? _frets[s].remove(f) : _frets[s].add(f);
        });

    return _Sideways(
      width: cell.width * i.strings.length,
      child: SizedBox(
        width: cell.width * i.strings.length,
        height: cell.height * (rows + 1),
        child: CustomPaint(
          painter: _Paint(
            (canvas) => paintNeck(
              canvas,
              cell: cell,
              look: GripLook.of(context),
              instrument: i,
              frets: _frets,
              base: _base,
              left: left,
              chord: chord,
              muted: true,
              noteNames: true,
            ),
          ),
          child: Column(
            children: [
              for (var row = 0; row <= rows; row++)
                Row(
                  children: [
                    for (var at = 0; at < i.strings.length; at++)
                      () {
                        final s = left ? i.strings.length - 1 - at : at;
                        final f = row == 0 ? 0 : _base + row - 1;
                        final string = spelled(noteOfPitchClass(i.strings[s] % 12));
                        return _Cell(
                          size: cell,
                          on: _frets[s].contains(f),
                          label: f == 0
                              ? l10n.gripOpen(string)
                              : l10n.gripFret(f, string),
                          onTap: i.drone && s == 0 && f > 0
                              ? null
                              : () => tap(s, f),
                        );
                      }(),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _keyboard(ChordTones? chord) {
    const low = 48, high = 76;
    const white = Size(48, 190);
    final whites = [for (var n = low; n <= high; n++) if (!isBlackKey(n)) n];
    String name(int n) => spelled(noteOfPitchClass(n % 12));
    void tap(int n) => setState(
        () => _keys.contains(n) ? _keys.remove(n) : _keys.add(n));
    return _Sideways(
      width: white.width * whites.length,
      child: SizedBox(
        width: white.width * whites.length,
        height: white.height,
        child: CustomPaint(
          painter: _Paint(
            (canvas) => paintKeys(canvas,
                low: low,
                high: high,
                white: white,
                look: GripLook.of(context),
                pressed: {..._keys},
                chord: chord),
          ),
          child: Stack(
            children: [
              for (final (i, n) in whites.indexed) ...[
                // The black keys above take all of their height.
                Positioned(
                  left: i * white.width,
                  top: white.height * 0.62,
                  child: _Cell(
                    size: Size(white.width, white.height * 0.38),
                    on: _keys.contains(n),
                    label: name(n),
                    onTap: () => tap(n),
                  ),
                ),
                if (n < high && isBlackKey(n + 1))
                  Positioned(
                    left: (i + 0.5) * white.width,
                    top: 0,
                    child: _Cell(
                      size: Size(white.width, white.height * 0.62),
                      on: _keys.contains(n + 1),
                      label: name(n + 1),
                      onTap: () => tap(n + 1),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _bassButtons() {
    const from = -5, to = 6;
    const cell = 48.0;
    final l10n = context.l10n;
    const width = cell * (to - from + 1 + 5 * buttonSlant);
    return _Sideways(
      // C is what one looks for first.
      middle: cell * (0.5 - from + ButtonRow.major.index * buttonSlant),
      width: width,
      child: SizedBox(
        width: width,
        height: cell * 6,
        child: CustomPaint(
          painter: _Paint(
            (canvas) => paintButtons(canvas,
                from: from,
                to: to,
                cell: cell,
                look: GripLook.of(context),
                pressed: {..._buttons}),
          ),
          child: Stack(
            children: [
              for (final row in ButtonRow.values)
                for (var column = from; column <= to; column++)
                  Positioned(
                    left: (column - from + row.index * buttonSlant) * cell,
                    top: row.index * cell,
                    child: () {
                      final b = (column: column, row: row);
                      return _Cell(
                        size: const Size(cell, cell),
                        on: _buttons.contains(b),
                        label: buttonText(l10n, b),
                        onTap: () => setState(() => _buttons.contains(b)
                            ? _buttons.remove(b)
                            : _buttons.add(b)),
                      );
                    }(),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wider than the screen: it can be moved sideways, and starts with [middle]
/// in the middle.
class _Sideways extends StatefulWidget {
  const _Sideways({required this.width, required this.child, this.middle = 0});

  final double width;
  final double middle;
  final Widget child;

  @override
  State<_Sideways> createState() => _SidewaysState();
}

class _SidewaysState extends State<_Sideways> {
  ScrollController? _controller;

  @override
  void didUpdateWidget(_Sideways old) {
    super.didUpdateWidget(old);
    final c = _controller;
    // Another instrument.
    if (old.width != widget.width && c != null && c.hasClients) {
      final view = c.position.viewportDimension;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (c.hasClients) c.jumpTo(_start(view));
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  double _start(double view) => (widget.middle - view / 2)
      .clamp(0, math.max(0, widget.width - view))
      .toDouble();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth >= widget.width) return Center(child: widget.child);
          final c = _controller ??=
              ScrollController(initialScrollOffset: _start(box.maxWidth));
          return Scrollbar(
            controller: c,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: c,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: AppTokens.space12),
              child: widget.child,
            ),
          );
        },
      );
}

/// A place to press: what is seen is drawn below it.
class _Cell extends StatelessWidget {
  const _Cell({
    required this.size,
    required this.on,
    required this.label,
    required this.onTap,
  });

  final Size size;
  final bool on;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
        size: size,
        child: onTap == null
            ? null
            : Semantics(
                button: true,
                selected: on,
                label: label,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(
                        math.min(size.width, size.height) / 2),
                    onTap: onTap,
                  ),
                ),
              ),
      );
}

/// Draws what the state says; the state is new with every build.
class _Paint extends CustomPainter {
  const _Paint(this.draw);

  final void Function(Canvas canvas) draw;

  @override
  void paint(Canvas canvas, Size size) => draw(canvas);

  @override
  bool shouldRepaint(_Paint old) => true;
}
