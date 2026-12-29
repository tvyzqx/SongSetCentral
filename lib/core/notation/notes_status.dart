import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Lies over the notes until they are drawn: first quietly busy, or, when it
/// did not work, what to do. [code] says why, for a report.
class NotesStatus extends StatelessWidget {
  const NotesStatus({
    super.key,
    required this.dark,
    this.code,
    required this.onRetry,
  });

  final bool dark;

  /// Null = still drawing.
  final String? code;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ink = dark ? Colors.white : Colors.black87;
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: ink);
    return ColoredBox(
      color: dark ? Colors.black : Colors.white,
      child: LayoutBuilder(
        builder: (context, box) {
          // The engraver of a song book is only a few pixels large.
          if (box.maxWidth < 80 || box.maxHeight < 60) {
            return const SizedBox.expand();
          }
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppTokens.space12),
              child: Semantics(
                liveRegion: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: code == null
                      ? [
                          const SizedBox.square(
                            dimension: 28,
                            child: CircularProgressIndicator(strokeWidth: 3),
                          ),
                          const SizedBox(height: AppTokens.space8),
                          Text(l10n.notesDrawing, style: style),
                        ]
                      : [
                          Text(l10n.notesFailed,
                              textAlign: TextAlign.center, style: style),
                          const SizedBox(height: AppTokens.space8),
                          FilledButton.icon(
                            onPressed: onRetry,
                            icon: const Icon(LucideIcons.refreshCw, size: 18),
                            label: Text(l10n.notesRetry),
                          ),
                          const SizedBox(height: AppTokens.space4),
                          Text(l10n.notesCode(code!),
                              textAlign: TextAlign.center,
                              style: style?.copyWith(fontSize: 12)),
                        ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
