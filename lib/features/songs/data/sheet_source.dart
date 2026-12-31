import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/book_split.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart'
    show hasChordProText;

/// Something with pages to play from: one PDF, or the pictures of a song
/// together, one page each.
@immutable
class SheetFile {
  const SheetFile(this.files);

  /// One PDF, or pictures in their order.
  final List<SongAttachment> files;

  bool get isPdf => files.first.kind == 'pdf';

  /// Under which the look of the pages is kept on this device.
  String get id => isPdf
      ? files.first.id
      : ['images', files.first.songId, ?files.first.voiceId].join('-');

  /// Null = several pictures, which have no name together.
  String? get title => files.length == 1 ? files.first.title : null;

  /// What the marks on [page] (from 1) belong to.
  ({InkTarget target, int page}) ink(int page) => isPdf
      ? (target: pdfInk(files.first), page: page)
      : (target: pdfInk(files[page - 1]), page: 1);

  /// A file from a server arrives after its entry; then it is another one.
  List<Object?> get _parts => [
        for (final a in files) ...[a.id, a.fileKey, a.localPath],
      ];

  @override
  bool operator ==(Object other) =>
      other is SheetFile && listEquals(other._parts, _parts);

  @override
  int get hashCode => Object.hashAll(_parts);
}

/// What there is to play from among [attachments]: every PDF, the oldest
/// first, then the pictures.
List<SheetFile> sheetsOf(List<SongAttachment> attachments) {
  bool here(SongAttachment a) => a.remoteUrl == null || a.fileKey != null;
  final pictures = <String?, List<SongAttachment>>{};
  for (final a in attachments) {
    // Drawings made of lines cannot be read here.
    final name = (a.title ?? a.fileKey ?? '').toLowerCase();
    if (a.kind == 'image' && here(a) && !name.endsWith('.svg')) {
      (pictures[a.voiceId] ??= []).add(a);
    }
  }
  return [
    for (final a in attachments)
      if (a.kind == 'pdf' && here(a)) SheetFile([a]),
    for (final p in pictures.values) SheetFile(p),
  ];
}

/// The open file behind a [SheetFile].
abstract class SheetSource {
  int get count;

  /// Width by height of [page], from 1. A long PDF first guesses.
  double ratio(int page);

  /// The page [width] pixels wide or as wide as makes sense. Null when it
  /// cannot be read. The caller disposes the picture.
  Future<ui.Image?> render(int page, int width);

  /// The table of contents; empty when there is none.
  Future<List<SheetEntry>> entries() async => const [];

  /// What is likely the title on [page], read from its text.
  Future<String?> titleOn(int page) async => null;

  /// No picture gets larger than this, however far someone zooms in.
  static const maxPixels = 16000000;

  /// Told when a ratio became known.
  VoidCallback? onChange;

  void dispose();
}

class PdfSheet extends SheetSource {
  PdfSheet(this._document) {
    unawaited(_document.loadPagesProgressively<void>(
      onPageLoadProgress: (_, _, _) {
        if (_closed) return false;
        onChange?.call();
        return true;
      },
    ).catchError((Object e, StackTrace st) {
      if (!_closed) talker.handle(e, st, 'PDF pages');
    }));
  }

  /// Read from the disk page by page where there is one; only a browser needs
  /// the whole file in its memory.
  static Future<PdfSheet?> open(
      AttachmentCacheService files, SongAttachment a) async {
    pdfrxFlutterInitialize();
    if (await files.pathOf(a) case final path?) {
      return PdfSheet(
          await PdfDocument.openFile(path, useProgressiveLoading: true));
    }
    final bytes = await files.bytesOf(a);
    return bytes == null
        ? null
        : PdfSheet(await PdfDocument.openData(bytes,
            sourceName: a.id, useProgressiveLoading: true));
  }

  final PdfDocument _document;
  bool _closed = false;

  @override
  int get count => _document.pages.length;

  @override
  double ratio(int page) {
    final p = _document.pages[page - 1];
    return p.width / p.height;
  }

  @override
  Future<ui.Image?> render(int page, int width) async {
    final p = await _document.pages[page - 1].ensureLoaded();
    if (_closed) return null;
    final height = width * p.height / p.width;
    final image = await p.render(
      width: width,
      height: height.round(),
      fullWidth: width.toDouble(),
      fullHeight: height,
      backgroundColor: 0xFFFFFFFF,
    );
    if (image == null) return null;
    try {
      return await image.createImage();
    } finally {
      image.dispose();
    }
  }

  Future<List<SheetEntry>>? _entries;

  @override
  Future<List<SheetEntry>> entries() => _entries ??= entriesOf(_document);

  @override
  Future<String?> titleOn(int page) async {
    final p = await _document.pages[page - 1].ensureLoaded();
    final text = _closed ? null : await p.loadText();
    return text == null ? null : titleOnPage(text, p.height);
  }

  @override
  void dispose() {
    _closed = true;
    unawaited(_document.dispose());
  }
}

/// Pictures as pages. They are read from the disk when they are needed.
class PictureSheet extends SheetSource {
  PictureSheet._(this._read, this._sizes);

  static Future<PictureSheet?> open(
          AttachmentCacheService files, List<SongAttachment> pictures) =>
      of(pictures.length, (i) => files.bytesOf(pictures[i]));

  /// Null when none of the [count] pictures is there.
  static Future<PictureSheet?> of(
      int count, Future<Uint8List?> Function(int index) read) async {
    final sizes = <ui.Size?>[];
    for (var i = 0; i < count; i++) {
      ui.Size? size;
      try {
        final bytes = await read(i);
        if (bytes != null) {
          final small = await _decode(bytes, 400);
          size = ui.Size(small.width.toDouble(), small.height.toDouble());
          small.dispose();
        }
      } catch (e, st) {
        talker.handle(e, st, 'Picture as a page');
      }
      sizes.add(size);
    }
    return sizes.every((s) => s == null) ? null : PictureSheet._(read, sizes);
  }

  final Future<Uint8List?> Function(int index) _read;
  final List<ui.Size?> _sizes;

  /// Upright, as the camera noted, and never larger than it is.
  static Future<ui.Image> _decode(Uint8List bytes, int width) async {
    final codec = await ui.instantiateImageCodec(bytes,
        targetWidth: width, allowUpscaling: false);
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  @override
  int get count => _sizes.length;

  @override
  double ratio(int page) => _sizes[page - 1]?.aspectRatio ?? 1 / math.sqrt2;

  @override
  Future<ui.Image?> render(int page, int width) async {
    if (_sizes[page - 1] == null) return null;
    final bytes = await _read(page - 1);
    return bytes == null ? null : _decode(bytes, width);
  }

  @override
  void dispose() {}
}

Future<SheetSource?> openSheet(
        AttachmentCacheService files, SheetFile sheet) =>
    sheet.isPdf
        ? PdfSheet.open(files, sheet.files.first)
        : PictureSheet.open(files, sheet.files);

/// Who makes the next song ready, for [SheetPages.want].
const sheetAhead = 'ahead';

/// The drawn pages of an open file: those in sight and those that come next,
/// so that turning shows them at once. Everything else is let go.
class SheetPages extends ChangeNotifier {
  SheetPages(this.source) {
    source.onChange = () {
      if (!_disposed) notifyListeners();
    };
  }

  final SheetSource source;

  final _images = <int, ({ui.Image image, int asked})>{};
  final _broken = <int>{};
  final _asked = <Object, List<(int, int)>>{};
  List<(int, int)> _wanted = const [];
  bool _busy = false;
  bool _disposed = false;

  /// Page [page] as sharp as it is by now; belongs to this.
  ui.Image? of(int page) => _images[page]?.image;

  bool broken(int page) => _broken.contains(page);

  @visibleForTesting
  Iterable<int> get kept => _images.keys;

  /// Draws [pages] (page and width in pixels) for [who], the most urgent
  /// first. Screens on top of each other each keep what they need.
  void want(Object who, List<(int page, int width)> pages) {
    if (_disposed) return;
    // The last one asks for what is in sight.
    _asked.remove(who);
    final asked = [pages, ..._asked.values];
    _asked[who] = pages;
    final all = <int, int>{};
    for (final (page, width) in asked.expand((p) => p)) {
      final most = math.sqrt(SheetSource.maxPixels * source.ratio(page)).floor();
      all[page] = math.max(all[page] ?? 0, width.clamp(1, most));
    }
    _wanted = [for (final e in all.entries) (e.key, e.value)];
    _images.removeWhere((page, have) {
      if (all.containsKey(page)) return false;
      have.image.dispose();
      return true;
    });
    unawaited(_run());
  }

  /// [who] is gone.
  void release(Object who) => _asked.remove(who);

  bool _missing((int, int) w) {
    if (_broken.contains(w.$1)) return false;
    final have = _images[w.$1];
    // A few pixels are not worth drawing it again.
    return have == null || have.asked < w.$2 * 0.97;
  }

  Future<void> _run() async {
    if (_busy) return;
    _busy = true;
    try {
      while (!_disposed) {
        final next = _wanted.where(_missing).firstOrNull;
        if (next == null) return;
        final (page, width) = next;
        ui.Image? image;
        try {
          image = await source.render(page, width);
        } catch (e, st) {
          if (!_disposed) talker.handle(e, st, 'Page $page');
        }
        if (_disposed) {
          image?.dispose();
          return;
        }
        if (image == null) {
          _broken.add(page);
        } else if (!_wanted.any((w) => w.$1 == page)) {
          image.dispose(); // turned on in the meantime
          continue;
        } else {
          _images.remove(page)?.image.dispose();
          _images[page] = (image: image, asked: width);
        }
        notifyListeners();
      }
    } finally {
      _busy = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final i in _images.values) {
      i.image.dispose();
    }
    _images.clear();
    source.dispose();
    super.dispose();
  }
}

/// Null when the file is not on this device.
final sheetPagesProvider = FutureProvider.autoDispose
    .family<SheetPages?, SheetFile>((ref, sheet) async {
  final source =
      await openSheet(ref.read(attachmentCacheServiceProvider), sheet);
  if (source == null) return null;
  if (!ref.mounted) {
    source.dispose();
    return null;
  }
  final pages = SheetPages(source);
  ref.onDispose(pages.dispose);
  return pages;
}, retry: (_, _) => null);

/// The table of contents of an open file.
final sheetEntriesProvider = FutureProvider.autoDispose
    .family<List<SheetEntry>, SheetFile>((ref, sheet) async {
  final pages = await ref.watch(sheetPagesProvider(sheet).future);
  try {
    return await pages?.source.entries() ?? const [];
  } catch (e, st) {
    if (ref.mounted) talker.handle(e, st, 'Table of contents');
    return const [];
  }
}, retry: (_, _) => null);

/// The pages of a book of many pieces; null for any other file.
final bookPagesProvider =
    FutureProvider.autoDispose.family<int?, SheetFile>((ref, sheet) async {
  final divided = await ref.watch(pagePlanProvider(sheet.id)
      .selectAsync((p) => p.marks.any((m) => m.last != null)));
  try {
    return await bookPages(
        ref.read(attachmentCacheServiceProvider), sheet.files.first,
        divided: divided);
  } catch (_) {
    return null; // damaged; whoever opens it is told
  }
}, retry: (_, _) => null);

/// Whether [song] has neither text nor notes: with files it is only pages.
bool onlyPages(Song song) =>
    !hasChordProText(song.bodyChordPro) && (song.scoreDoc ?? '').isEmpty;

/// What [look] leaves of [full], which is disposed.
Future<ui.Image> cutPicture(ui.Image full, PageLook look) async {
  if (!look.cuts) return full;
  final left = look.left * full.width;
  final top = look.top * full.height;
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImage(full, ui.Offset(-left, -top), ui.Paint());
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(
      (full.width - left - look.right * full.width).round(),
      (full.height - top - look.bottom * full.height).round(),
    );
  } finally {
    picture.dispose();
    full.dispose();
  }
}
