import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/features/groups/report_dialog.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/sync_engine.dart' show PlainTable;
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/unsaved_guard.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/conflict_card.dart';
import 'package:songsetcentral/features/groups/data/board.dart';
import 'package:songsetcentral/features/groups/group_screen.dart'
    show confirmDialog;
import 'package:songsetcentral/l10n/l10n.dart';

/// The board of a group: what its leaders announce. No chat: the others read
/// and say that they did.
class BoardView extends ConsumerWidget {
  const BoardView({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final leads = ref.watch(leadsGroupProvider(groupId));
    final posts = ref.watch(boardProvider(groupId));
    void write() => context.push('/collaborate/group/$groupId/post');
    if (posts.isLoading && !posts.hasValue) return const LoadingState();
    final list = posts.value ?? const <BoardPost>[];
    if (list.isEmpty) {
      return EmptyState(
        icon: LucideIcons.megaphone,
        title: l10n.boardEmpty,
        message: leads ? l10n.boardEmptyLeader : null,
        actionLabel: leads ? l10n.boardWrite : null,
        onAction: leads ? write : null,
      );
    }
    return ListView(
      padding: const EdgeInsets.all(AppTokens.space12),
      children: [
        if (!ref.watch(groupWorkProvider(groupId)))
          Padding(
            padding: const EdgeInsets.only(bottom: AppTokens.space12),
            child: Text(l10n.groupNeedsUpdate),
          ),
        if (leads)
          Padding(
            padding: const EdgeInsets.only(bottom: AppTokens.space12),
            child: OutlinedButton.icon(
              onPressed: write,
              icon: const Icon(LucideIcons.megaphone, size: 18),
              label: Text(l10n.boardWrite),
            ),
          ),
        for (final p in list)
          Padding(
            padding: const EdgeInsets.only(bottom: AppTokens.space12),
            child: PostCard(post: p, leads: leads),
          ),
      ],
    );
  }
}

/// One announcement.
class PostCard extends ConsumerWidget {
  const PostCard({super.key, required this.post, required this.leads});

  final BoardPost post;
  final bool leads;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final p = post.post;
    final repo = ref.read(boardRepositoryProvider);
    final muted =
        theme.textTheme.bodySmall?.copyWith(color: context.palette.muted);
    final at = p.postedAt;
    final body = p.body ?? '';
    final reportable = p.serverId != null && p.remoteId != null;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DateConflict(PlainTable.posts, p.id,
              conflictJson: p.conflictJson, syncError: p.syncError),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p.pinned)
                Padding(
                  padding: const EdgeInsets.only(
                      right: AppTokens.space8, top: AppTokens.space4),
                  child: Icon(Icons.push_pin,
                      size: 16,
                      color: theme.colorScheme.tertiary,
                      semanticLabel: l10n.boardPinned),
                ),
              Expanded(
                child: Text(
                  p.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: post.read ? FontWeight.w700 : FontWeight.w800,
                  ),
                ),
              ),
              if (leads || reportable)
                PopupMenuButton<VoidCallback>(
                  tooltip: l10n.menuMore,
                  onSelected: (run) => run(),
                  itemBuilder: (_) => [
                    if (leads) ...[
                      menuItem(
                          () => context.push(
                              '/collaborate/group/${p.workspaceId}/post?post=${p.id}'),
                          LucideIcons.pencil,
                          l10n.boardEdit),
                      menuItem(() async {
                        if (await confirmDialog(context,
                            title: l10n.boardDeleteTitle, body: p.title)) {
                          await repo.delete(p.id);
                        }
                      }, LucideIcons.trash2, l10n.setlistDelete),
                    ],
                    if (reportable)
                      menuItem(
                          () => reportContent(context, ref,
                              serverId: p.serverId!,
                              collection: 'posts',
                              record: p.remoteId!,
                              title: p.title),
                          LucideIcons.flag,
                          l10n.reportContent),
                  ],
                ),
            ],
          ),
          Text(
            [
              if (post.author.isNotEmpty) post.author,
              if (at != null)
                DateFormat.yMMMd(Localizations.localeOf(context).toString())
                    .add_Hm()
                    .format(at),
            ].join(' · '),
            style: muted,
          ),
          if (body.isNotEmpty) ...[
            const SizedBox(height: AppTokens.space8),
            SelectableText(body),
          ],
          const SizedBox(height: AppTokens.space8),
          if (!post.read)
            FilledButton.icon(
              onPressed: () => repo.markRead(p),
              icon: const Icon(LucideIcons.check, size: 18),
              label: Text(l10n.boardMarkRead),
            )
          else if (!leads)
            Row(
              children: [
                Icon(LucideIcons.checkCircle2,
                    size: 16, color: context.palette.success),
                const SizedBox(width: AppTokens.space8),
                Text(l10n.boardIsRead, style: muted),
              ],
            ),
          if (leads && post.readers.length + post.open.length > 0)
            Theme(
              data: theme.copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding:
                    const EdgeInsets.only(bottom: AppTokens.space8),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                expandedAlignment: Alignment.centerLeft,
                title: Text(
                  l10n.boardReadBy(post.readers.length,
                      post.readers.length + post.open.length),
                  style: theme.textTheme.bodyMedium,
                ),
                children: [
                  if (post.readers.isNotEmpty)
                    Text(l10n.boardReadNames(post.readers.join(', '))),
                  if (post.open.isNotEmpty)
                    Text(l10n.boardOpenNames(post.open.join(', '))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Writes or changes an announcement.
class PostEditScreen extends ConsumerStatefulWidget {
  const PostEditScreen({super.key, required this.groupId, this.postId});

  final String groupId;
  final String? postId;

  @override
  ConsumerState<PostEditScreen> createState() => _PostEditScreenState();
}

class _PostEditScreenState extends ConsumerState<PostEditScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  bool _pinned = false;
  Post? _old;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    if (widget.postId != null) _load();
  }

  Future<void> _load() async {
    final list = await ref.read(boardProvider(widget.groupId).future);
    final p = list.where((p) => p.post.id == widget.postId).firstOrNull?.post;
    if (p == null || !mounted) return;
    setState(() {
      _old = p;
      _title.text = p.title;
      _body.text = p.body ?? '';
      _pinned = p.pinned;
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  bool get _changed =>
      !_done &&
      (_title.text != (_old?.title ?? '') ||
          _body.text != (_old?.body ?? '') ||
          _pinned != (_old?.pinned ?? false));

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    final repo = ref.read(boardRepositoryProvider);
    if (_old case final p?) {
      final body = _body.text.trim();
      await repo.change(
        p.id,
        PostsCompanion(
          title: Value(title),
          body: Value(body.isEmpty ? null : body),
          pinned: Value(_pinned),
        ),
      );
    } else {
      await repo.write(widget.groupId,
          title: title, body: _body.text, pinned: _pinned);
    }
    if (!mounted) return;
    setState(() => _done = true);
    // The guard has to see that nothing is open any more.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return UnsavedGuard(
      changed: () => _changed,
      fields: [_title, _body],
      child: Scaffold(
        appBar: AppBar(
          title: Text(
              widget.postId == null ? l10n.boardWrite : l10n.boardEdit),
          actions: [
            ListenableBuilder(
              listenable: _title,
              builder: (context, _) => TextButton(
                style: headerButtonStyle,
                onPressed: _title.text.trim().isEmpty ? null : _save,
                child: HeaderLabel(l10n.songSave),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: AppTokens.pagePadding,
          children: [
            TextField(
              controller: _title,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.fieldTitle),
            ),
            const SizedBox(height: AppTokens.space8),
            TextField(
              controller: _body,
              minLines: 5,
              maxLines: 15,
              maxLength: 5000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.boardText,
                alignLabelWithHint: true,
              ),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _pinned,
              title: Text(l10n.boardPin),
              onChanged: (v) => setState(() => _pinned = v),
            ),
          ],
        ),
      ),
    );
  }
}
