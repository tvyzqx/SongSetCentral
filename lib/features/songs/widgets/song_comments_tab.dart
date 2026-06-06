import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Discussion thread for a song: free-form notes and questions that can be
/// marked resolved. Anchoring to specific sections/lines arrives with the
/// collaborative editor; for now comments live at song scope.
class SongCommentsTab extends ConsumerWidget {
  const SongCommentsTab({super.key, required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final commentsAsync = ref.watch(songCommentsProvider(songId));

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'commentFab',
        onPressed: () => _addComment(context, ref),
        icon: const Icon(LucideIcons.messageSquarePlus),
        label: Text(l10n.commentAdd),
      ),
      body: commentsAsync.when(
        loading: () => const LoadingState(),
        error: (_, _) => const ErrorState(),
        data: (comments) {
          if (comments.isEmpty) {
            return EmptyState(
              icon: LucideIcons.messageSquare,
              title: l10n.commentsEmpty,
              actionLabel: l10n.commentAdd,
              onAction: () => _addComment(context, ref),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
                AppTokens.space16, AppTokens.space12, AppTokens.space16, 96),
            itemCount: comments.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppTokens.space12),
            itemBuilder: (context, i) =>
                _CommentCard(songId: songId, comment: comments[i]),
          );
        },
      ),
    );
  }

  Future<void> _addComment(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final l10n = context.l10n;
    final body = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.commentAdd),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: null,
          minLines: 3,
          decoration: InputDecoration(hintText: l10n.commentHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(l10n.songSave),
          ),
        ],
      ),
    );
    if (body == null || body.isEmpty) return;
    await ref
        .read(songRepositoryProvider)
        .addComment(songId: songId, body: body);
  }
}

class _CommentCard extends ConsumerWidget {
  const _CommentCard({required this.songId, required this.comment});

  final String songId;
  final SongComment comment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final repo = ref.read(songRepositoryProvider);
    final resolved = comment.resolved;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                resolved ? LucideIcons.checkCircle2 : LucideIcons.messageSquare,
                size: 18,
                color: resolved
                    ? context.palette.success
                    : theme.colorScheme.primary,
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Text(
                  comment.body,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    decoration:
                        resolved ? TextDecoration.lineThrough : null,
                    color: resolved ? context.palette.muted : null,
                  ),
                ),
              ),
              IconButton(
                tooltip: context.l10n.a11yDelete,
                visualDensity: VisualDensity.compact,
                icon: const Icon(LucideIcons.trash2, size: 18),
                onPressed: () => repo.deleteComment(comment.id),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          Row(
            children: [
              if (comment.createdAt != null)
                Text(
                  _formatDate(comment.createdAt!),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: context.palette.muted),
                ),
              const Spacer(),
              TextButton.icon(
                onPressed: () =>
                    repo.setCommentResolved(comment.id, !resolved),
                icon: Icon(
                  resolved ? LucideIcons.rotateCcw : LucideIcons.check,
                  size: 15,
                ),
                label: Text(
                  resolved ? l10n.commentReopen : l10n.commentResolve,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _formatDate(DateTime dt) {
    final l = dt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
  }
}
