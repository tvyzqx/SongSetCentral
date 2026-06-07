import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:songsetcentral/core/audio/waveform_player_view.dart';
import 'package:songsetcentral/core/cache/attachment_cache.dart';
import 'package:songsetcentral/core/media/image_compression.dart';
import 'package:songsetcentral/core/music/midi_file.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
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
        loading: () => const LoadingState(),
        error: (_, _) => const ErrorState(),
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
              final localAudio =
                  a.kind == 'audio' && (a.localPath?.isNotEmpty ?? false);
              final localMidi =
                  a.kind == 'midi' && (a.localPath?.isNotEmpty ?? false);
              return GlassCard(
                onTap: () => _open(a),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(_iconFor(a.kind),
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: AppTokens.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  a.title ??
                                      a.remoteUrl ??
                                      a.localPath ??
                                      a.kind,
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
                        if (localAudio)
                          IconButton(
                            tooltip: l10n.loopOpenAction,
                            icon: const Icon(LucideIcons.repeat, size: 18),
                            onPressed: () => context.push(
                              '/songs/$songId/loop',
                              extra: a.localPath,
                            ),
                          ),
                        _AttachmentCacheControl(attachment: a),
                        IconButton(
                          tooltip: context.l10n.a11yDelete,
                          icon: const Icon(LucideIcons.trash2, size: 18),
                          onPressed: () => ref
                              .read(songRepositoryProvider)
                              .deleteAttachment(a.id),
                        ),
                      ],
                    ),
                    // Inline waveform player for local audio attachments.
                    if (localAudio) ...[
                      const SizedBox(height: AppTokens.space8),
                      WaveformPlayerView(path: a.localPath!),
                    ],
                    // Parsed metadata for local MIDI attachments.
                    if (localMidi) ...[
                      const SizedBox(height: AppTokens.space4),
                      _MidiInfoLine(path: a.localPath!),
                    ],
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
    final kind = _kindFromExtension(file.extension);

    // Compress image attachments to keep storage and (later) sync lean.
    var path = file.path!;
    var size = file.size;
    if (kind == 'image') {
      final compressed = await ImageCompression.toCompressedFile(path);
      if (compressed != null) {
        path = compressed;
        size = await File(compressed).length();
      }
    }

    await ref.read(songRepositoryProvider).addAttachment(
          songId: songId,
          kind: kind,
          title: file.name,
          localPath: path,
          sizeBytes: size,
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

/// Per-attachment offline-cache control (Phase 8). For a remote attachment it
/// offers a download button (→ caches the bytes locally) or, once cached, an
/// evict button. Local-only files and plain links with nothing to fetch show
/// nothing.
class _AttachmentCacheControl extends ConsumerStatefulWidget {
  const _AttachmentCacheControl({required this.attachment});

  final SongAttachment attachment;

  @override
  ConsumerState<_AttachmentCacheControl> createState() =>
      _AttachmentCacheControlState();
}

class _AttachmentCacheControlState
    extends ConsumerState<_AttachmentCacheControl> {
  bool _busy = false;

  Future<bool> _exists(String? path) async {
    if (path == null || path.trim().isEmpty) return false;
    return File(path).exists();
  }

  Future<void> _download() async {
    setState(() => _busy = true);
    final ok =
        await ref.read(attachmentCacheServiceProvider).cache(widget.attachment);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.attachmentCacheFailed)),
      );
    }
  }

  Future<void> _evict() async {
    setState(() => _busy = true);
    await ref.read(attachmentCacheServiceProvider).evict(widget.attachment);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.attachment;
    final url = a.remoteUrl;
    // Only remote attachments are cacheable.
    if (url == null || !isCacheableUrl(url)) return const SizedBox.shrink();

    if (_busy) {
      return const Padding(
        padding: EdgeInsets.all(AppTokens.space12),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    final l10n = context.l10n;
    return FutureBuilder<bool>(
      future: _exists(a.localPath),
      builder: (context, snap) {
        final state = attachmentCacheState(
          localPath: a.localPath,
          remoteUrl: url,
          localExists: snap.data ?? false,
        );
        return switch (state) {
          AttachmentCacheState.cached => IconButton(
              tooltip: l10n.attachmentRemoveDownload,
              icon: Icon(LucideIcons.cloudOff,
                  size: 18, color: context.palette.muted),
              onPressed: _evict,
            ),
          AttachmentCacheState.downloadable => IconButton(
              tooltip: l10n.attachmentDownload,
              icon: const Icon(LucideIcons.download, size: 18),
              onPressed: _download,
            ),
          _ => const SizedBox.shrink(),
        };
      },
    );
  }
}

/// Shows parsed metadata (tempo / time signature / track count) for a local
/// MIDI attachment, read once via the dependency-free [MidiFileInfo] parser.
class _MidiInfoLine extends StatelessWidget {
  const _MidiInfoLine({required this.path});

  final String path;

  Future<MidiFileInfo?> _load() async {
    try {
      return MidiFileInfo.parse(await File(path).readAsBytes());
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MidiFileInfo?>(
      future: _load(),
      builder: (context, snap) {
        final info = snap.data;
        if (info == null) return const SizedBox.shrink();
        final parts = <String>[
          if (info.bpm != null) '${info.bpm!.round()} BPM',
          if (info.timeSignature != null) info.timeSignature!,
          '${info.trackCount} ${info.trackCount == 1 ? 'track' : 'tracks'}',
        ];
        return Row(
          children: [
            Icon(LucideIcons.music2, size: 14, color: context.palette.muted),
            const SizedBox(width: AppTokens.space8),
            Expanded(
              child: Text(
                parts.join(' · '),
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: context.palette.muted),
              ),
            ),
          ],
        );
      },
    );
  }
}
