import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/widgets/motion.dart';

void main() {
  const child = SizedBox.shrink();

  testWidgets('reduce motion: motionEnabled is false and entrance is a no-op',
      (tester) async {
    late bool enabled;
    late Widget entranceResult;
    late Widget popResult;

    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: Builder(builder: (context) {
        enabled = motionEnabled(context);
        entranceResult = child.entrance(context);
        popResult = child.popIn(context);
        return const SizedBox.shrink();
      }),
    ));

    expect(enabled, isFalse);
    expect(identical(entranceResult, child), isTrue);
    expect(identical(popResult, child), isTrue);
  });

  testWidgets('motion on: motionEnabled is true and entrance wraps the widget',
      (tester) async {
    late bool enabled;
    late Widget entranceResult;

    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(disableAnimations: false),
      child: Builder(builder: (context) {
        enabled = motionEnabled(context);
        entranceResult = child.entrance(context);
        return const SizedBox.shrink();
      }),
    ));

    expect(enabled, isTrue);
    expect(identical(entranceResult, child), isFalse);
  });
}
