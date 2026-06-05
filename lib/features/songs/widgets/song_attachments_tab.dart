import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Lists files/links attached to a song and lets the user add or remove them.
/// (Full offline caching/sync of binaries arrives in Phase 8.)
class SongAttachmentsTab extends ConsumerWidget {
  const SongAttachmentsTab({super.key, required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final attachmentsAsync = ref.watch(songAttachmentsProvider(songId));

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'attachmentFab',
        onPressed: () => _showAddSheet(context, ref),
        icon: const Icon(LucideIcons.paperclip),
        label: Text(l10n.attachmentAdd),
      ),
      body: attachmentsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              icon: LucideIcons.paperclip,
              title: l10n.attachmentsEmpty,
              actionLabel: l10n.attachmentAdd,
              onAction: () => _showAddSheet(context, ref),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
                AppTokens.space16, AppTokens.space12, AppTokens.space16, 96),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppTokens.space12),
            itemBuilder: (context, i) {
              final a = items[i];
              return GlassCard(
                onTap: () => _open(a),
                child: Row(
                  children: [
                    Icon(_iconFor(a.kind),
                        color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: AppTokens.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.title ?? a.remoteUrl ?? a.localPath ?? a.kind,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          Text(a.kind,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: context.palette.muted)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(LucideIcons.trash2, size: 18),
                      onPressed: () => ref
                          .read(songRepositoryProvider)
                          .deleteAttachment(a.id),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  static IconData _iconFor(String kind) => switch (kind) {
        'pdf' => LucideIcons.fileText,
        'audio' => LucideIcons.music,
        'midi' => LucideIcons.music2,
        'video' => LucideIcons.video,
        'image' => LucideIcons.image,
        'link' => LucideIcons.link,
        _ => LucideIcons.file,
      };

  Future<void> _open(SongAttachment a) async {
    final url = a.remoteUrl;
    if (url != null && url.isNotEmpty) {
      final uri = Uri.tryParse(url);
      if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _showAddSheet(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.file),
              title: Text(l10n.attachmentAdd),
              onTap: () async {
                Navigator.pop(context);
                await _pickFile(ref);
              },
            ),
            ListTile(
              leading: const Icon(LucideIcons.link),
              title: Text(l10n.attachmentAddLink),
              onTap: () async {
                Navigator.pop(context);
                await _addLink(context, ref);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFile(WidgetRef ref) async {
    final result = await FilePicker.pickFiles();
    final file = result?.files.singleOrNull;
    if (file == null || file.path == null) return;
    await ref.read(songRepositoryProvider).addAttachment(
          songId: songId,
          kind: _kindFromExtension(file.extension),
          title: file.name,
          localPath: file.path,
          sizeBytes: file.size,
        );
  }

  Future<void> _addLink(BuildContext context, WidgetRef ref) async {
    final urlCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.attachmentAddLink),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: InputDecoration(labelText: l10n.fieldTitle),
            ),
            const SizedBox(height: AppTokens.space8),
            TextField(
              controller: urlCtrl,
              autofocus: true,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(labelText: l10n.attachmentLinkUrl),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.songSave),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final url = urlCtrl.text.trim();
    if (url.isEmpty) return;
    await ref.read(songRepositoryProvider).addAttachment(
          songId: songId,
          kind: 'link',
          title: titleCtrl.text.trim().isEmpty ? url : titleCtrl.text.trim(),
          remoteUrl: url,
        );
  }

  static String _kindFromExtension(String? ext) {
    final e = ext?.toLowerCase() ?? '';
    if (['pdf'].contains(e)) return 'pdf';
    if (['mp3', 'wav', 'm4a', 'aac', 'flac', 'ogg'].contains(e)) return 'audio';
    if (['mid', 'midi'].contains(e)) return 'midi';
    if (['mp4', 'mov', 'avi', 'mkv'].contains(e)) return 'video';
    if (['png', 'jpg', 'jpeg', 'gif', 'webp', 'heic'].contains(e)) return 'image';
    return 'pdf';
  }
}
