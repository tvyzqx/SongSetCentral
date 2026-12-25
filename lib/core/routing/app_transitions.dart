import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

/// Builds the page of every pushed route.
///
/// On the iPhone and iPad it slides in from the side and goes back by swiping
/// from the edge, like everywhere there. The web app on these devices leaves
/// that to the browser, which has its own swipe.
///
/// [reduceMotion] (the caller passes `MediaQuery.disableAnimations`, which
/// `app.dart` feeds from both the OS and the in-app reduce-motion setting)
/// makes the page appear instantly; swiping back still works. Elsewhere a
/// gentle fade, plus a slight upward slide for in-place pushes — skipped for
/// [fullscreen] routes (Stage Mode, the loop player, the setlist runner) where
/// a clean cross-fade reads better. Kept free of
/// `BuildContext`/`GoRouterState` so it is unit-testable.
Page<void> appTransitionPage({
  required LocalKey key,
  required bool reduceMotion,
  required Widget child,
  bool fullscreen = false,
}) {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
    return SwipeBackPage(key: key, reduceMotion: reduceMotion, child: child);
  }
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

/// A page with the transition of iOS, which one swipes back from the edge.
class SwipeBackPage extends Page<void> {
  const SwipeBackPage({
    required super.key,
    required this.reduceMotion,
    required this.child,
  });

  final bool reduceMotion;
  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => _SwipeBackRoute(this);
}

class _SwipeBackRoute extends PageRoute<void>
    with CupertinoRouteTransitionMixin<void> {
  _SwipeBackRoute(SwipeBackPage page) : super(settings: page);

  // The settings change when the router rebuilds the page.
  SwipeBackPage get _page => settings as SwipeBackPage;

  @override
  Widget buildContent(BuildContext context) => _page.child;

  @override
  String? get title => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration =>
      _page.reduceMotion ? Duration.zero : super.transitionDuration;
}
