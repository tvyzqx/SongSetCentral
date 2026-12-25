import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:songsetcentral/core/routing/app_transitions.dart';

void main() {
  const key = ValueKey('page');
  const child = SizedBox.shrink();

  test('reduce motion → instant (zero-duration) page', () {
    final page = appTransitionPage(
      key: key,
      reduceMotion: true,
      child: child,
    ) as CustomTransitionPage<void>;
    expect(page.transitionDuration, Duration.zero);
    expect(page.reverseTransitionDuration, Duration.zero);
    expect(page.child, same(child));
  });

  test('motion on → animated page with non-zero durations', () {
    final page = appTransitionPage(
      key: key,
      reduceMotion: false,
      child: child,
    ) as CustomTransitionPage<void>;
    expect(page.transitionDuration, greaterThan(Duration.zero));
    expect(page.reverseTransitionDuration, greaterThan(Duration.zero));
  });

  test('fullscreen flag still produces a page (cross-fade variant)', () {
    final page = appTransitionPage(
      key: key,
      reduceMotion: false,
      child: child,
      fullscreen: true,
    );
    expect(page, isA<CustomTransitionPage<void>>());
    expect(page.key, key);
  });
}
