import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/sheet_source.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/widgets/attachment_viewer.dart';
import 'package:songsetcentral/features/songs/widgets/ink_view.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The pages of a song in the reader, from PDFs or pictures, with a choice when
/// there are several files.
class SongPdfTab extends ConsumerStatefulWidget {
  const SongPdfTab({super.key, required this.songId});

  final String songId;

  @override
  ConsumerState<SongPdfTab> createState() => _SongPdfTabState();
}

class _SongPdfTabState extends ConsumerState<SongPdfTab>
    with AutomaticKeepAliveClientMixin {
  String? _chosen;
  SheetFile? _loaded;
  Future<_Content?>? _content;

  // Loading and zooming again on every change of the tab would be tiresome.
  @override
  bool get wantKeepAlive => true;

  Future<_Content?> _load(SheetFile sheet) {
    // A file from a server arrives after its entry; then it is another one.
    if (_loaded != sheet) {
      _loaded = sheet;
      _content = _read(sheet.files.first);
    }
    return _content!;
  }

  Future<_Content?> _read(SongAttachment a) async {
    final files = ref.read(attachmentCacheServiceProvider);
    final path = await files.pathOf(a);
    if (path != null) return (path: path, bytes: null);
    final bytes = await files.bytesOf(a);
    return bytes == null ? null : (path: null, bytes: bytes);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    final files = sheetsOf(
        ref.watch(songAttachmentsProvider(widget.songId)).value ?? const []);
    if (files.isEmpty) return const SizedBox.shrink();
    final song = ref.watch(originalSongProvider(widget.songId)).value;
    final file = files.firstWhere((a) => a.id == _chosen,
        orElse: () => files.first);
    final editable = song != null && ref.watch(songEditableProvider(song));
    String name(SheetFile f) => f.title ?? (f.isPdf ? 'PDF' : l10n.songTabPictures);
    return FutureBuilder<_Content?>(
      future: _load(file),
      builder: (context, snap) {
        final content = snap.data;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: AppTokens.space12),
              child: Row(
                children: [
                  Expanded(
                    child: files.length == 1
                        ? Text(name(file),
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
                                      label: Text(name(a)),
                                      selected: a.id == file.id,
                                      onSelected: (_) =>
                                          setState(() => _chosen = a.id),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                  ),
                  if (editable)
                    IconButton(
                      tooltip: l10n.photoMore,
                      icon: const Icon(LucideIcons.filePlus, size: 18),
                      onPressed: () => context.push(
                          '/songs/photos?song=${widget.songId}&file=${file.id}'),
                    ),
                  IconButton(
                    tooltip: l10n.pagesTitle,
                    icon: const Icon(LucideIcons.crop, size: 18),
                    onPressed: () => context
                        .push('/songs/${widget.songId}/pages/${file.id}'),
                  ),
                  if (file.isPdf)
                    IconButton(
                    tooltip: l10n.pdfFullScreen,
                    icon: const Icon(LucideIcons.maximize2, size: 18),
                    onPressed: content == null
                        ? null
                        : () => Navigator.of(context, rootNavigator: true)
                                .push(MaterialPageRoute<void>(
                              builder: (_) => AttachmentViewerScreen(
                                  attachment: file.files.first,
                                  bytes: content.bytes,
                                  path: content.path),
                            )),
                  ),
                ],
              ),
            ),
            if (file.isPdf && editable && content != null)
              _BookHint(songId: widget.songId, file: file),
            Expanded(
              child: snap.connectionState != ConnectionState.done
                  ? const LoadingState()
                  : !file.isPdf
                      ? PicturePages(key: ValueKey(file), sheet: file)
                      : content == null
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
                      : PdfPages(
                          key: ValueKey(file),
                          file: file.files.first,
                          bytes: content.bytes,
                          path: content.path),
            ),
          ],
        );
      },
    );
  }
}

/// Offers to make songs of a PDF that has many pages.
class _BookHint extends ConsumerWidget {
  const _BookHint({required this.songId, required this.file});

  final String songId;
  final SheetFile file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pages = ref.watch(bookPagesProvider(file)).value;
    if (pages == null) return const SizedBox.shrink();
    return StudioRow(
      icon: LucideIcons.scissors,
      title: context.l10n.splitBook(pages),
      chevron: true,
      onTap: () => context.push('/songs/$songId/split/${file.id}'),
    );
  }
}

/// The pages of a PDF, to scroll, zoom and draw on.
class PdfPages extends StatelessWidget {
  const PdfPages({super.key, required this.file, this.bytes, this.path});

  final SongAttachment file;

  /// One of them; from the disk a long file does not fill the memory.
  final Uint8List? bytes;
  final String? path;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Expanded(child: _pages(context)),
          SafeArea(top: false, child: InkBar(target: pdfInk(file))),
        ],
      );

  Widget _pages(BuildContext context) {
    final params = PdfViewerParams(
      backgroundColor: context.palette.surfaceAlt,
      pageOverlaysBuilder: (context, _, page) => [
        Positioned.fill(
          child: InkPages(target: pdfInk(file), page: page.pageNumber),
        ),
      ],
      errorBannerBuilder: (context, _, _, _) => Center(
        child: Padding(
          padding: AppTokens.pagePadding,
          child:
              Text(context.l10n.pdfDamaged, textAlign: TextAlign.center),
        ),
      ),
    );
    return path == null
        ? PdfViewer.data(bytes!, sourceName: file.id, params: params)
        : PdfViewer.file(path!, params: params);
  }
}

/// The content of a file: where it is on the disk, or in a browser all of it.
typedef _Content = ({String? path, Uint8List? bytes});

/// The pictures of a song below each other, each with its marks.
class PicturePages extends ConsumerStatefulWidget {
  const PicturePages({super.key, required this.sheet});

  final SheetFile sheet;

  @override
  ConsumerState<PicturePages> createState() => _PicturePagesState();
}

class _PicturePagesState extends ConsumerState<PicturePages> {
  late final _bytes = [
    for (final a in widget.sheet.files)
      ref.read(attachmentCacheServiceProvider).bytesOf(a),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => ListView.builder(
          itemCount: widget.sheet.files.length,
          itemBuilder: (context, i) => FutureBuilder<Uint8List?>(
            future: _bytes[i],
            builder: (context, snap) {
              final bytes = snap.data;
              if (bytes == null) {
                return SizedBox(
                  height: box.maxWidth,
                  child: snap.connectionState != ConnectionState.done
                      ? const LoadingState()
                      : Center(
                          child: Text(context.l10n.pdfNotHere,
                              textAlign: TextAlign.center,
                              style:
                                  TextStyle(color: context.palette.muted)),
                        ),
                );
              }
              final target = pdfInk(widget.sheet.files[i]);
              return Column(
                children: [
                  Stack(
                    children: [
                      Image.memory(
                        bytes,
                        width: box.maxWidth,
                        fit: BoxFit.fitWidth,
                        // Not larger in the memory than on the screen.
                        cacheWidth: (box.maxWidth *
                                MediaQuery.devicePixelRatioOf(context))
                            .ceil(),
                        semanticLabel:
                            widget.sheet.files[i].title ?? context.l10n.pagesPage(i + 1),
                        errorBuilder: (context, _, _) => SizedBox(
                          height: box.maxWidth / 2,
                          child: Center(child: Text(context.l10n.photoBad)),
                        ),
                      ),
                      Positioned.fill(
                          child: InkPages(target: target, page: 1)),
                    ],
                  ),
                  InkBar(target: target),
                ],
              );
            },
          ),
        ),
      );
}
