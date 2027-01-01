import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/media/sheet_scanner.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/private_library.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/unsaved_guard.dart';
import 'package:songsetcentral/features/groups/data/new_song_group.dart';
import 'package:songsetcentral/features/groups/local_group_dialogs.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/longer_pdf.dart';
import 'package:songsetcentral/features/songs/data/photo_pages.dart';
import 'package:songsetcentral/features/songs/data/sheet_source.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The most pictures at once; all of them are in the memory.
const maxPhotos = 100;

/// Photos of sheet music become the pages of one song, or a song each: the
/// sheet is found, straightened and made white, and put in order here, then
/// kept as a PDF. With [songId] they come to a song that is there, behind the
/// pages of [fileId]. Nothing leaves the device.
class PhotoPagesScreen extends ConsumerStatefulWidget {
  const PhotoPagesScreen({super.key, this.songId, this.fileId});

  final String? songId;

  /// The id of a [SheetFile]; null = a file of its own.
  final String? fileId;

  @override
  ConsumerState<PhotoPagesScreen> createState() => _PhotoPagesScreenState();
}

class _PhotoPagesScreenState extends ConsumerState<PhotoPagesScreen> {
  final _title = TextEditingController();
  late final _files = ref.read(photoFilesProvider.notifier);
  List<PhotoPage> _pages = const [];
  int _next = 0;
  bool _busy = false;
  bool _done = false;

  /// All pages are one song.
  bool _piece = true;

  static bool get _camera =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _files.open = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeFiles());
  }

  @override
  void dispose() {
    _files.open = false;
    _title.dispose();
    super.dispose();
  }

  /// Pictures chosen as files, also more of them while this page is open.
  void _takeFiles() {
    if (!mounted || _busy) return;
    final files = _files.take();
    if (files.isNotEmpty) unawaited(_add(files));
  }

  Future<void> _add(List<ChosenFile> files, {bool find = true}) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final free = maxPhotos - _pages.length;
    if (files.length > free) {
      messenger
          .showSnackBar(SnackBar(content: Text(l10n.photoTooMany(maxPhotos))));
    }
    setState(() => _busy = true);
    try {
      for (final f in files.take(free)) {
        try {
          final page = await readPhoto(_next++, await f.read(),
              name: photoName(f.name), find: find);
          if (!mounted) return;
          setState(() => _pages = [..._pages, page]);
          if (_title.text.isEmpty) _title.text = _pages.first.name;
        } catch (e, st) {
          talker.handle(e, st, 'Photo page');
          messenger.showSnackBar(SnackBar(content: Text(l10n.photoBad)));
        }
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _takeFiles();
      }
    }
  }

  static List<ChosenFile> _chosen(List<XFile> files) => [
        for (final f in files) ChosenFile(name: f.name, read: f.readAsBytes),
      ];

  Future<void> _choose() async {
    final files = await ImagePicker().pickMultiImage();
    if (files.isNotEmpty && mounted) await _add(_chosen(files));
  }

  Future<bool> _mayUseCamera() async {
    final denied = context.l10n.permissionCameraDenied;
    final messenger = ScaffoldMessenger.of(context);
    if (await ref.read(permissionServiceProvider).ensureCamera()) return true;
    messenger.showSnackBar(SnackBar(content: Text(denied)));
    return false;
  }

  Future<void> _take() async {
    if (!await _mayUseCamera()) return;
    final file = await ImagePicker().pickImage(source: ImageSource.camera);
    if (file != null && mounted) await _add(_chosen([file]));
  }

  /// The system has straightened these already.
  Future<void> _scan() async {
    final messenger = ScaffoldMessenger.of(context);
    final bad = context.l10n.photoBad;
    if (!await _mayUseCamera()) return;
    try {
      final files = await ref.read(sheetScannerProvider).scan();
      if (files.isNotEmpty && mounted) {
        await _add([
          for (final f in files) ChosenFile(name: '', read: f.readAsBytes),
        ], find: false);
      }
    } catch (e, st) {
      talker.handle(e, st, 'Document camera');
      messenger.showSnackBar(SnackBar(content: Text(bad)));
    }
  }

  void _change(int i, PhotoPage page) =>
      setState(() => _pages = [..._pages]..[i] = page);

  Future<void> _edit(int i) async {
    final id = _pages[i].id;
    final page = await Navigator.of(context).push(
      MaterialPageRoute<PhotoPage>(
        fullscreenDialog: true,
        builder: (_) => PhotoCropScreen(page: _pages[i]),
      ),
    );
    // Others may have come or gone in the meantime.
    final at = _pages.indexWhere((p) => p.id == id);
    if (page != null && mounted && at >= 0) _change(at, page);
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final songId = widget.songId;
      final to = songId != null
          ? await _toSong(songId)
          : _piece || _pages.length == 1
              ? await _onePiece()
              : await _singles();
      if (!mounted) return;
      setState(() => _done = true);
      if (to == null) {
        messenger.showSnackBar(
            SnackBar(content: Text(l10n.photoSinglesDone(_pages.length))));
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (songId != null && context.canPop()) {
          context.pop();
        } else if (to == null) {
          context.go('/songs');
        } else {
          context.pushReplacement('/songs/$to');
        }
      });
    } catch (e, st) {
      talker.handle(e, st, 'Saving photo pages');
      messenger.showSnackBar(SnackBar(content: Text(l10n.photoFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String> _song(String title, List<PhotoPage> pages) async {
    final name = title.trim().isEmpty ? context.l10n.songUntitled : title.trim();
    final repo = ref.read(songRepositoryProvider);
    final take = ref.read(takeNewSongsProvider);
    final pdf = await buildPhotoPdf(name, pages);
    final id = await repo.createSong(title: name);
    await repo.addFile(id, kind: 'pdf', title: '$name.pdf', bytes: pdf);
    await take([id]);
    return id;
  }

  Future<String?> _onePiece() => _song(_title.text, _pages);

  /// What the song of one page is called.
  String _single(AppLocalizations l10n, int i) => _pages[i].name.isEmpty
      ? '${l10n.songUntitled} ${i + 1}'
      : _pages[i].name;

  Future<String?> _singles() async {
    // All pages first: a bad one must not leave half of the songs behind.
    final l10n = context.l10n;
    final repo = ref.read(songRepositoryProvider);
    final take = ref.read(takeNewSongsProvider);
    final songs = [
      for (final (i, p) in _pages.indexed)
        (_single(l10n, i), await buildPhotoPdf(_single(l10n, i), [p])),
    ];
    for (final (name, pdf) in songs) {
      final id = await repo.createSong(title: name);
      await repo.addFile(id, kind: 'pdf', title: '$name.pdf', bytes: pdf);
      await take([id]);
    }
    return null;
  }

  Future<String> _toSong(String songId) async {
    final repo = ref.read(songRepositoryProvider);
    final sheet = sheetsOf(await repo.attachmentsOf(songId))
        .where((s) => s.id == widget.fileId)
        .firstOrNull;
    final title = (await repo.getSong(songId))?.title ?? '';
    if (sheet != null && !sheet.isPdf) {
      // Pictures stay pictures, one page each.
      final pictures = [for (final p in _pages) await photoPicture(p)];
      for (final (i, bytes) in pictures.indexed) {
        final png = bytes[0] == 0x89;
        await repo.addFile(songId,
            kind: 'image',
            title: '$title ${sheet.files.length + i + 1}.${png ? 'png' : 'jpg'}',
            bytes: bytes,
            voiceId: sheet.files.first.voiceId);
      }
      return songId;
    }
    final pdf = await buildPhotoPdf(title, _pages);
    if (sheet != null && !_ownFile) {
      final longer = await longerPdf(
          ref.read(attachmentCacheServiceProvider), sheet.files.first, pdf);
      if (longer != null) {
        await repo.replaceWithLonger(
            sheet.files.first, longer.pdf, longer.added, longer.before);
        return songId;
      }
    }
    await repo.addFile(songId,
        kind: 'pdf',
        title: '$title.pdf',
        bytes: pdf,
        voiceId: sheet?.files.first.voiceId);
    return songId;
  }

  /// A PDF others may have drawn on is not replaced.
  bool get _ownFile {
    final song = ref.read(originalSongProvider(widget.songId!)).value;
    return song != null &&
        !song.isPersonal &&
        (ref.read(songGroupsProvider(song)).value ?? const []).isNotEmpty;
  }

  /// What happens to the pages in a song that is there.
  String _where(BuildContext context) {
    final id = widget.songId!;
    // Kept for saving, too.
    final song = ref.watch(originalSongProvider(id)).value;
    if (song != null) ref.watch(songGroupsProvider(song));
    return widget.fileId != null &&
            !widget.fileId!.startsWith('images-') &&
            _ownFile
        ? context.l10n.photoMoreOwnFile
        : context.l10n.photoMoreHint;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(photoFilesProvider, (_, now) {
      if (now.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _takeFiles());
      }
    });
    final l10n = context.l10n;
    final more = widget.songId != null;
    final title = more ? l10n.photoMore : l10n.photoTitle;
    final scanner = ref.watch(canScanProvider).value ?? false;
    final several = !more && _pages.length > 1;
    final buttons = Wrap(
      spacing: AppTokens.space8,
      runSpacing: AppTokens.space8,
      children: [
        if (scanner)
          OutlinedButton.icon(
            onPressed: _busy ? null : _scan,
            icon: const Icon(LucideIcons.scan, size: 18),
            label: Text(l10n.photoScan),
          )
        else if (_camera)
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
          title: Text(title),
          actions: [
            if (_pages.isNotEmpty)
              TextButton(
                style: headerButtonStyle,
                onPressed: _busy ? null : _save,
                child: HeaderLabel(l10n.songSave),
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
                title: title,
                message: '${l10n.photoEmpty} ${l10n.photoOnlyHere}',
              ),
            if (more) Text(_where(context)) else const IntoGroupRow(),
            if (several)
              Wrap(
                spacing: AppTokens.space8,
                children: [
                  for (final piece in const [true, false])
                    ChoiceChip(
                      label: Text(piece
                          ? l10n.photoOnePiece(_pages.length)
                          : l10n.photoSingles(_pages.length)),
                      selected: _piece == piece,
                      onSelected: (_) => setState(() => _piece = piece),
                    ),
                ],
              ),
            if (!more && _pages.isNotEmpty && (_piece || !several)) ...[
              const SizedBox(height: AppTokens.space8),
              TextField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.photoName),
              ),
            ],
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
                    InkWell(
                      onTap: _busy ? null : () => _edit(i),
                      child: Container(
                        width: 72,
                        height: 104,
                        padding: const EdgeInsets.symmetric(
                            vertical: AppTokens.space4),
                        child: Center(child: PhotoPreview(page: _pages[i])),
                      ),
                    ),
                    const SizedBox(width: AppTokens.space8),
                    Expanded(
                      child: Text(
                        several && !_piece
                            ? _single(l10n, i)
                            : l10n.pagesPage(i + 1),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.photoTurn,
                      icon: const Icon(LucideIcons.rotateCw, size: 18),
                      onPressed:
                          _busy ? null : () => _change(i, _pages[i].turned()),
                    ),
                    IconButton(
                      tooltip: l10n.photoCrop,
                      icon: const Icon(LucideIcons.crop, size: 18),
                      onPressed: _busy ? null : () => _edit(i),
                    ),
                    IconButton(
                      tooltip: l10n.a11yDelete,
                      icon: const Icon(LucideIcons.x, size: 18),
                      onPressed: _busy
                          ? null
                          : () => setState(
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

/// A page as it will be: straightened, turned and with even light.
class PhotoPreview extends StatefulWidget {
  const PhotoPreview({super.key, required this.page});

  final PhotoPage page;

  @override
  State<PhotoPreview> createState() => _PhotoPreviewState();
}

class _PhotoPreviewState extends State<PhotoPreview> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    _render();
  }

  @override
  void didUpdateWidget(PhotoPreview old) {
    super.didUpdateWidget(old);
    if (old.page != widget.page) _render();
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Future<void> _render() async {
    final page = widget.page;
    try {
      final image = await renderPhoto(page, width: 216);
      if (!mounted || page != widget.page) return image.dispose();
      final before = _image;
      setState(() => _image = image);
      before?.dispose();
    } catch (e, st) {
      talker.handle(e, st, 'Photo preview');
    }
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: widget.page.ratio,
        child: _image == null
            ? ColoredBox(color: context.palette.surfaceAlt)
            : RawImage(image: _image, fit: BoxFit.fill),
      );
}

/// Drags the four corners of a page to those of the sheet in the photo.
class PhotoCropScreen extends StatefulWidget {
  const PhotoCropScreen({super.key, required this.page});

  final PhotoPage page;

  @override
  State<PhotoCropScreen> createState() => _PhotoCropScreenState();
}

class _PhotoCropScreenState extends State<PhotoCropScreen> {
  late var _corners = widget.page.corners;
  late var _even = widget.page.even;
  bool _finding = false;

  /// The corner under the finger, and where the finger wants it.
  int? _held;
  Offset _wanted = Offset.zero;

  void _move(int i, Offset by) {
    _wanted += by;
    final next = [..._corners]..[i] =
        Offset(_wanted.dx.clamp(0, 1), _wanted.dy.clamp(0, 1));
    if (usableCorners(next)) setState(() => _corners = next);
  }

  Future<void> _find() async {
    final messenger = ScaffoldMessenger.of(context);
    final none = context.l10n.photoNoEdge;
    setState(() => _finding = true);
    try {
      final found = await findCorners(widget.page);
      if (!mounted) return;
      if (found == null) {
        messenger.showSnackBar(SnackBar(content: Text(none)));
      } else {
        setState(() => _corners = found);
      }
    } finally {
      if (mounted) setState(() => _finding = false);
    }
  }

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
            onPressed: () => Navigator.pop(
                context, page.copyWith(corners: _corners, even: _even)),
            child: HeaderLabel(l10n.songSave),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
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
                    child: LayoutBuilder(
                        builder: (context, box) =>
                            _photo(l10n, page, box.biggest)),
                  ),
                ),
              ),
            ),
            Wrap(
              spacing: AppTokens.space8,
              children: [
                OutlinedButton.icon(
                  onPressed: _finding ? null : _find,
                  icon: const Icon(LucideIcons.wand2, size: 18),
                  label: Text(l10n.photoFindEdge),
                ),
                OutlinedButton.icon(
                  onPressed: () => setState(() => _corners = wholePhoto),
                  icon: const Icon(LucideIcons.maximize, size: 18),
                  label: Text(l10n.photoWhole),
                ),
              ],
            ),
            SwitchListTile(
              title: Text(l10n.photoEven),
              value: _even,
              onChanged: (v) => setState(() => _even = v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photo(AppLocalizations l10n, PhotoPage page, Size size) {
    Offset at(int i) => _corners[i].scale(size.width, size.height);
    final held = _held;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: RotatedBox(
            quarterTurns: page.turns,
            child: Image.memory(page.bytes, fit: BoxFit.fill, cacheWidth: 1600),
          ),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: _CropPainter([for (var i = 0; i < 4; i++) at(i)]),
          ),
        ),
        for (var i = 0; i < 4; i++)
          Positioned(
            left: at(i).dx - 24,
            top: at(i).dy - 24,
            child: Semantics(
              label: l10n.photoCorner(i + 1),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (_) => setState(() {
                  _held = i;
                  _wanted = _corners[i];
                }),
                onPanUpdate: (d) => _move(i,
                    Offset(d.delta.dx / size.width, d.delta.dy / size.height)),
                onPanEnd: (_) => setState(() => _held = null),
                onPanCancel: () => setState(() => _held = null),
                child: SizedBox.square(
                  dimension: 48,
                  child: Center(
                    child: DecoratedBox(
                      // Only a ring while it moves: the corner stays in sight.
                      decoration: BoxDecoration(
                        color: held == i ? null : AppColors.gold,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: held == i ? AppColors.gold : AppColors.ink,
                            width: 2),
                      ),
                      child: const SizedBox.square(dimension: 22),
                    ),
                  ),
                ),
              ),
            ),
          ),
        // The finger hides the corner: it is shown larger beside it.
        if (held != null)
          Positioned(
            left: at(held).dx - 50,
            top: at(held).dy + (at(held).dy < 130 ? 40 : -140),
            child: IgnorePointer(
              child: RawMagnifier(
                size: const Size.square(100),
                magnificationScale: 2,
                focalPointOffset: Offset(0, at(held).dy < 130 ? -90 : 90),
                decoration: const MagnifierDecoration(
                  shape: CircleBorder(
                      side: BorderSide(color: AppColors.gold, width: 2)),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CropPainter extends CustomPainter {
  const _CropPainter(this.corners);

  final List<Offset> corners;

  @override
  void paint(Canvas canvas, Size size) {
    final kept = Path()..addPolygon(corners, true);
    canvas
      ..drawPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(Offset.zero & size)
            ..addPolygon(corners, true),
          Paint()..color = const Color(0x99000000))
      ..drawPath(
        kept,
        Paint()
          ..color = AppColors.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(_CropPainter old) => !listEquals(old.corners, corners);
}
