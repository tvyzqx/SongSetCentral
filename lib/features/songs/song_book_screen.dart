import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:printing/printing.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/media/image_compression.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/read_as.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/notation/verovio_view.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/date_groups.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/reading_profile.dart';
import 'package:songsetcentral/features/songs/data/song_book.dart';
import 'package:songsetcentral/features/songs/data/song_export.dart';
import 'package:songsetcentral/features/songs/data/song_extras.dart';
import 'package:songsetcentral/features/songs/data/song_io.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/song_pdf_tab.dart';
import 'package:songsetcentral/features/songs/widgets/view_sheet.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Several songs as one PDF: of a set, or those that were chosen. Each as text,
/// notes or its own PDF, in the key and with the parts the person reads.
class SongBookScreen extends ConsumerStatefulWidget {
  const SongBookScreen({super.key, this.setlistId, this.songIds = const []});

  final String? setlistId;
  final List<String> songIds;

  @override
  ConsumerState<SongBookScreen> createState() => _SongBookScreenState();
}

/// One song as it is played here.
typedef _Entry = ({String key, SongRequest request});

class _SongBookScreenState extends ConsumerState<SongBookScreen> {
  final _title = TextEditingController();
  final _line = TextEditingController();
  bool _named = false;
  final Map<String, BookPart> _parts = {};
  final Map<String, ShownScore> _looks = {};
  int? _done; // songs that are ready; null = not running
  String _now = '';

  // The engraver, only there while a book is made.
  String? _xml;
  Completer<void>? _ready;
  Completer<List<Uint8List>>? _pages;
  ({String xml, double ratio, int request})? _print;
  int _prints = 0;

  @override
  void dispose() {
    _title.dispose();
    _line.dispose();
    super.dispose();
  }

  List<_Entry> _entries() => widget.setlistId == null
      ? [
          for (final id in widget.songIds)
            (key: id, request: songRequest(id)),
        ]
      : [
          for (final i
              in ref.watch(setlistItemsProvider(widget.setlistId!)).value ??
                  const <SetlistItem>[])
            if (i.songId != null)
              (
                key: i.id,
                request: songRequest(i.songId!,
                    version: i.versionId, keyOverride: i.keyOverride),
              ),
        ];

  void _name() {
    if (_named) return;
    final id = widget.setlistId;
    final set = id == null ? null : ref.watch(setlistProvider(id)).value;
    if (id != null && set == null) return;
    _named = true;
    _title.text = set?.name ?? context.l10n.bookTitle;
    final date = set?.gigDate;
    _line.text = [
      ?set == null ? null : ref.read(groupNameProvider(set.workspaceId)),
      if (date != null)
        DateFormat.yMMMMd(Localizations.localeOf(context).toString())
            .format(date),
    ].join(' · ');
  }

  /// What there is of a song, the best for this person first.
  List<BookPart> _there(_Entry e) {
    final view = ref.watch(songVersionViewProvider(e.request)).value;
    if (view == null) return const [];
    final text = hasChordProText(view.song.bodyChordPro);
    final notes = ref.watch(combinedScoreProvider(e.request)).value != null;
    final pdf = pdfsOf(
            ref.watch(songAttachmentsProvider(e.request.songId)).value ??
                const [])
        .isNotEmpty;
    final reads = ref
            .watch(songReadingProvider(e.request.songId))
            ?.layers
            .contains(ScoreLayer.notes) ??
        !text;
    return [
      if (notes && reads) BookPart.notes,
      if (text) BookPart.text,
      if (notes && !reads) BookPart.notes,
      if (pdf) BookPart.pdf,
    ];
  }

  Future<List<Uint8List>> _engrave(String xml) async {
    if (_ready == null) {
      _ready = Completer();
      setState(() => _xml = xml);
    }
    await _ready!.future.timeout(const Duration(seconds: 60));
    final pages = _pages = Completer();
    if (!mounted) return const [];
    setState(() => _print = (
          xml: xml,
          ratio: 740 / 547,
          request: ++_prints,
        ));
    return pages.future.timeout(const Duration(seconds: 90));
  }

  Future<List<Uint8List>> _pdf(SongAttachment file) async {
    final bytes = await ref.read(attachmentCacheServiceProvider).bytesOf(file);
    if (bytes == null) return const [];
    final look = await ref.read(songExtrasProvider).plan(file.id);
    final document = await PdfDocument.openData(bytes, sourceName: file.id);
    final out = <Uint8List>[];
    try {
      for (final n in look.pages(document.pages.length)) {
        final page = document.pages[n - 1];
        // 200 dots per inch over the width of the paper.
        const width = 1520;
        final full = width / (1 - look.left - look.right);
        final fullHeight = full * page.height / page.width;
        final height =
            (fullHeight * (1 - look.top - look.bottom)).round();
        final image = await page.render(
          x: (look.left * full).round(),
          y: (look.top * fullHeight).round(),
          width: width,
          height: height,
          fullWidth: full,
          fullHeight: fullHeight,
          backgroundColor: 0xFFFFFFFF,
        );
        if (image == null) continue;
        final picture = await image.createImage();
        image.dispose();
        final png = await picture.toByteData(format: ui.ImageByteFormat.png);
        picture.dispose();
        if (png == null) continue;
        out.add(await ImageCompression.toUploadBytes(
            Uint8List.sublistView(png)));
      }
    } finally {
      await document.dispose();
    }
    return out;
  }

  Future<BookSong?> _make(_Entry e, BookPart part) async {
    final l10n = context.l10n;
    final view = ref.read(songVersionViewProvider(e.request)).value;
    if (view == null) return null;
    final song = view.song;
    final score = ref.read(combinedScoreProvider(e.request)).value;
    final shown = _looks[e.key];
    switch (part) {
      case BookPart.none:
        return null;
      case BookPart.text:
        final pitch =
            ref.read(readingPitchProvider).value ?? InstrumentPitch.c;
        final capo =
            ref.read(songCapoProvider(e.request)).fret;
        final by = pitch.semitones - capo;
        var doc = ChordProDocument.parse(song.bodyChordPro);
        if (by != 0) {
          doc = transposeText(doc, by,
              targetKey: song.songKey == null
                  ? null
                  : transposeKey(song.songKey!, by));
        }
        return BookSong.text(
          song,
          document: doc,
          look: SheetLook(
            chorus: l10n.sectionChorus,
            note: capo == 0 ? '' : l10n.viewCapoAt(capo),
          ),
        );
      case BookPart.notes:
        if (score == null || shown == null) return null;
        final layers =
            shown.drawn ? shown.layers : {...shown.layers, ScoreLayer.notes};
        return BookSong.pages(
          song,
          await _engrave(songScoreToMusicXml(
            readAs(score, shown.pitch),
            visibleParts: shown.parts,
            options: MusicXmlOptions.view(
                layers: layers, 
                capo: shown.capo,
                autoClef: shown.view.autoClef,
                verses: shown.verses),
          )),
        );
      case BookPart.pdf:
        final files = pdfsOf(
            await ref.read(songAttachmentsProvider(e.request.songId).future));
        return files.isEmpty
            ? null
            : BookSong.pages(song, await _pdf(files.first));
    }
  }

  Future<void> _create(List<_Entry> entries, Map<String, BookPart> parts) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final title = _title.text.trim().isEmpty ? l10n.bookTitle : _title.text.trim();
    final songs = <BookSong>[];
    final missing = <String>[];
    setState(() => _done = 0);
    try {
      for (final (i, e) in entries.indexed) {
        final part = parts[e.key] ?? BookPart.none;
        final name =
            ref.read(songVersionViewProvider(e.request)).value?.song.title ?? '';
        if (!mounted) return;
        setState(() {
          _done = i;
          _now = name;
        });
        if (part == BookPart.none) continue;
        BookSong? made;
        try {
          made = await _make(e, part);
        } catch (x, st) {
          talker.handle(x, st, 'Song book: one song');
        }
        if (made == null || made.document == null && made.pages.isEmpty) {
          missing.add(name);
          // Better the text than nothing.
          made = part == BookPart.text ? null : await _make(e, BookPart.text);
          if (made?.document?.sections.isEmpty ?? true) continue;
        }
        songs.add(made!);
      }
      if (songs.isEmpty) throw StateError('empty');
      final bytes = await buildSongBook(
        title: title,
        line: _line.text.trim(),
        contents: l10n.bookContents,
        songs: songs,
      );
      await Printing.sharePdf(
          bytes: bytes, filename: '${fileStemFor(title)}.pdf');
      if (missing.isNotEmpty) {
        messenger.showSnackBar(
            SnackBar(content: Text(l10n.bookMissing(missing.join(', ')))));
      }
    } catch (e, st) {
      talker.handle(e, st, 'Song book');
      messenger.showSnackBar(SnackBar(content: Text(l10n.bookFailed)));
    } finally {
      _ready = null;
      if (mounted) {
        setState(() {
          _done = null;
          _xml = null;
          _print = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    _name();
    final entries = _entries();
    final there = {for (final e in entries) e.key: _there(e)};
    // Looked at here, so that the choices are loaded when the book is made.
    for (final e in entries) {
      ref.watch(songCapoProvider(e.request));
      final score = ref.watch(combinedScoreProvider(e.request)).value;
      if (score != null) {
        _looks[e.key] = ShownScore.watch(ref, e.request, score);
      }
    }
    final parts = {
      for (final e in entries)
        e.key: _parts[e.key] ?? there[e.key]!.firstOrNull ?? BookPart.none,
    };
    final count = parts.values.where((p) => p != BookPart.none).length;
    final done = _done;
    String label(BookPart p) => switch (p) {
          BookPart.text => l10n.bookText,
          BookPart.notes => l10n.bookNotes,
          BookPart.pdf => l10n.bookPdf,
          BookPart.none => l10n.bookLeaveOut,
        };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.bookTitle)),
      body: Stack(
        children: [
          // The engraver has to be on the page to work.
          if (_xml case final xml?)
            Positioned(
              left: 0,
              bottom: 0,
              width: 4,
              height: 4,
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: VerovioView(
                    musicXml: xml,
                    print: _print,
                    onReady: () {
                      if (!(_ready?.isCompleted ?? true)) _ready!.complete();
                    },
                    onPages: (p) {
                      if (!(_pages?.isCompleted ?? true)) _pages!.complete(p);
                    },
                  ),
                ),
              ),
            ),
          Positioned.fill(
            child: ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: ListView(
                padding: const EdgeInsets.only(bottom: AppTokens.space24),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppTokens.space12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l10n.bookHint,
                            style: TextStyle(color: context.palette.muted)),
                        const SizedBox(height: AppTokens.space12),
                        TextField(
                          controller: _title,
                          decoration:
                              InputDecoration(labelText: l10n.bookName),
                        ),
                        const SizedBox(height: AppTokens.space12),
                        TextField(
                          controller: _line,
                          decoration:
                              InputDecoration(labelText: l10n.bookLine),
                        ),
                        const SizedBox(height: AppTokens.space12),
                        if (done != null) ...[
                          LinearProgressIndicator(
                              value: entries.isEmpty
                                  ? null
                                  : done / entries.length),
                          const SizedBox(height: AppTokens.space4),
                          Semantics(
                            liveRegion: true,
                            child: Text(l10n.bookProgress(
                                done, entries.length, _now)),
                          ),
                        ] else
                          FilledButton.icon(
                            onPressed: count == 0
                                ? null
                                : () => _create(entries, parts),
                            icon: const Icon(LucideIcons.book, size: 18),
                            label: Text(
                                '${l10n.bookCreate} (${l10n.bookSongs(count)})'),
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  if (entries.isEmpty)
                    EmptyState(
                        icon: LucideIcons.book, title: l10n.setlistsEmptyTitle),
                  for (final (i, e) in entries.indexed)
                    StudioRow(
                      leading: SizedBox(width: 24, child: Text('${i + 1}')),
                      title: ref
                              .watch(songVersionViewProvider(e.request))
                              .value
                              ?.song
                              .title ??
                          '…',
                      subtitle:
                          there[e.key]!.isEmpty ? l10n.bookNothing : null,
                      trailing: there[e.key]!.isEmpty
                          ? null
                          : Semantics(
                              label: l10n.bookAs,
                              child: SizedBox(
                                width: 150,
                                child: DropdownButton<BookPart>(
                                isExpanded: true,
                                value: parts[e.key],
                                onChanged: done != null
                                    ? null
                                    : (p) =>
                                        setState(() => _parts[e.key] = p!),
                                items: [
                                  for (final p in [
                                    ...there[e.key]!,
                                    BookPart.none
                                  ])
                                    DropdownMenuItem(
                                        value: p,
                                        child: Text(label(p),
                                            overflow: TextOverflow.ellipsis)),
                                ],
                              ),
                              ),
                            ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
