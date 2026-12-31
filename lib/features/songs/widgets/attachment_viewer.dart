import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/waveform_player_view.dart';
import 'package:songsetcentral/core/files/share_file.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/widgets/song_pdf_tab.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Shows a PDF or an image of a song in full size.
class AttachmentViewerScreen extends ConsumerWidget {
  const AttachmentViewerScreen({
    super.key,
    required this.attachment,
    this.bytes,
    this.path,
  });

  final SongAttachment attachment;

  /// One of them: a long PDF is read from the disk where there is one.
  final Uint8List? bytes;
  final String? path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = attachment.title ?? attachment.kind;
    return Scaffold(
      appBar: AppBar(
        title: Text(name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: context.l10n.attachmentShare,
            icon: const Icon(LucideIcons.share2),
            onPressed: () async {
              final all = bytes ??
                  await ref
                      .read(attachmentCacheServiceProvider)
                      .bytesOf(attachment);
              if (all == null) return;
              await shareBytes(all, name: name, mimeType: mimeTypeOf(name));
            },
          ),
        ],
      ),
      body: attachment.kind == 'pdf'
          ? PdfPages(file: attachment, bytes: bytes, path: path)
          : InteractiveViewer(
              child: Center(
                child: Image.memory(bytes!, semanticLabel: name),
              ),
            ),
    );
  }
}

/// Plays an audio attachment: with a waveform where the platform has files,
/// with a plain button in the browser.
class AttachmentAudioView extends ConsumerStatefulWidget {
  const AttachmentAudioView({super.key, required this.attachment});

  final SongAttachment attachment;

  @override
  ConsumerState<AttachmentAudioView> createState() =>
      _AttachmentAudioViewState();
}

class _AttachmentAudioViewState extends ConsumerState<AttachmentAudioView> {
  late Future<String?> _path;
  AudioPlayer? _player;

  @override
  void initState() {
    super.initState();
    _path = ref.read(attachmentCacheServiceProvider).pathOf(widget.attachment);
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    var player = _player;
    if (player == null) {
      final bytes = await ref
          .read(attachmentCacheServiceProvider)
          .bytesOf(widget.attachment);
      if (bytes == null || !mounted) return;
      player = _player = AudioPlayer();
      await player.setUrl(Uri.dataFromBytes(
        bytes,
        mimeType: mimeTypeOf(widget.attachment.title ?? ''),
      ).toString());
    }
    if (player.playing) {
      await player.pause();
    } else {
      // Completes when the playback ends.
      player.play().ignore();
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _path,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const SizedBox(height: 44);
        }
        if (snap.data case final path?) return WaveformPlayerView(path: path);
        final playing = _player?.playing ?? false;
        return IconButton.filledTonal(
          tooltip: playing ? context.l10n.playbackStop : context.l10n.playbackPlay,
          icon: Icon(playing ? LucideIcons.pause : LucideIcons.play, size: 18),
          onPressed: _toggle,
        );
      },
    );
  }
}
