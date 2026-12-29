import 'package:flutter/material.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/learn/data/learn.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart'
    show noteName;

/// The picture of a card: marked keys of a piano, or places in the bar.
class LearnPicture extends StatelessWidget {
  const LearnPicture(this.card, {super.key});

  final LearnCard card;

  @override
  Widget build(BuildContext context) {
    final keys = [for (final k in keysPic(card.pic)) learnMidi(k)];
    if (keys.isNotEmpty) {
      return Semantics(
        image: true,
        label: [for (final k in keys) noteName(k)].join(', '),
        child: SizedBox(
          height: 120,
          width: double.infinity,
          child: CustomPaint(
              painter: _Keys(keys, Theme.of(context).colorScheme)),
        ),
      );
    }
    final beat = beatPic(card.pic);
    return beat == null
        ? const SizedBox.shrink()
        : _Beat(beat: beat, legend: card.legend);
  }
}

class _Keys extends CustomPainter {
  _Keys(this.marked, this.colors);

  final List<int> marked;
  final ColorScheme colors;

  static bool _black(int midi) => const {1, 3, 6, 8, 10}.contains(midi % 12);

  @override
  void paint(Canvas canvas, Size size) {
    var low = marked.reduce((a, b) => a < b ? a : b);
    var high = marked.reduce((a, b) => a > b ? a : b);
    low -= low % 12;
    high += 11 - high % 12;
    // Up to the C that ends a scale, not a whole octave for it.
    if (marked.every((m) => m <= high - 11)) high -= 11;
    final whites = [for (var m = low; m <= high; m++) if (!_black(m)) m];
    final width = (size.width / whites.length).clamp(0.0, 46.0);
    final left = (size.width - width * whites.length) / 2;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0xFF5B5048);
    void key(int midi, Rect box, Color plain) {
      final shape = RRect.fromRectAndCorners(box,
          bottomLeft: const Radius.circular(4),
          bottomRight: const Radius.circular(4));
      canvas
        ..drawRRect(
            shape,
            Paint()
              ..color = marked.contains(midi) ? AppColors.gold : plain)
        ..drawRRect(shape, line);
      if (!marked.contains(midi)) return;
      final p = TextPainter(
        text: TextSpan(
          text: noteName(midi).replaceAll(RegExp(r'\d'), ''),
          style: const TextStyle(
              color: AppColors.ink, fontSize: 14, fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas, Offset(box.center.dx - p.width / 2, box.bottom - 24));
      p.dispose();
    }

    for (final (i, m) in whites.indexed) {
      key(m, Rect.fromLTWH(left + i * width, 0, width, size.height),
          const Color(0xFFFFFDF9));
    }
    for (final (i, m) in whites.indexed) {
      if (m + 1 <= high && _black(m + 1)) {
        key(
            m + 1,
            Rect.fromLTWH(left + (i + 1) * width - width * 0.3, 0, width * 0.6,
                size.height * 0.6),
            const Color(0xFF241D14));
      }
    }
  }

  @override
  bool shouldRepaint(_Keys old) => old.marked != marked;
}

class _Beat extends StatelessWidget {
  const _Beat({required this.beat, required this.legend});

  final BeatPic beat;
  final List<String> legend;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // "1 + 2 + …" for eighths, "1 2 3 4" for quarters.
    String name(int i) =>
        beat.slots == 8 ? (i.isEven ? '${i ~/ 2 + 1}' : '+') : '${i + 1}';
    Widget mark(bool first, double size) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: first ? BoxShape.circle : BoxShape.rectangle,
            color: first ? scheme.primary : AppColors.gold,
            borderRadius: first ? null : BorderRadius.circular(4),
          ),
        );
    final rows = [
      (true, beat.first),
      if (beat.second.isNotEmpty) (false, beat.second),
    ];
    return Semantics(
      image: true,
      label: [
        for (final (i, (_, places)) in rows.indexed)
          '${legend.elementAtOrNull(i) ?? ''}: '
              '${[for (final p in places) name(p - 1)].join(', ')}',
      ].join('; '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < beat.slots; i++)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    padding:
                        const EdgeInsets.symmetric(vertical: AppTokens.space8),
                    decoration: BoxDecoration(
                      color: context.palette.surfaceAlt,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: context.palette.border),
                    ),
                    child: Column(
                      children: [
                        Text(name(i),
                            textScaler: MediaQuery.textScalerOf(context)
                                .clamp(maxScaleFactor: 1.4),
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        for (final (first, places) in rows)
                          SizedBox(
                            height: 26,
                            child: Center(
                              child: places.contains(i + 1)
                                  ? mark(first, 18)
                                  : null,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space16,
            runSpacing: AppTokens.space4,
            children: [
              for (final (i, (first, _)) in rows.indexed)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    mark(first, 14),
                    const SizedBox(width: AppTokens.space8),
                    Flexible(child: Text(legend.elementAtOrNull(i) ?? '')),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
