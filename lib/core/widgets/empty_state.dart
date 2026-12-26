import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/app_button.dart';
import 'package:songsetcentral/core/widgets/motion.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Friendly placeholder shown when a list/section has no content yet.
///
/// Provide [svgAsset] for a vector illustration inside the gradient badge;
/// otherwise [icon] is drawn.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.svgAsset,
    this.below,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? svgAsset;

  /// Under the button.
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Scrolls where it does not fit: landscape, large text.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTokens.space32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppTokens.space20),
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: svgAsset != null
                  ? SvgPicture.asset(
                      svgAsset!,
                      width: 36,
                      height: 36,
                      colorFilter: const ColorFilter.mode(
                        Colors.white,
                        BlendMode.srcIn,
                      ),
                    )
                  : Icon(icon, size: 36, color: Colors.white),
            ),
            const SizedBox(height: AppTokens.space20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: AppTokens.space8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: context.palette.muted,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppTokens.space24),
              AppButton(
                label: actionLabel!,
                onPressed: onAction,
                icon: Icons.add,
              ),
            ],
            ?below,
          ],
        ).entrance(context),
      ),
    );
  }
}

/// Standard centred loading indicator with a screen-reader label, used for the
/// `loading:` branch of `AsyncValue.when` across the app.
class LoadingState extends StatelessWidget {
  const LoadingState({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final label = message ?? context.l10n.commonLoading;
    return Center(
      child: Semantics(
        label: label,
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            if (message != null) ...[
              const SizedBox(height: AppTokens.space16),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: context.palette.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Friendly error placeholder for the `error:` branch of `AsyncValue.when`.
/// Never surfaces raw exception text to the user; an optional [onRetry] adds a
/// retry button.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, this.message, this.onRetry});

  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    // Scrolls where it does not fit: landscape, large text.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTokens.space32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.alertTriangle,
                size: 40, color: context.palette.warning),
            const SizedBox(height: AppTokens.space16),
            Text(
              message ?? l10n.commonErrorTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppTokens.space8),
            Text(
              l10n.commonErrorMessage,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: context.palette.muted),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppTokens.space20),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(LucideIcons.refreshCw, size: 16),
                label: Text(l10n.commonRetry),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
