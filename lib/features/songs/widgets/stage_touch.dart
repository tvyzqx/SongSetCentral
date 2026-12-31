import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'package:songsetcentral/features/songs/widgets/ink_view.dart'
    show inkPenSeen;

/// Fingers on the stage: a tap, a swipe to the side, two fingers to make it
/// larger. Two fingers are followed directly, not as a gesture that has to win
/// against scrolling: whoever moves one finger first would only scroll.
class StageTouch extends StatefulWidget {
  const StageTouch({
    super.key,
    required this.onTap,
    required this.child,
    this.onSwipe,
    this.onPinchStart,
    this.onPinch,
    this.onPinchEnd,
    this.onPan,
    this.drawing = false,
  });

  /// Where, 0..1 from the left.
  final ValueChanged<double> onTap;

  /// 1 = to the left, on; -1 = to the right, back.
  final ValueChanged<int>? onSwipe;

  final VoidCallback? onPinchStart;

  /// How much wider the fingers are than at the start, and the middle of them.
  final void Function(double by, Offset at)? onPinch;
  final VoidCallback? onPinchEnd;

  /// The page below takes the pen, and one finger as long as there is no pen.
  final bool drawing;

  /// One finger moved.
  final ValueChanged<Offset>? onPan;
  final Widget child;

  @override
  State<StageTouch> createState() => _StageTouchState();
}

class _StageTouchState extends State<StageTouch> {
  final _down = <int, Offset>{};
  double? _span;

  /// Two fingers were down: what follows is no tap and no swipe.
  bool _pinched = false;
  double _dx = 0;

  double get _spanNow {
    final [a, b, ...] = _down.values.toList();
    return (a - b).distance;
  }

  Offset get _middle {
    final [a, b, ...] = _down.values.toList();
    return (a + b) / 2;
  }

  void _onDown(PointerDownEvent e) {
    if (widget.drawing && e.kind != PointerDeviceKind.touch) return;
    if (_down.isEmpty) _pinched = false;
    _down[e.pointer] = e.localPosition;
    if (_down.length == 2 && _spanNow > 0) {
      _span = _spanNow;
      _pinched = true;
      widget.onPinchStart?.call();
    }
  }

  void _onMove(PointerMoveEvent e) {
    final before = _down[e.pointer];
    if (before == null) return;
    _down[e.pointer] = e.localPosition;
    if (_span case final span? when _down.length >= 2) {
      widget.onPinch?.call(_spanNow / span, _middle);
    } else if (_down.length == 1 && (!widget.drawing || inkPenSeen.value)) {
      widget.onPan?.call(e.localPosition - before);
    }
  }

  void _onUp(PointerEvent e) {
    _down.remove(e.pointer);
    if (_span != null && _down.length < 2) {
      _span = null;
      widget.onPinchEnd?.call();
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final swipe = widget.onSwipe;
          final Widget child = GestureDetector(
            // Always there, so that the music below stays the same widget.
            excludeFromSemantics: true,
            supportedDevices: const {
              PointerDeviceKind.touch,
              PointerDeviceKind.stylus,
            },
            onHorizontalDragStart: swipe == null ? null : (_) => _dx = 0,
            onHorizontalDragUpdate:
                swipe == null ? null : (d) => _dx += d.delta.dx,
            onHorizontalDragEnd: swipe == null
                ? null
                : (d) {
                    if (_pinched) return;
                    final speed = d.velocity.pixelsPerSecond.dx;
                    final far = _dx.abs() > box.maxWidth * 0.25;
                    final fast = speed.abs() > 300 && speed.sign == _dx.sign;
                    if (far || fast) swipe(_dx < 0 ? 1 : -1);
                  },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // Screen readers have the buttons; one name for the whole page
              // would only stand in the way of the text.
              excludeFromSemantics: true,
              onTapUp: (d) {
                if (!_pinched) widget.onTap(d.localPosition.dx / box.maxWidth);
              },
              child: widget.child,
            ),
          );
          return Listener(
            onPointerDown: _onDown,
            onPointerMove: _onMove,
            onPointerUp: _onUp,
            onPointerCancel: _onUp,
            child: child,
          );
        },
      );
}
