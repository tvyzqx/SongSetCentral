import 'package:flutter/material.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// What to do with songs a group has already.
enum SameSongs {
  /// The group keeps its own; the given ones are not needed.
  take,

  /// The group gets them as well and has them twice.
  give,
}

/// Asks once for all of them. [found] is "title (group)"; null = cancelled.
Future<SameSongs?> askSameSongs(BuildContext context, List<String> found) {
  final l10n = context.l10n;
  return showDialog<SameSongs>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.sameTitle),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final f in found) Text('• $f'),
              const SizedBox(height: AppTokens.space12),
              Text(l10n.sameHint),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.songCancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, SameSongs.give),
          child: Text(l10n.sameGive),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, SameSongs.take),
          child: Text(l10n.sameTake),
        ),
      ],
    ),
  );
}
