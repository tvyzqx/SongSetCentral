import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:songsetcentral/core/accessibility/semantic_labels.dart';
import 'package:songsetcentral/core/cache/attachment_cache.dart';
import 'package:songsetcentral/core/files/file_store.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/files/share_file.dart';
import 'package:songsetcentral/core/media/image_compression.dart';
import 'package:songsetcentral/core/music/midi_file.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/song_voices.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/attachment_viewer.dart';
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
    final voices = ref.watch(songVoicesProvider(songId)).value ?? const [];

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
          const padding = EdgeInsets.fromLTRB(
              AppTokens.space16, AppTokens.space12, AppTokens.space16, 96);

          // Without voices, keep a plain flat list.
          if (voices.isEmpty) {
            return ListView.separated(
              padding: padding,
              itemCount: items.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppTokens.space12),
              itemBuilder: (context, i) => _AttachmentCard(
                songId: songId,
                attachment: items[i],
                voices: voices,
              ),
            );
          }

          // With voices, group files by section → shared section files, then
          // each divisi part's own files; a trailing "All voices" bucket holds
          // unassigned files. Empty rows/sections are skipped to stay tight.
          final knownIds = {for (final v in voices) v.id};
          final byVoice = <String, List<SongAttachment>>{};
          final unassigned = <SongAttachment>[];
          for (final a in items) {
            final vid = a.voiceId;
            if (vid != null && knownIds.contains(vid)) {
              byVoice.putIfAbsent(vid, () => []).add(a);
            } else {
              unassigned.add(a);
            }
          }
          final groups = buildVoiceGroups<SongVoice>(
            voices: voices,
            id: (v) => v.id,
            parentId: (v) => v.parentId,
          );

          List<Widget> filesFor(List<SongAttachment> files) => [
                for (final a in files) ...[
                  _AttachmentCard(
                      songId: songId, attachment: a, voices: voices),
                  const SizedBox(height: AppTokens.space12),
                ],
              ];

          return ListView(
            padding: padding,
            children: [
              for (final group in groups)
                ..._sectionWidgets(
                  context: context,
                  group: group,
                  byVoice: byVoice,
                  filesFor: filesFor,
                ),
              if (unassigned.isNotEmpty) ...[
                _VoiceHeader(
                  label: l10n.voiceAll,
                  countLabel: l10n.voiceFileCount(unassigned.length),
                ),
                const SizedBox(height: AppTokens.space8),
                ...filesFor(unassigned),
              ],
            ],
          );
        },
      ),
    );
  }

  static IconData _iconFor(String kind) => switch (kind) {
        'score' => LucideIcons.fileAudio,
        'pdf' => LucideIcons.fileText,
        'audio' => LucideIcons.music,
        'midi' => LucideIcons.music2,
        'video' => LucideIcons.video,
        'image' => LucideIcons.image,
        'link' => LucideIcons.link,
        _ => LucideIcons.file,
      };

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
    final file = await pickFile();
    if (file == null) return;
    var name = file.name;
    var bytes = file.bytes;
    final kind = _kindFromExtension(file.extension);
    // Compress image attachments to keep storage and sync lean.
    if (kind == 'image') {
      final compressed = await ImageCompression.toUploadBytes(bytes);
      if (!identical(compressed, bytes)) {
        bytes = compressed;
        name = '${file.stem}.jpg';
      }
    }
    final key = FileStore.newKey(FileStore.localSpace, name);
    await ref.read(fileStoreProvider).write(key, bytes);
    await ref.read(songRepositoryProvider).addAttachment(
          songId: songId,
          kind: kind,
          title: name,
          fileKey: key,
          sha256: sha256Hex(bytes),
          sizeBytes: bytes.length,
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
    if (['musicxml', 'xml', 'mxl'].contains(e)) return 'score';
    if (['pdf'].contains(e)) return 'pdf';
    if (['mp3', 'wav', 'm4a', 'aac', 'flac', 'ogg'].contains(e)) return 'audio';
    if (['mid', 'midi'].contains(e)) return 'midi';
    if (['mp4', 'mov', 'avi', 'mkv'].contains(e)) return 'video';
    if (['png', 'jpg', 'jpeg', 'gif', 'webp', 'heic'].contains(e)) return 'image';
    return 'pdf';
  }
}

/// Section/part header above a voice's files in the grouped attachments list.
/// Indented (with a corner glyph) for divisi parts.
class _VoiceHeader extends StatelessWidget {
  const _VoiceHeader({
    required this.label,
    required this.countLabel,
    this.indent = false,
  });

  final String label;
  final String countLabel;
  final bool indent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(left: indent ? AppTokens.space16 : 0),
      child: Semantics(
        label: joinSemantics([label, countLabel]),
        child: ExcludeSemantics(
          child: Row(
            children: [
              Icon(
                indent ? LucideIcons.cornerDownRight : LucideIcons.users,
                size: 16,
                color: indent
                    ? context.palette.muted
                    : theme.colorScheme.primary,
              ),
              const SizedBox(width: AppTokens.space8),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: indent ? FontWeight.w700 : FontWeight.w800),
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              Text(
                countLabel,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: context.palette.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Builds the widgets for one section group in the grouped files list: the
/// section header + its shared files, then each divisi part that has files.
/// Returns an empty list when the whole section has no files to show.
List<Widget> _sectionWidgets({
  required BuildContext context,
  required VoiceGroup<SongVoice> group,
  required Map<String, List<SongAttachment>> byVoice,
  required List<Widget> Function(List<SongAttachment>) filesFor,
}) {
  final l10n = context.l10n;
  final section = group.section;
  final sectionFiles = byVoice[section.id] ?? const <SongAttachment>[];
  final partsWithFiles = [
    for (final p in group.parts)
      if ((byVoice[p.id] ?? const []).isNotEmpty) p,
  ];
  if (sectionFiles.isEmpty && partsWithFiles.isEmpty) return const [];
  return [
    _VoiceHeader(
      label: section.name,
      countLabel: group.isDivided
          ? l10n.voiceSharedFiles(sectionFiles.length)
          : l10n.voiceFileCount(sectionFiles.length),
    ),
    const SizedBox(height: AppTokens.space8),
    ...filesFor(sectionFiles),
    for (final p in partsWithFiles) ...[
      _VoiceHeader(
        label: p.name,
        countLabel: l10n.voiceFileCount((byVoice[p.id] ?? const []).length),
        indent: true,
      ),
      const SizedBox(height: AppTokens.space8),
      ...filesFor(byVoice[p.id]!),
    ],
    const SizedBox(height: AppTokens.space8),
  ];
}

/// A single attachment row: type icon, title, loop/cache actions, a voice
/// assignment menu (when the song has voices), delete, and the inline media
/// (waveform / MIDI metadata) for local files.
class _AttachmentCard extends ConsumerWidget {
  const _AttachmentCard({
    required this.songId,
    required this.attachment,
    required this.voices,
  });

  final String songId;
  final SongAttachment attachment;
  final List<SongVoice> voices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final a = attachment;
    final hasFile =
        a.fileKey != null || (a.localPath?.trim().isNotEmpty ?? false);
    final localAudio = a.kind == 'audio' && hasFile;
    final localMidi = a.kind == 'midi' && hasFile;
    return GlassCard(
      onTap: () => _open(context, ref, a),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(SongAttachmentsTab._iconFor(a.kind),
                  color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.title ?? a.remoteUrl ?? a.kind,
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
              if (voices.isNotEmpty)
                _VoiceAssignButton(attachment: a, voices: voices),
              if (localAudio && !kIsWeb)
                IconButton(
                  tooltip: l10n.loopOpenAction,
                  icon: const Icon(LucideIcons.repeat, size: 18),
                  onPressed: () async {
                    final path =
                        await ref.read(attachmentCacheServiceProvider).pathOf(a);
                    if (path != null && context.mounted) {
                      context.push('/songs/$songId/loop', extra: path);
                    }
                  },
                ),
              _AttachmentCacheControl(attachment: a),
              IconButton(
                tooltip: l10n.a11yDelete,
                icon: const Icon(LucideIcons.trash2, size: 18),
                onPressed: () =>
                    ref.read(songRepositoryProvider).deleteAttachment(a.id),
              ),
            ],
          ),
          if (localAudio) ...[
            const SizedBox(height: AppTokens.space8),
            AttachmentAudioView(attachment: a),
          ],
          if (localMidi) ...[
            const SizedBox(height: AppTokens.space4),
            _MidiInfoLine(attachment: a),
          ],
        ],
      ),
    );
  }

  /// Opens a link in the browser and a file in the app that fits: PDFs and
  /// images here, everything else through the system's share sheet.
  Future<void> _open(
      BuildContext context, WidgetRef ref, SongAttachment a) async {
    final bytes = await ref.read(attachmentCacheServiceProvider).bytesOf(a);
    if (bytes != null) {
      if (!context.mounted) return;
      if (a.kind == 'pdf' || a.kind == 'image') {
        await Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => AttachmentViewerScreen(attachment: a, bytes: bytes),
          ),
        );
      } else if (a.kind != 'audio') {
        final name = a.title ?? a.kind;
        await shareBytes(bytes, name: name, mimeType: mimeTypeOf(name));
      }
      return;
    }
    final uri = Uri.tryParse(a.remoteUrl ?? '');
    if (uri != null && uri.hasScheme) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

/// Popup that assigns an attachment to one of the song's voices (or "All
/// voices" = unassigned). Shows a check beside the current assignment.
class _VoiceAssignButton extends ConsumerWidget {
  const _VoiceAssignButton({required this.attachment, required this.voices});

  final SongAttachment attachment;
  final List<SongVoice> voices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final current = attachment.voiceId;
    return PopupMenuButton<String>(
      tooltip: l10n.voiceAssign,
      icon: Icon(
        current == null ? LucideIcons.user : LucideIcons.userCheck,
        size: 18,
        color: current == null
            ? context.palette.muted
            : Theme.of(context).colorScheme.primary,
      ),
      onSelected: (value) {
        final voiceId = value.isEmpty ? null : value;
        ref
            .read(songRepositoryProvider)
            .setAttachmentVoice(attachment.id, voiceId);
      },
      itemBuilder: (context) {
        // Order sections then their parts so the menu mirrors the grouped list,
        // and indent parts so the section relationship is clear.
        final groups = buildVoiceGroups<SongVoice>(
          voices: voices,
          id: (v) => v.id,
          parentId: (v) => v.parentId,
        );
        return [
          CheckedPopupMenuItem(
            value: '',
            checked: current == null,
            child: Text(l10n.voiceAll),
          ),
          for (final g in groups) ...[
            CheckedPopupMenuItem(
              value: g.section.id,
              checked: current == g.section.id,
              child: Text(g.section.name),
            ),
            for (final p in g.parts)
              CheckedPopupMenuItem(
                value: p.id,
                checked: current == p.id,
                child: Padding(
                  padding: const EdgeInsets.only(left: AppTokens.space16),
                  child: Text(p.name),
                ),
              ),
          ],
        ];
      },
    );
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
      future: ref.read(attachmentCacheServiceProvider).isLocal(a),
      builder: (context, snap) {
        final state = attachmentCacheState(
          localPath: a.fileKey ?? a.localPath,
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
class _MidiInfoLine extends ConsumerWidget {
  const _MidiInfoLine({required this.attachment});

  final SongAttachment attachment;

  Future<MidiFileInfo?> _load(WidgetRef ref) async {
    try {
      final bytes =
          await ref.read(attachmentCacheServiceProvider).bytesOf(attachment);
      return bytes == null ? null : MidiFileInfo.parse(bytes);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<MidiFileInfo?>(
      future: _load(ref),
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
