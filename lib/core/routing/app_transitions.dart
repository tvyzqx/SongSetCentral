import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Builds the [CustomTransitionPage] used for every pushed route.
///
/// [reduceMotion] (the caller passes `MediaQuery.disableAnimations`, which
/// `app.dart` feeds from both the OS and the in-app reduce-motion setting)
/// makes the page appear instantly. Otherwise a gentle fade, plus a slight
/// upward slide for in-place pushes — skipped for [fullscreen] routes (Stage
/// Mode, the loop player, the setlist runner) where a clean cross-fade reads
/// better. Kept free of `BuildContext`/`GoRouterState` so it is unit-testable.
CustomTransitionPage<void> appTransitionPage({
  required LocalKey key,
  required bool reduceMotion,
  required Widget child,
  bool fullscreen = false,
}) {
  return CustomTransitionPage<void>(
    key: key,
    transitionDuration:
        reduceMotion ? Duration.zero : const Duration(milliseconds: 240),
    reverseTransitionDuration:
        reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (reduceMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final faded = FadeTransition(opacity: curved, child: child);
      if (fullscreen) return faded;
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.025),
          end: Offset.zero,
        ).animate(curved),
        child: faded,
      );
    },
    child: child,
  );
}
