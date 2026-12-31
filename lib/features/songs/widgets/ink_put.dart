import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/ink_stamps.dart';
import 'package:songsetcentral/features/songs/widgets/ink_view.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

String inkWeightName(AppLocalizations l10n, InkWeight weight) =>
    switch (weight) {
      InkWeight.thin => l10n.inkThin,
      InkWeight.middle => l10n.inkMiddle,
      InkWeight.thick => l10n.inkThick,
    };

/// What screen readers say for a stamp; those that are words or numbers say
/// themselves.
String inkStampName(AppLocalizations l10n, String stamp) => switch (stamp) {
      'cresc' => 'Crescendo',
      'dim' => 'Diminuendo',
      'accent' => l10n.stampAccent,
      'tenuto' => 'Tenuto',
      'staccato' => 'Staccato',
      'fermata' => l10n.stampFermata,
      'breath' => l10n.stampBreath,
      'caesura' => l10n.stampCaesura,
      'upbow' => l10n.stampUpbow,
      'downbow' => l10n.stampDownbow,
      'sharp' => l10n.stampSharp,
      'flat' => l10n.stampFlat,
      'natural' => l10n.stampNatural,
      'segno' => 'Segno',
      'coda' => 'Coda',
      'twice' => l10n.stampTwice,
      'look' => l10n.stampLook,
      'circle' => l10n.stampCircle,
      'star' => l10n.stampStar,
      'check' => l10n.stampCheck,
      _ => stamp,
    };

/// A stamp in the size of an icon.
class InkStampIcon extends StatelessWidget {
  const InkStampIcon(this.stamp, {super.key, this.size = 24, this.color});

  final String stamp;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _StampPainter(
            stamp, color ?? Theme.of(context).colorScheme.onSurface),
      );
}

class _StampPainter extends CustomPainter {
  const _StampPainter(this.stamp, this.color);

  final String stamp;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Twice as wide as the others.
    final wide = stamp == 'cresc' || stamp == 'dim';
    paintStamp(canvas, stamp, size.center(Offset.zero),
        size.height * (wide ? 0.5 : 1), color);
  }

  @override
  bool shouldRepaint(_StampPainter old) =>
      old.stamp != stamp || old.color != color;
}

/// The three pens a stamp or text can have, and three sizes.
class _Look extends StatelessWidget {
  const _Look({
    required this.color,
    required this.weight,
    required this.onColor,
    required this.onWeight,
  });

  final InkTool color;
  final InkWeight weight;
  final ValueChanged<InkTool> onColor;
  final ValueChanged<InkWeight> onWeight;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = {
      InkTool.red: l10n.inkRed,
      InkTool.blue: l10n.inkBlue,
      InkTool.black: l10n.inkBlack,
    };
    final ring = BorderSide(
        width: 2, color: Theme.of(context).colorScheme.onSurface);
    return Wrap(
      spacing: AppTokens.space12,
      runSpacing: AppTokens.space8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final MapEntry(key: c, value: name) in names.entries)
              IconButton(
                tooltip: name,
                isSelected: c == color,
                style: IconButton.styleFrom(
                  // On paper, or black is lost in the dark.
                  backgroundColor: Colors.white,
                  side: c == color
                      ? const BorderSide(width: 3, color: AppColors.gold)
                      : null,
                ),
                icon: Icon(Icons.circle, color: inkColor(c)),
                onPressed: () => onColor(c),
              ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final w in InkWeight.values)
              IconButton(
                tooltip: inkWeightName(l10n, w),
                isSelected: w == weight,
                style: IconButton.styleFrom(side: w == weight ? ring : null),
                icon: Text('A',
                    style: TextStyle(
                        fontSize: 12 + 5.0 * w.index,
                        fontWeight: FontWeight.w600)),
                onPressed: () => onWeight(w),
              ),
          ],
        ),
      ],
    );
  }
}

/// Chooses the stamp a tap puts on the page, its colour and size.
Future<void> showInkStamps(BuildContext context, InkTarget target) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => _Stamps(target),
    );

class _Stamps extends ConsumerWidget {
  const _Stamps(this.target);

  final InkTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final ink = ref.watch(inkProvider(target));
    final notifier = ref.read(inkProvider(target).notifier);
    final color = inkColorOf(ink.tool);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
          AppTokens.space12, 0, AppTokens.space12, AppTokens.space20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Look(
            color: color,
            weight: ink.weight,
            onColor: (c) => notifier.put(stamp: ink.stamp, color: c),
            onWeight: notifier.weigh,
          ),
          const SizedBox(height: AppTokens.space12),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (final s in inkStamps)
                IconButton(
                  tooltip: inkStampName(l10n, s),
                  isSelected: ink.mode == InkMode.stamp && ink.stamp == s,
                  style: IconButton.styleFrom(
                    fixedSize: const Size.square(56),
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      width: ink.mode == InkMode.stamp && ink.stamp == s
                          ? 3
                          : 1,
                      color: ink.mode == InkMode.stamp && ink.stamp == s
                          ? Theme.of(context).colorScheme.primary
                          : const Color(0x33000000),
                    ),
                  ),
                  icon: InkStampIcon(s, size: 30, color: inkColor(color)),
                  onPressed: () {
                    notifier.put(stamp: s, color: color);
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          Text(l10n.inkStampsHint,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Asks for a text and puts it on [page], or changes [old].
Future<void> writeInkText(
  BuildContext context,
  WidgetRef ref,
  InkTarget target, {
  required int page,
  required double x,
  required double y,
  InkStroke? old,
}) async {
  final notifier = ref.read(inkProvider(target).notifier);
  final ink = ref.read(inkProvider(target));
  final next = await showDialog<({String text, InkTool color, InkWeight weight})>(
    context: context,
    builder: (_) => _TextDialog(
      text: old?.text ?? '',
      color: inkColorOf(old?.tool ?? ink.tool),
      weight: old == null
          ? ink.weight
          : InkWeight.values.firstWhere((w) => w.size == old.size,
              orElse: () => InkWeight.middle),
    ),
  );
  if (next == null || !context.mounted) return;
  final text = next.text.trim();
  if (text.isEmpty) {
    if (old != null) notifier.remove(old);
    return;
  }
  final stroke = InkStroke.at(
    old?.points[0] ?? x,
    old?.points[1] ?? y,
    anchor: page,
    tool: next.color,
    text: text,
    size: next.weight.size,
  );
  old == null ? notifier.add(stroke) : notifier.swap(old, stroke);
  notifier
    ..put(color: next.color)
    ..weigh(next.weight);
}

class _TextDialog extends StatefulWidget {
  const _TextDialog(
      {required this.text, required this.color, required this.weight});

  final String text;
  final InkTool color;
  final InkWeight weight;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _text = TextEditingController(text: widget.text);
  late InkTool _color = widget.color;
  late InkWeight _weight = widget.weight;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _close(String text) => Navigator.pop(
      context, (text: text, color: _color, weight: _weight));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.inkText),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _text,
            autofocus: true,
            minLines: 1,
            maxLines: 4,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
          ),
          _Look(
            color: _color,
            weight: _weight,
            onColor: (c) => setState(() => _color = c),
            onWeight: (w) => setState(() => _weight = w),
          ),
        ],
      ),
      actions: [
        if (widget.text.isNotEmpty)
          TextButton(
              onPressed: () => _close(''), child: Text(l10n.pagesRemove)),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel)),
        FilledButton(
            onPressed: () => _close(_text.text), child: Text(l10n.splitTake)),
      ],
    );
  }
}
