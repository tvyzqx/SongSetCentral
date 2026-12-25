import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:songsetcentral/core/styles/tokens.dart';

/// Frosted-glass surface used across the app. Sits on top of the animated
/// gradient background to create the "Spotlight" depth.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.blur = 14,
    this.opacity = 0.6,
    this.borderRadius,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double blur;
  final double opacity;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = borderRadius ?? BorderRadius.circular(AppTokens.radiusL);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = theme.colorScheme.primary
        .withValues(alpha: isDark ? 0.28 : 0.16);

    final card = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding ?? const EdgeInsets.all(AppTokens.space16),
          decoration: BoxDecoration(
            borderRadius: radius,
            color: theme.colorScheme.surface.withValues(alpha: opacity),
            border: Border.all(color: borderColor),
          ),
          child: child,
        ),
      ),
    );

    if (onTap == null) return card;
    // Announced as one button with the texts inside; buttons in the card keep
    // their own.
    return Semantics(
      container: true,
      button: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(borderRadius: radius, onTap: onTap, child: card),
      ),
    );
  }
}
