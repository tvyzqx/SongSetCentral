import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/attachment_viewer.dart';
import 'package:songsetcentral/features/songs/widgets/ink_view.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The PDF files of a song, the oldest first.
List<SongAttachment> pdfsOf(List<SongAttachment> attachments) => [
      for (final a in attachments)
        if (a.kind == 'pdf' && (a.remoteUrl == null || a.fileKey != null)) a,
    ];

/// The PDF pages of a song in the reader, with a choice when there are
/// several files.
class SongPdfTab extends ConsumerStatefulWidget {
  const SongPdfTab({super.key, required this.songId});

  final String songId;

  @override
  ConsumerState<SongPdfTab> createState() => _SongPdfTabState();
}

class _SongPdfTabState extends ConsumerState<SongPdfTab>
    with AutomaticKeepAliveClientMixin {
  String? _chosen;
  String? _loadedKey;
  Future<Uint8List?>? _bytes;

  // Loading and zooming again on every change of the tab would be tiresome.
  @override
  bool get wantKeepAlive => true;

  Future<Uint8List?> _load(SongAttachment a) {
    // A file from a server arrives after its entry.
    final key = '${a.id}/${a.fileKey}/${a.localPath}';
    if (_loadedKey != key) {
      _loadedKey = key;
      _bytes = ref.read(attachmentCacheServiceProvider).bytesOf(a);
    }
    return _bytes!;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    final files = pdfsOf(
        ref.watch(songAttachmentsProvider(widget.songId)).value ?? const []);
    if (files.isEmpty) return const SizedBox.shrink();
    final file = files.firstWhere((a) => a.id == _chosen,
        orElse: () => files.first);
    return FutureBuilder<Uint8List?>(
      future: _load(file),
      builder: (context, snap) {
        final bytes = snap.data;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: AppTokens.space12),
              child: Row(
                children: [
                  Expanded(
                    child: files.length == 1
                        ? Text(file.title ?? 'PDF',
                            overflow: TextOverflow.ellipsis)
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final a in files)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        right: AppTokens.space8),
                                    child: ChoiceChip(
                                      label: Text(a.title ?? 'PDF'),
                                      selected: a.id == file.id,
                                      onSelected: (_) =>
                                          setState(() => _chosen = a.id),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                  ),
                  IconButton(
                    tooltip: l10n.pagesTitle,
                    icon: const Icon(LucideIcons.crop, size: 18),
                    onPressed: () => context
                        .push('/songs/${widget.songId}/pages/${file.id}'),
                  ),
                  IconButton(
                    tooltip: l10n.pdfFullScreen,
                    icon: const Icon(LucideIcons.maximize2, size: 18),
                    onPressed: bytes == null
                        ? null
                        : () => Navigator.of(context, rootNavigator: true)
                                .push(MaterialPageRoute<void>(
                              builder: (_) => AttachmentViewerScreen(
                                  attachment: file, bytes: bytes),
                            )),
                  ),
                ],
              ),
            ),
            Expanded(
              child: snap.connectionState != ConnectionState.done
                  ? const LoadingState()
                  : bytes == null
                      ? Center(
                          child: Padding(
                            padding: AppTokens.pagePadding,
                            child: Text(
                              l10n.pdfNotHere,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: context.palette.muted),
                            ),
                          ),
                        )
                      : PdfPages(key: ValueKey(_loadedKey), file: file, bytes: bytes),
            ),
          ],
        );
      },
    );
  }
}

/// The pages of a PDF, to scroll, zoom and draw on.
class PdfPages extends StatelessWidget {
  const PdfPages({super.key, required this.file, required this.bytes});

  final SongAttachment file;
  final Uint8List bytes;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Expanded(child: _pages(context)),
          SafeArea(top: false, child: InkBar(target: pdfInk(file))),
        ],
      );

  Widget _pages(BuildContext context) => PdfViewer.data(
        bytes,
        sourceName: file.id,
        params: PdfViewerParams(
          backgroundColor: context.palette.surfaceAlt,
          pageOverlaysBuilder: (context, _, page) => [
            Positioned.fill(
              child: InkPages(target: pdfInk(file), page: page.pageNumber),
            ),
          ],
          errorBannerBuilder: (context, _, _, _) => Center(
            child: Padding(
              padding: AppTokens.pagePadding,
              child: Text(context.l10n.pdfDamaged,
                  textAlign: TextAlign.center),
            ),
          ),
        ),
      );
}
