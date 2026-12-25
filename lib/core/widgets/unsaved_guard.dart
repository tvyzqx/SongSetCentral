import 'package:flutter/material.dart';

import 'package:songsetcentral/l10n/l10n.dart';

/// Asks before a form with unsaved input is left by the back arrow or the
/// system's back; swiping back does nothing then. Saving closes the page with
/// `Navigator.pop`, which is not asked about.
class UnsavedGuard extends StatelessWidget {
  const UnsavedGuard({
    super.key,
    required this.changed,
    required this.child,
    this.fields = const [],
  });

  /// Whether something would be lost now.
  final bool Function() changed;

  /// Input that changes without a rebuild of the page.
  final Iterable<Listenable> fields;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge(fields),
        child: child,
        builder: (context, child) => PopScope(
          canPop: !changed(),
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            final navigator = Navigator.of(context);
            if (await _discard(context) && navigator.mounted) navigator.pop();
          },
          child: child!,
        ),
      );

  static Future<bool> _discard(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.unsavedTitle),
          content: Text(context.l10n.unsavedBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.unsavedDiscard),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.unsavedStay),
            ),
          ],
        ),
      ) ??
      false;
}
