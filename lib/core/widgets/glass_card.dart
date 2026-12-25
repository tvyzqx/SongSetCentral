import 'package:flutter/material.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';

/// The card of the app: a flat surface with a fine outline.
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.padding, this.onTap});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: padding ?? const EdgeInsets.all(AppTokens.space16),
      child: child,
    );
    final card = Material(
      color: Theme.of(context).colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusL),
        side: BorderSide(color: context.palette.border),
      ),
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
    if (onTap == null) return card;
    // Announced as one button with the texts inside; buttons in the card keep
    // their own.
    return Semantics(container: true, button: true, child: card);
  }
}
