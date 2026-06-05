import 'package:flutter/material.dart';

import 'package:songsetcentral/core/theme.dart';

/// Subtle full-screen gradient backdrop that the glass surfaces sit on top of.
/// Adapts to brightness; kept cheap (static gradient) for battery on stage.
class GradientBackground extends StatelessWidget {
  const GradientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: isDark ? AppGradientsDark.background : AppGradients.background,
      ),
      child: child,
    );
  }
}
