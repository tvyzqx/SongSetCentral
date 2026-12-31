import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/media/image_compression.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/unsaved_guard.dart';
import 'package:songsetcentral/features/songs/data/photo_pages.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Photos of sheet music become the pages of one song: turned, cropped and put
/// in order here, then kept as a PDF. Nothing leaves the device.
class PhotoPagesScreen extends ConsumerStatefulWidget {
  const PhotoPagesScreen({super.key});

  @override
  ConsumerState<PhotoPagesScreen> createState() => _PhotoPagesScreenState();
}

class _PhotoPagesScreenState extends ConsumerState<PhotoPagesScreen> {
  final _title = TextEditingController();
  List<PhotoPage> _pages = const [];
  int _next = 0;
  bool _busy = false;
  bool _done = false;

  static bool get _camera =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _add(List<XFile> files) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      for (final f in files) {
        try {
          // Also turns the picture upright, as the camera noted.
          final bytes =
              await ImageCompression.toUploadBytes(await f.readAsBytes());
          final codec = await ui.instantiateImageCodec(bytes);
          final image = (await codec.getNextFrame()).image;
          final page = PhotoPage(
              id: _next++,
              bytes: bytes,
              width: image.width,
              height: image.height);
          image.dispose();
          codec.dispose();
          if (mounted) setState(() => _pages = [..._pages, page]);
        } catch (e, st) {
          talker.handle(e, st, 'Photo page');
          messenger.showSnackBar(SnackBar(content: Text(l10n.photoBad)));
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choose() async {
    final files = await ImagePicker().pickMultiImage();
    if (files.isNotEmpty && mounted) await _add(files);
  }

  Future<void> _take() async {
    final denied = context.l10n.permissionCameraDenied;
    final messenger = ScaffoldMessenger.of(context);
    if (!await ref.read(permissionServiceProvider).ensureCamera()) {
      messenger.showSnackBar(SnackBar(content: Text(denied)));
      return;
    }
    final file = await ImagePicker().pickImage(source: ImageSource.camera);
    if (file != null && mounted) await _add([file]);
  }

  void _change(int i, PhotoPage page) =>
      setState(() => _pages = [..._pages]..[i] = page);

  Future<void> _save() async {
    final title = _title.text.trim().isEmpty
        ? context.l10n.songUntitled
        : _title.text.trim();
    setState(() => _busy = true);
    final repo = ref.read(songRepositoryProvider);
    try {
      final pdf = await buildPhotoPdf(title, _pages);
      final id = await repo.createSong(title: title);
      await repo.addFile(id, kind: 'pdf', title: '$title.pdf', bytes: pdf);
      if (!mounted) return;
      setState(() => _done = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.pushReplacement('/songs/$id');
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final buttons = Wrap(
      spacing: AppTokens.space8,
      runSpacing: AppTokens.space8,
      children: [
        if (_camera)
          OutlinedButton.icon(
            onPressed: _busy ? null : _take,
            icon: const Icon(LucideIcons.camera, size: 18),
            label: Text(l10n.photoTake),
          ),
        OutlinedButton.icon(
          onPressed: _busy ? null : _choose,
          icon: const Icon(LucideIcons.image, size: 18),
          label: Text(l10n.photoAdd),
        ),
      ],
    );
    return UnsavedGuard(
      changed: () => !_done && _pages.isNotEmpty,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.photoTitle),
          actions: [
            if (_pages.isNotEmpty)
              TextButton(
                style: headerButtonStyle,
                onPressed: _busy ? null : _save,
                child: Text(l10n.songSave),
              ),
          ],
        ),
        body: ListView(
          padding: AppTokens.pagePadding,
          children: [
            if (_busy) const LinearProgressIndicator(),
            if (_pages.isEmpty)
              EmptyState(
                icon: LucideIcons.camera,
                title: l10n.photoTitle,
                message: '${l10n.photoEmpty} ${l10n.photoOnlyHere}',
              )
            else
              TextField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.photoName),
              ),
            const SizedBox(height: AppTokens.space12),
            buttons,
            const SizedBox(height: AppTokens.space12),
            Text(l10n.photoRights,
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AppTokens.space12),
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: _pages.length,
              onReorder: (from, to) => setState(() {
                final next = [..._pages];
                final p = next.removeAt(from);
                next.insert(to > from ? to - 1 : to, p);
                _pages = next;
              }),
              itemBuilder: (context, i) => Material(
                key: ValueKey(_pages[i].id),
                type: MaterialType.transparency,
                child: Row(
                  children: [
                    ReorderableDragStartListener(
                      index: i,
                      child: const SizedBox(
                        width: 32,
                        height: 96,
                        child: Icon(LucideIcons.gripVertical, size: 18),
                      ),
                    ),
                    SizedBox(
                      width: 72,
                      height: 96,
                      child: Center(child: PhotoPreview(page: _pages[i])),
                    ),
                    const SizedBox(width: AppTokens.space8),
                    Expanded(child: Text(l10n.pagesPage(i + 1))),
                    IconButton(
                      tooltip: l10n.photoTurn,
                      icon: const Icon(LucideIcons.rotateCw, size: 18),
                      onPressed: () => _change(i, _pages[i].turned()),
                    ),
                    IconButton(
                      tooltip: l10n.photoCrop,
                      icon: const Icon(LucideIcons.crop, size: 18),
                      onPressed: () async {
                        final page = await Navigator.of(context).push(
                          MaterialPageRoute<PhotoPage>(
                            fullscreenDialog: true,
                            builder: (_) => PhotoCropScreen(page: _pages[i]),
                          ),
                        );
                        if (page != null && mounted) _change(i, page);
                      },
                    ),
                    IconButton(
                      tooltip: l10n.a11yDelete,
                      icon: const Icon(LucideIcons.x, size: 18),
                      onPressed: () => setState(
                          () => _pages = [..._pages]..removeAt(i)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A page as it will be: turned and cropped.
class PhotoPreview extends StatelessWidget {
  const PhotoPreview({super.key, required this.page});

  final PhotoPage page;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: page.ratio,
        child: ClipRect(
          child: LayoutBuilder(builder: (context, box) {
            final c = page.crop;
            final width = box.maxWidth / (c.right - c.left);
            final height = box.maxHeight / (c.bottom - c.top);
            return Stack(
              children: [
                Positioned(
                  left: -c.left * width,
                  top: -c.top * height,
                  width: width,
                  height: height,
                  child: RotatedBox(
                    quarterTurns: page.turns,
                    child: Image.memory(page.bytes,
                        fit: BoxFit.fill, cacheWidth: 1200),
                  ),
                ),
              ],
            );
          }),
        ),
      );
}

/// Drags the corners of what is kept of a page.
class PhotoCropScreen extends StatefulWidget {
  const PhotoCropScreen({super.key, required this.page});

  final PhotoPage page;

  @override
  State<PhotoCropScreen> createState() => _PhotoCropScreenState();
}

class _PhotoCropScreenState extends State<PhotoCropScreen> {
  late var _crop = widget.page.crop;

  /// Moves a corner by a part of the picture; never closer than a tenth.
  void _move(bool left, bool top, double dx, double dy) => setState(() {
        const least = 0.1;
        _crop = (
          left: left
              ? (_crop.left + dx).clamp(0, _crop.right - least).toDouble()
              : _crop.left,
          right: left
              ? _crop.right
              : (_crop.right + dx).clamp(_crop.left + least, 1).toDouble(),
          top: top
              ? (_crop.top + dy).clamp(0, _crop.bottom - least).toDouble()
              : _crop.top,
          bottom: top
              ? _crop.bottom
              : (_crop.bottom + dy).clamp(_crop.top + least, 1).toDouble(),
        );
      });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final page = widget.page;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.photoCrop),
        actions: [
          TextButton(
            style: headerButtonStyle,
            onPressed: () => Navigator.pop(context, page.cropped(_crop)),
            child: Text(l10n.songSave),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: Text(l10n.photoCropHint),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.space24),
              child: Center(
                child: AspectRatio(
                  aspectRatio: page.turnedRatio,
                  child: LayoutBuilder(builder: (context, box) {
                    final w = box.maxWidth, h = box.maxHeight;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: RotatedBox(
                            quarterTurns: page.turns,
                            child: Image.memory(page.bytes, fit: BoxFit.fill),
                          ),
                        ),
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _CropPainter(Rect.fromLTRB(
                                _crop.left * w,
                                _crop.top * h,
                                _crop.right * w,
                                _crop.bottom * h)),
                          ),
                        ),
                        for (final (i, (left, top)) in const [
                          (true, true), (false, true), //
                          (true, false), (false, false),
                        ].indexed)
                          Positioned(
                            left: (left ? _crop.left : _crop.right) * w - 24,
                            top: (top ? _crop.top : _crop.bottom) * h - 24,
                            child: Semantics(
                              label: l10n.photoCorner(i + 1),
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onPanUpdate: (d) => _move(
                                    left, top, d.delta.dx / w, d.delta.dy / h),
                                child: const SizedBox.square(
                                  dimension: 48,
                                  child: Center(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: AppColors.gold,
                                        shape: BoxShape.circle,
                                        border: Border.fromBorderSide(
                                            BorderSide(
                                                color: AppColors.ink,
                                                width: 2)),
                                      ),
                                      child: SizedBox.square(dimension: 22),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CropPainter extends CustomPainter {
  const _CropPainter(this.kept);

  final Rect kept;

  @override
  void paint(Canvas canvas, Size size) {
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(kept);
    canvas
      ..drawPath(outside, Paint()..color = const Color(0x99000000))
      ..drawRect(
        kept,
        Paint()
          ..color = AppColors.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(_CropPainter old) => old.kept != kept;
}
