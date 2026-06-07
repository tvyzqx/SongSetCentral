import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/gradient_text.dart';
import 'package:songsetcentral/core/widgets/info_pill.dart';

// Note: full-app boot is covered by integration tests (Phase 10) — unit-testing
// it pulls in google_fonts network fetches and drift stream timers that don't
// settle cleanly under the widget-test harness. Here we cover the self-contained
// core widgets instead.

// Reduce-motion so entrance animations (flutter_animate) are no-ops — keeps
// these content assertions free of pending animation timers.
Widget _wrap(Widget child) => MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Scaffold(body: child),
      ),
    );

void main() {
  testWidgets('EmptyState shows title, message and action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(_wrap(
      EmptyState(
        icon: LucideIcons.music,
        title: 'No songs yet',
        message: 'Add your first song.',
        actionLabel: 'Add song',
        onAction: () => tapped = true,
      ),
    ));

    expect(find.text('No songs yet'), findsOneWidget);
    expect(find.text('Add your first song.'), findsOneWidget);

    await tester.tap(find.text('Add song'));
    expect(tapped, isTrue);
  });

  testWidgets('GradientText renders its text', (tester) async {
    await tester.pumpWidget(_wrap(const GradientText('SongSetCentral')));
    expect(find.text('SongSetCentral'), findsOneWidget);
  });

  testWidgets('InfoPill renders its label', (tester) async {
    await tester.pumpWidget(_wrap(const InfoPill(label: 'G')));
    expect(find.text('G'), findsOneWidget);
  });
}
