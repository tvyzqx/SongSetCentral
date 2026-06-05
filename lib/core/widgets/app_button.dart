import 'package:flutter/material.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';

/// Primary call-to-action button with gradient fill and ghost variant.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.expand = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool expand;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isGhost = variant == AppButtonVariant.ghost;
    final gradient = switch (variant) {
      AppButtonVariant.primary => AppTokens.primaryGradient,
      AppButtonVariant.accent => AppTokens.accentGradient,
      AppButtonVariant.danger => AppGradients.buttonDanger,
      AppButtonVariant.ghost => null,
    };
    final enabled = onPressed != null && !loading;

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          )
        else if (icon != null) ...[
          Icon(icon, size: 18, color: isGhost ? theme.colorScheme.primary : Colors.white),
          const SizedBox(width: AppTokens.space8),
        ],
        if (!loading)
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: isGhost ? theme.colorScheme.primary : Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );

    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppTokens.radiusM),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTokens.radiusM),
          onTap: enabled ? onPressed : null,
          child: Ink(
            decoration: BoxDecoration(
              gradient: isGhost ? null : gradient,
              borderRadius: BorderRadius.circular(AppTokens.radiusM),
              border: isGhost
                  ? Border.all(color: theme.colorScheme.primary, width: 1.4)
                  : null,
              boxShadow: isGhost ? null : AppTokens.shadowGlow,
            ),
            child: Padding(padding: AppTokens.paddingButton, child: content),
          ),
        ),
      ),
    );
  }
}
