import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Whether entrance/transition animations should play. Honors the OS *and* the
/// in-app reduce-motion setting — `app.dart` mirrors both into
/// `MediaQuery.disableAnimations`, so a single check covers them.
bool motionEnabled(BuildContext context) =>
    !MediaQuery.of(context).disableAnimations;

/// Tasteful, reduce-motion-aware entrance animations.
extension MotionX on Widget {
  /// A gentle fade + slight upward slide as content appears. Pass [index] for a
  /// short staggered reveal across a small set of items (capped so it never
  /// crawls). Returns the widget untouched when reduced motion is requested, so
  /// callers can apply it unconditionally.
  Widget entrance(BuildContext context, {int index = 0}) {
    if (!motionEnabled(context)) return this;
    final delay = Duration(milliseconds: index.clamp(0, 8) * 45);
    return animate()
        .fadeIn(duration: 220.ms, delay: delay)
        .slideY(
          begin: 0.06,
          end: 0,
          duration: 260.ms,
          delay: delay,
          curve: Curves.easeOutCubic,
        );
  }

  /// A soft scale + fade, for hero affordances like a FAB.
  Widget popIn(BuildContext context) {
    if (!motionEnabled(context)) return this;
    return animate().fadeIn(duration: 200.ms).scale(
          begin: const Offset(0.9, 0.9),
          end: const Offset(1, 1),
          duration: 260.ms,
          curve: Curves.easeOutBack,
        );
  }
}
