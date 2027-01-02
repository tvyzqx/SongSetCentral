import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/files/share_file.dart';
import 'package:songsetcentral/core/music/chord_patterns.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/musicxml_score.dart';
import 'package:songsetcentral/core/music/musicxml_writer.dart' show ScoreLayer;
import 'package:songsetcentral/core/music/read_as.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/info_pill.dart';
import 'package:songsetcentral/core/widgets/music_sign.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/chords/chord_sheet.dart';
import 'package:songsetcentral/features/groups/conflict_card.dart';
import 'package:songsetcentral/features/groups/share_song_dialog.dart';
import 'package:songsetcentral/features/practice/data/practice_list.dart';
import 'package:songsetcentral/features/songs/copy_to_mine.dart';
import 'package:songsetcentral/features/songs/data/recent_songs.dart';
import 'package:songsetcentral/features/songs/data/song_export.dart';
import 'package:songsetcentral/features/songs/data/reading_profile.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/song_midi_export.dart';
import 'package:songsetcentral/features/songs/data/song_score_export.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/features/songs/data/edition_providers.dart';
import 'package:songsetcentral/features/songs/data/sheet_source.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/song_actions.dart';
import 'package:songsetcentral/features/songs/widgets/chord_patterns_sheet.dart';
import 'package:songsetcentral/features/songs/widgets/chord_patterns_view.dart';
import 'package:songsetcentral/features/songs/widgets/chord_diagrams_bar.dart';
import 'package:songsetcentral/features/songs/widgets/key_capo.dart';
import 'package:songsetcentral/features/songs/widgets/notation_view.dart';
import 'package:songsetcentral/features/songs/widgets/sectioned_sheet_view.dart';
import 'package:songsetcentral/features/songs/widgets/song_attachments_tab.dart';
import 'package:songsetcentral/features/songs/widgets/song_comments_tab.dart';
import 'package:songsetcentral/features/songs/widgets/song_pdf_tab.dart';
import 'package:songsetcentral/features/songs/widgets/song_versions_tab.dart';
import 'package:songsetcentral/features/songs/widgets/song_voices_tab.dart';
import 'package:songsetcentral/features/songs/widgets/version_banner.dart';
import 'package:songsetcentral/features/songs/widgets/version_choice.dart';
import 'package:songsetcentral/features/songs/widgets/view_sheet.dart';
import 'package:songsetcentral/features/songs/widgets/edition_widgets.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The tabs of the reader, by the names used in its address.
/// [combined] is only there with notes, [pdf] when the song has one.
enum SongTab { sheet, score, combined, pdf, versions, files, voices, comments }

enum InstrumentView { all, guitar, piano, voice, bass, drums }

/// The entry of a set a song is opened from: with its own version, which is
/// changed here when the person may [edit] the set.
typedef SetEntry = ({
  SongRequest request,
  String setId,
  String itemId,
  String setName,
  bool edit,
});

/// The reader: text and chords, notes, and what else belongs to the song. The
/// settings for the chords are in a sheet, or beside the music where there is
/// room, so that the music gets the page.
class SongDetailScreen extends ConsumerStatefulWidget {
  const SongDetailScreen({
    super.key,
    required this.songId,
    this.initialTab,
    this.entry,
  });

  final String songId;

  /// Null = opened from the library.
  final SetEntry? entry;

  /// Null = what there is: the notes when the song has no text.
  final SongTab? initialTab;

  @override
  ConsumerState<SongDetailScreen> createState() => _SongDetailScreenState();
}

class _SongDetailScreenState extends ConsumerState<SongDetailScreen> {
  InstrumentView _view = InstrumentView.all;
  int _transpose = 0;
  bool _nashville = false;
  bool _simplify = false;
  bool _diagrams = false;
  double _fontScale = 1;

  /// The settings beside the music, on wide screens.
  bool _panel = true;

  /// The tab in front, kept when a PDF is added or removed.
  SongTab? _tab;

  SongRequest get _request =>
      widget.entry?.request ?? songRequest(widget.songId);

  /// The version of the set that is changed here; null = nothing is, the key
  /// is only for looking.
  SongVersion? _own(SongVersionView? view) {
    final v = view?.version;
    return (widget.entry?.edit ?? false) && v != null && v.inSet ? v : null;
  }

  /// The original key, and how far what is shown lies above it.
  ({String? key, int steps}) _key(SongVersionView view) {
    final o = originalKeyOf(view);
    return (key: o.key, steps: o.steps + (_own(view) == null ? _transpose : 0));
  }

  /// The steps of what is kept: where resetting leads to. In a set the version
  /// itself is moved, so that is the original.
  int _home(SongVersionView view) =>
      _own(view) == null ? originalKeyOf(view).steps : 0;

  /// To [steps] above the original. In a set the key belongs to its version, in
  /// the library to this look.
  void _move(int steps) {
    final view = ref.read(songVersionViewProvider(_request)).value;
    if (view == null) return;
    final by = steps - originalKeyOf(view).steps;
    final own = _own(view);
    if (own == null) {
      setState(() => _transpose = by);
    } else {
      ref
          .read(songRepositoryProvider)
          .moveVersion(view.original, own.id, by);
    }
  }

  bool get _showChords => _view != InstrumentView.voice;

  @override
  void initState() {
    super.initState();
    _noteOpened();
  }

  @override
  void didUpdateWidget(SongDetailScreen old) {
    super.didUpdateWidget(old);
    if (old.songId == widget.songId) return;
    _transpose = 0;
    _tab = null;
    _noteOpened();
  }

  void _noteOpened() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(recentSongIdsProvider.notifier).opened(widget.songId);
          ref.read(songRepositoryProvider).refreshScore(widget.songId);
        }
      });

  /// Keeps the key as a version, which the song then opens with.
  Future<bool> _saveKey() async {
    final view = ref.read(songVersionViewProvider(_request)).value;
    if (view == null) return false;
    final done =
        await saveKeyAsVersion(context, ref, view: view, steps: _transpose);
    if (done && mounted) setState(() => _transpose = 0);
    return done;
  }

  Widget _tools(
      SongVersionView view, void Function(VoidCallback change) update,
      {required VoidCallback onSaveKey}) {
    final key = _key(view);
    return _Toolbar(
      fontScale: _fontScale,
      onFontScale: (v) => update(() => _fontScale = v),
      view: _view,
      request: _request,
      transpose: key.steps,
      home: _home(view),
      onVersion: widget.entry != null
          ? null
          : () => update(() => _transpose = 0),
      showChords: _showChords,
      nashville: _nashville,
      simplify: _simplify,
      diagrams: _diagrams,
      songKey: key.key,
      onViewChanged: (v) => update(() => _view = v),
      onTranspose: (v) => update(() => _move(v)),
      onSaveKey: widget.entry == null ? onSaveKey : null,
      onToggleNashville: () => update(() => _nashville = !_nashville),
      onToggleSimplify: () => update(() => _simplify = !_simplify),
      onToggleDiagrams: () => update(() => _diagrams = !_diagrams),
    );
  }

  Future<void> _openTools() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        // The music above stays visible while it changes.
        barrierColor: Colors.transparent,
        builder: (context) => StatefulBuilder(
          builder: (context, setSheet) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                  AppTokens.space16, 0, AppTokens.space16, AppTokens.space16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.l10n.songTools,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        tooltip: context.l10n.a11yClose,
                        icon: const Icon(LucideIcons.x),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  Consumer(builder: (context, ref, _) {
                    final view =
                        ref.watch(songVersionViewProvider(_request)).value;
                    if (view == null) return const SizedBox.shrink();
                    return _tools(view, (change) {
                      setState(change);
                      setSheet(() {});
                    }, onSaveKey: () async {
                      if (await _saveKey() && context.mounted) {
                        Navigator.pop(context);
                      }
                    });
                  }),
                ],
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewAsync = ref.watch(songVersionViewProvider(_request));
    final entry = widget.entry;
    final attachments = ref.watch(songAttachmentsProvider(widget.songId));
    // Which tab to begin with depends on the files too.
    final songAsync = attachments.isLoading && !attachments.hasValue
        ? const AsyncLoading<Song?>()
        : viewAsync.whenData((v) => v?.song);
    final sheets = sheetsOf(attachments.value ?? const []);
    final hasPdf = sheets.isNotEmpty;
    final hasScore = (viewAsync.value?.scoreDoc ?? '').isNotEmpty;
    final reading = ref.watch(songReadingProvider(widget.songId));
    final joined = ref.watch(songJoinedProvider(widget.songId));

    return songAsync.when(
      loading: () => const Scaffold(body: LoadingState()),
      error: (_, _) => Scaffold(appBar: AppBar(), body: const ErrorState()),
      data: (song) {
        if (song == null) {
          return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
        }
        final wide = MediaQuery.sizeOf(context).width >= kPanelBreakpoint;
        final tabs = [
          for (final t in SongTab.values)
            if ((t != SongTab.pdf || hasPdf) &&
                // The set has its version; the others are in the library.
                (t != SongTab.versions || entry == null) &&
                (t != SongTab.combined || hasScore))
              t,
        ];
        final first = _tab ??
            widget.initialTab ??
            // Notes and text together for those who read notes, and for songs
            // that were joined.
            (hasScore &&
                    (reading == null
                        ? joined
                        : reading.layers.contains(ScoreLayer.notes))
                ? SongTab.combined
                : hasChordProText(song.bodyChordPro)
                ? SongTab.sheet
                : (song.scoreDoc ?? '').isNotEmpty
                    ? SongTab.score
                    : hasPdf
                        ? SongTab.pdf
                        : SongTab.sheet);
        return DefaultTabController(
          key: ValueKey((hasPdf, hasScore)),
          length: tabs.length,
          // The PDF in front was removed: its file list is next.
          initialIndex: tabs.indexOf(tabs.contains(first) ? first : SongTab.files),
          child: Scaffold(
            appBar: AppBar(
              title: Text(song.title, overflow: TextOverflow.ellipsis),
              actions: [
                _ToolsButton(
                  onTab: (i) => _tab = tabs[i],
                  onPressed: () => wide
                      ? setState(() => _panel = !_panel)
                      : _openTools(),
                ),
                IconButton(
                  tooltip: l10n.stageMode,
                  icon: const Icon(LucideIcons.maximize),
                  onPressed: () => context.push(entry != null
                      ? Uri(
                          path: '/setlists/${entry.setId}/run',
                          queryParameters: {'item': entry.itemId},
                        ).toString()
                      : '/songs/${song.id}/stage'
                          '${_transpose == 0 ? '' : '?t=$_transpose'}'),
                ),
                _OverflowMenu(
                    songId: song.id, request: _request, entry: entry),
              ],
              bottom: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  for (final t in tabs)
                    Tab(
                      text: switch (t) {
                        SongTab.sheet => l10n.songTabSheet,
                        SongTab.score => l10n.songTabScore,
                        SongTab.combined => l10n.songTabCombined,
                        SongTab.pdf => sheets.any((f) => f.isPdf)
                            ? l10n.songTabPdf
                            : l10n.songTabPictures,
                        SongTab.versions => l10n.songTabVersions,
                        SongTab.files => l10n.songTabAttachments,
                        SongTab.voices => l10n.songTabVoices,
                        SongTab.comments => l10n.songTabComments,
                      },
                    ),
                ],
              ),
            ),
            body: _Tabs(
              still: hasPdf ? tabs.indexOf(SongTab.pdf) : null,
              children: [
                _SheetTab(
                  versionView: viewAsync.value!,
                  song: song,
                  request: _request,
                  keyAt: _key(viewAsync.value!),
                  transpose: _transpose,
                  showChords: _showChords,
                  nashville: _nashville,
                  simplify: _simplify,
                  diagrams: _diagrams,
                  fontScale: _fontScale,
                  panel: wide && _panel
                      ? _tools(viewAsync.value!, setState, onSaveKey: _saveKey)
                      : null,
                  onTools: () => wide
                      ? setState(() => _panel = true)
                      : _openTools(),
                  onMatch: entry != null
                      ? null
                      : (by) => setState(() => _transpose = by),
                  pitch: ref.watch(readingPitchProvider).value ??
                      InstrumentPitch.c,
                ),
                NotationView(
                  songId: song.id,
                  request: _request,
                  transpose: _transpose,
                  origin: originalKeyOf(viewAsync.value!),
                  home: _home(viewAsync.value!),
                  onVersion: entry != null
                      ? null
                      : () => setState(() => _transpose = 0),
                  onTranspose: _move,
                  onSaveKey: entry == null ? _saveKey : null,
                  voicesTab: tabs.indexOf(SongTab.voices),
                ),
                if (hasScore)
                  NotationView(
                    songId: song.id,
                    mode: NotationMode.combined,
                    request: _request,
                    transpose: _transpose,
                    origin: originalKeyOf(viewAsync.value!),
                  home: _home(viewAsync.value!),
                  onVersion: entry != null
                      ? null
                      : () => setState(() => _transpose = 0),
                    onTranspose: _move,
                    onSaveKey: entry == null ? _saveKey : null,
                    voicesTab: tabs.indexOf(SongTab.voices),
                  ),
                if (hasPdf) SongPdfTab(songId: song.id),
                if (entry == null) SongVersionsTab(songId: song.id),
                SongAttachmentsTab(songId: song.id),
                SongVoicesTab(songId: song.id, version: _request.version),
                SongCommentsTab(songId: song.id),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The pages of the tabs. On [still], swiping sideways moves the page of the
/// PDF instead of changing the tab.
class _Tabs extends StatelessWidget {
  const _Tabs({required this.still, required this.children});

  final int? still;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tabs = DefaultTabController.of(context);
    return ListenableBuilder(
      listenable: tabs,
      builder: (context, _) => TabBarView(
        physics: tabs.index == still
            ? const NeverScrollableScrollPhysics()
            : null,
        children: children,
      ),
    );
  }
}

/// Opens the settings for text and chords; only on that tab.
class _ToolsButton extends StatelessWidget {
  const _ToolsButton({required this.onPressed, required this.onTab});

  final VoidCallback onPressed;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    final tabs = DefaultTabController.of(context);
    return ListenableBuilder(
      listenable: tabs,
      builder: (context, _) {
        onTab(tabs.index);
        if (tabs.index != SongTab.sheet.index) return const SizedBox.shrink();
        return IconButton(
          tooltip: context.l10n.songTools,
          icon: const Icon(LucideIcons.slidersHorizontal),
          onPressed: onPressed,
        );
      },
    );
  }
}

class _SheetTab extends ConsumerWidget {
  const _SheetTab({
    required this.versionView,
    required this.request,
    required this.keyAt,
    required this.song,
    required this.transpose,
    required this.showChords,
    required this.nashville,
    required this.simplify,
    required this.diagrams,
    required this.fontScale,
    required this.panel,
    required this.onTools,
    required this.onMatch,
    required this.pitch,
  });

  /// What the person's instrument is in.
  final InstrumentPitch pitch;

  final SongVersionView versionView;
  final SongRequest request;

  /// The key before moving, and by how much it is moved.
  final ({String? key, int steps}) keyAt;
  final Song song;
  final int transpose;
  final bool showChords;
  final bool nashville;
  final bool simplify;
  final bool diagrams;

  final double fontScale;

  /// The settings, when they are beside the music.
  final Widget? panel;

  /// Opens the settings: key and capo are changed there.
  final VoidCallback onTools;

  /// Moves the text into the key of the notes; null = not here.
  final ValueChanged<int>? onMatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final capo = ref.watch(songCapoProvider(request)).fret;
    final by = transpose + pitch.semitones - capo;
    final hasKey = song.songKey != null && song.songKey!.isNotEmpty;
    final parsed = ChordProDocument.parse(song.bodyChordPro);
    final base = simplify ? parsed.simplified() : parsed;
    final gripped = by == 0
        ? base
        : transposeText(base, by,
            targetKey: hasKey ? transposeKey(song.songKey!, by) : null);
    final numbers = nashville && hasKey;
    final doc = numbers ? base.toNashville(song.songKey!) : gripped;
    void open(String chord) {
      // A number stands for the chord in the key that is played now.
      final symbol = numbers
          ? Chord.fromNashville(chord, transposeKey(song.songKey!, by))
                  ?.toString() ??
              chord
          : chord;
      showChordSheet(context, symbol, capo: capo);
    }

    final hasContent = doc.sections.any((s) => s.lines.isNotEmpty);

    final sheet = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppTokens.space16, AppTokens.space8, AppTokens.space16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MetaHeader(
                song: song,
                songKey: keyAt.key,
                // Numbers stand for the key it is kept in.
                transpose: nashville ? keyAt.steps - transpose : keyAt.steps,
                // Numbers and words alone do not change with a capo.
                capo: !showChords || nashville ? null : capo,
                onTools: onTools,
              ),
              EditionBar(songId: versionView.original.id),
              VersionBanner(view: versionView),
              _Conflicts(view: versionView),
              if (pitch != InstrumentPitch.c)
                Text(
                  l10n.pitchShown(pitchName(l10n, pitch)),
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: context.palette.muted),
                ),
              if (onMatch case final match?)
                _KeyOfNotes(
                    song: song, transpose: transpose, onMatch: match),
              if (showChords)
                PatternsBar(
                    songId: song.id, patterns: doc.patterns, onChord: open),
              if (showChords && diagrams)
                ChordDiagramsBar(document: gripped, onChord: open),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space8),
        Expanded(
          child: !hasContent
              ? Center(
                  child: Text(
                    l10n.songNoSheet,
                    style: TextStyle(color: context.palette.muted),
                  ),
                )
              : SectionedSheetView(
                  document: doc,
                  showChords: showChords,
                  fontScale: fontScale,
                  onChord: open,
                ),
        ),
      ],
    );
    if (panel == null) return sheet;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 264,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: panel,
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(child: sheet),
      ],
    );
  }
}

/// Text and notes that were joined may be written in different keys: says so,
/// and moves the text over when wanted.
class _KeyOfNotes extends ConsumerWidget {
  const _KeyOfNotes({
    required this.song,
    required this.transpose,
    required this.onMatch,
  });

  final Song song;
  final int transpose;
  final ValueChanged<int> onMatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shift = ref.watch(songMergeProvider(song.id))?.shift ?? 0;
    final key = song.songKey ?? '';
    if (shift == 0 || transpose == shift || key.isEmpty) {
      return const SizedBox.shrink();
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          context.l10n.notesInKey(spelled(transposeKey(key, shift))),
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: context.palette.muted),
        ),
        TextButton(
          onPressed: () => onMatch(shift),
          child: Text(context.l10n.notesMatchKey),
        ),
      ],
    );
  }
}

/// Changes of the song or its version that wait for a decision.
class _Conflicts extends ConsumerWidget {
  const _Conflicts({required this.view});

  final SongVersionView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = view.original;
    final version = view.version;
    bool open(String? conflict, String? error) =>
        conflict != null || error != null;
    if (!open(song.conflictJson, song.syncError) &&
        !open(version?.conflictJson, version?.syncError)) {
      return const SizedBox.shrink();
    }
    final repo = ref.read(serverRepositoryProvider);
    return ConstrainedBox(
      constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.5),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: AppTokens.space12),
        child: Column(
          children: [
            ConflictCard.song(song, repo, key: ValueKey(song.conflictJson)),
            if (version != null)
              ConflictCard.version(version, repo,
                  key: ValueKey(version.conflictJson)),
          ],
        ),
      ),
    );
  }
}

class _MetaHeader extends StatelessWidget {
  const _MetaHeader({
    required this.song,
    required this.songKey,
    required this.transpose,
    required this.capo,
    required this.onTools,
  });

  final Song song;

  /// Before moving.
  final String? songKey;
  final int transpose;

  /// Null = it plays no part here.
  final int? capo;
  final VoidCallback onTools;

  static final _pill = OutlinedButton.styleFrom(
    // Low to look at, but still 48 dp to touch.
    minimumSize: const Size(48, 36),
    tapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final key = songKey;
    final sounding = key == null ? null : transposeKey(key, transpose);
    final (now, original) = (spelled(sounding ?? ''), spelled(key ?? ''));
    return Wrap(
          spacing: AppTokens.space8,
          runSpacing: AppTokens.space4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (song.artist != null && song.artist!.isNotEmpty)
              Text(
                song.artist!,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: context.palette.muted),
              ),
            if (sounding != null || transpose != 0)
              _signButton(
                MusicSign.key,
                transpose == 0
                    ? now
                    : isKey(key)
                        ? l10n.songKeyMovedShort(
                            now, signedSteps(transpose), original)
                        : [if (key != null) original, signedSteps(transpose)].join(' '),
                transpose == 0
                    ? l10n.songKeyNow(now)
                    : isKey(key)
                        ? l10n.songKeyMoved(
                            now, signedSteps(transpose), original)
                        : '${l10n.songKeyTitle} '
                            '${[if (key != null) original, signedSteps(transpose)].join(' ')}',
              ),
            if (capo != null)
              _signButton(
                MusicSign.capo,
                capoShort(l10n, capo!, sounding),
                capo == 0
                    ? l10n.viewCapoNone
                    : capoText(l10n, capo!, sounding),
              ),
            if (song.bpm != null)
              InfoPill(
                label: '${song.bpm} BPM',
                icon: LucideIcons.activity,
                color: theme.colorScheme.tertiary,
              ),
            if (song.genre != null && song.genre!.isNotEmpty)
              InfoPill(label: song.genre!, color: context.palette.muted),
            if (song.durationSeconds != null)
              InfoPill(
                label: '${(song.durationSeconds! / 60).round()} min',
                icon: LucideIcons.clock,
                color: context.palette.muted,
              ),
          ],
    );
  }

  /// The sign says what it is; the word is for screen readers and on holding.
  Widget _signButton(MusicSign sign, String text, String name) => Tooltip(
        message: name,
        excludeFromSemantics: true,
        child: OutlinedButton.icon(
          style: _pill,
          icon: MusicSignIcon(sign, size: 16),
          label: Text(text, semanticsLabel: name),
          onPressed: onTools,
        ),
      );
}

class _Toolbar extends ConsumerWidget {
  const _Toolbar({
    required this.fontScale,
    required this.onFontScale,
    required this.view,
    required this.transpose,
    required this.home,
    required this.onVersion,
    required this.showChords,
    required this.nashville,
    required this.simplify,
    required this.diagrams,
    required this.songKey,
    required this.onViewChanged,
    required this.request,
    required this.onTranspose,
    required this.onSaveKey,
    required this.onToggleNashville,
    required this.onToggleSimplify,
    required this.onToggleDiagrams,
  });

  final double fontScale;
  final ValueChanged<double> onFontScale;
  final InstrumentView view;
  final int transpose;

  /// The steps of the version that is shown.
  final int home;

  /// Another version was chosen; null = not here.
  final VoidCallback? onVersion;
  final bool showChords;
  final bool nashville;
  final bool simplify;
  final bool diagrams;
  final String? songKey;
  final ValueChanged<InstrumentView> onViewChanged;
  final ValueChanged<int> onTranspose;
  final SongRequest request;
  final VoidCallback? onSaveKey;
  final VoidCallback onToggleNashville;
  final VoidCallback onToggleSimplify;
  final VoidCallback onToggleDiagrams;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    String viewLabel(InstrumentView v) => switch (v) {
          InstrumentView.all => l10n.instrumentAll,
          InstrumentView.guitar => l10n.instrumentGuitar,
          InstrumentView.piano => l10n.instrumentPiano,
          InstrumentView.voice => l10n.instrumentVoice,
          InstrumentView.bass => l10n.instrumentBass,
          InstrumentView.drums => l10n.instrumentDrums,
        };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // First: what is changed most often while playing.
        if (onVersion != null)
          VersionChoice(songId: request.songId, onChosen: onVersion),
        if (showChords && !nashville) ...[
          KeyChoice(
            songKey: songKey,
            transpose: transpose,
            version: home,
            onTranspose: onTranspose,
            onSave: onSaveKey,
          ),
          const SizedBox(height: AppTokens.space8),
          SongCapoChoice(
            request: request,
            sounding:
                songKey == null ? null : transposeKey(songKey!, transpose),
          ),
          const SizedBox(height: AppTokens.space12),
        ],
        Text(l10n.instrumentView, style: theme.textTheme.titleSmall),
        const SizedBox(height: AppTokens.space4),
        Wrap(
          spacing: AppTokens.space8,
          children: [
            for (final v in InstrumentView.values)
              ChoiceChip(
                label: Text(viewLabel(v)),
                selected: view == v,
                onSelected: (_) => onViewChanged(v),
              ),
          ],
        ),
        const SizedBox(height: AppTokens.space8),
        Row(
          children: [
            Flexible(
              child: Text(l10n.settingsTextSize,
                  style: theme.textTheme.titleSmall),
            ),
            Expanded(
              child: Slider(
                value: fontScale,
                min: 0.8,
                max: 2,
                divisions: 12,
                activeColor: theme.colorScheme.secondary,
                label: '${(fontScale * 100).round()} %',
                semanticFormatterCallback: (v) => '${(v * 100).round()} %',
                onChanged: onFontScale,
              ),
            ),
          ],
        ),
        if (showChords) ...[
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                avatar: const Icon(LucideIcons.hash, size: 15),
                label: Text(l10n.songNashville),
                selected: nashville,
                onSelected:
                    songKey == null ? null : (_) => onToggleNashville(),
              ),
              Semantics(
                label: l10n.songSimplifyChordsHint,
                child: FilterChip(
                  avatar: const Icon(LucideIcons.minimize2, size: 15),
                  label: Text(l10n.songSimplifyChords),
                  selected: simplify,
                  onSelected: (_) => onToggleSimplify(),
                ),
              ),
              FilterChip(
                avatar: const Icon(LucideIcons.music3, size: 15),
                label: Text(l10n.chordDiagramsTitle),
                selected: diagrams,
                onSelected: (_) => onToggleDiagrams(),
              ),
              if (patternsOf(ref
                          .watch(songVersionViewProvider(request))
                          .value
                          ?.song
                          .bodyChordPro ??
                      '')
                  .isNotEmpty)
                FilterChip(
                  avatar: const Icon(LucideIcons.repeat, size: 15),
                  label: Text(l10n.patterns),
                  selected: ref
                          .watch(songViewProvider(request.songId))
                          .value
                          ?.patterns ??
                      true,
                  onSelected: ref
                      .read(songViewProvider(request.songId).notifier)
                      .setPatterns,
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          const PitchChoice(),
          if (nashville && songKey != null)
            Padding(
              padding: const EdgeInsets.only(top: AppTokens.space4),
              child: Text(
                '${l10n.songNashville} · ${spelled(transposeKey(songKey!, home))}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: context.palette.muted),
              ),
            ),
        ],
      ],
    );
  }
}

class _OverflowMenu extends ConsumerWidget {
  const _OverflowMenu(
      {required this.songId, required this.request, required this.entry});

  final String songId;
  final SongRequest request;

  /// In a set only what is about its version is offered.
  final SetEntry? entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final song = ref.watch(originalSongProvider(songId)).value;
    final editable = song == null || ref.watch(songEditableProvider(song));
    final targets = ref.watch(songTargetsProvider);
    final view = ref.watch(songVersionViewProvider(request)).value;
    final mayPatterns = view != null && patternsHome(ref, view) != null;
    final shared = song?.serverId != null;
    final edition = ref.watch(editionOfProvider(songId));
    final copyable = song != null &&
        edition == null &&
        ref.watch(songCopyableProvider(song));
    final practicing =
        ref.watch(practiceSongIdsProvider).value?.contains(songId) ?? false;
    return PopupMenuButton<String>(
      icon: const Icon(LucideIcons.moreVertical),
      onSelected: (value) async {
        switch (value) {
          case 'details':
            context.push('/songs/$songId/details');
            return;
          case 'edit':
            editSong(context, ref, songId, request: request);
            return;
          case 'patterns':
            final view = ref.read(songVersionViewProvider(request)).value;
            if (view != null) showPatternsSheet(context, view);
            return;
          case 'start_from':
            startSetVersionFrom(context, ref, songId, entry!.itemId);
            return;
          case 'library':
            context.push('/songs/$songId');
            return;
          case 'apart':
            takeSongApart(context, ref, songId);
            return;
          case 'give_joined':
            giveJoinedNotes(context, ref, songId);
            return;
          case 'favorite':
            ref
                .read(songRepositoryProvider)
                .setFavorite(songId, !(song?.isFavorite ?? false));
            return;
          case 'practice':
            togglePractice(context, ref, songId);
            return;
          case 'to_set':
            if (song != null) addToSetlist(context, ref, song);
            return;
        }
        if (value == 'export_cho' ||
            value == 'export_pdf' ||
            value == 'export_pdf2' ||
            value == 'export_midi' ||
            value == 'export_musicxml') {
          final repo = ref.read(songRepositoryProvider);
          // What is on the screen: the version in use, in its key.
          final view =
              ref.read(songVersionViewProvider(request)).value;
          if (view == null) return;
          final song = view.song;
          switch (value) {
            case 'export_cho':
              await shareChordPro(song);
            case 'export_pdf':
              await shareSongPdf(song);
            case 'export_pdf2':
              await shareSongPdf(song, columns: 2);
            case 'export_midi':
              final ok = await shareSongMidi(song);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.songExportMidiNoChords)),
                );
              }
            case 'export_musicxml':
              final original = await repo.originalScore(songId);
              final bytes = original?.fileKey == null ||
                      view.scoreDoc != view.original.scoreDoc ||
                      view.scoreTranspose != 0
                  ? null
                  : await repo.readFile(original!.fileKey!);
              if (bytes != null) {
                // The notes as they were added, byte for byte.
                final name = original!.title ?? '${song.title}.musicxml';
                await shareBytes(
                  bytes,
                  name: name,
                  mimeType: mimeTypeOf(name),
                  subject: song.title,
                );
                return;
              }
              final score = ref.read(songRequestScoreProvider(request)).value;
              if (score == null) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.songExportMusicXmlNoScore)),
                  );
                }
              } else {
                await shareSongScoreMusicXml(score, title: song.title);
              }
          }
          return;
        }
        if (value == 'export_combined') {
          final score = ref.read(combinedScoreProvider(request)).value;
          final song =
              ref.read(songVersionViewProvider(request)).value?.song;
          if (score != null && song != null) {
            await shareSongScoreMusicXml(score,
                title: '${song.title} (${l10n.songTabCombined})');
          }
          return;
        }
        if (value == 'share') {
          final song = ref.read(originalSongProvider(songId)).value;
          if (song != null && context.mounted) {
            await shareSongDialog(context, ref, song);
          }
          return;
        }
        if (value == 'copy_personal') {
          final id = await copyToMine(context, ref, [songId]);
          if (id != null && context.mounted) context.push('/songs/$id');
          return;
        }
        if (value == 'own') {
          context.push('/songs/${edition!.own.id}');
          return;
        }
        if (value == 'edit_original') {
          if (context.mounted) context.push('/songs/$songId/edit');
          return;
        }
        if (value == 'replace_score') {
          final messenger = ScaffoldMessenger.of(context);
          final file = await pickFile(
              extensions: const ['musicxml', 'xml', 'mxl']);
          if (file == null) return;
          final score = MusicXmlScoreImport.fromBytes(file.bytes);
          if (score == null) {
            messenger
                .showSnackBar(SnackBar(content: Text(l10n.songImportFailed)));
            return;
          }
          final repo = ref.read(songRepositoryProvider);
          await repo.saveSongScore(songId, score);
          await repo.setOriginalScore(songId, file.bytes, fileName: file.name);
          messenger.showSnackBar(
              SnackBar(content: Text(l10n.songReplaceScoreDone)));
          return;
        }
        if (value == 'report') {
          await reportSong(context, ref, song!);
          return;
        }
        if (value == 'delete' &&
            await deleteSong(context, ref, songId) &&
            context.mounted) {
          context.pop();
        }
      },
      itemBuilder: (context) => [
        menuItem('details', LucideIcons.info, l10n.songMetadata),
        if (entry?.edit ?? true)
          menuItem('edit', LucideIcons.pencil,
              entry == null ? l10n.songEdit : l10n.setVersionEdit),
        if (entry == null && mayPatterns)
          menuItem('patterns', LucideIcons.repeat, l10n.patterns),
        if (entry?.edit ?? false)
          menuItem('start_from', LucideIcons.gitBranch, l10n.setVersionFrom),
        if (entry != null)
          menuItem('library', LucideIcons.music, l10n.setSongInLibrary),
        if (entry == null && ref.watch(songMergeProvider(songId)) != null)
          menuItem('apart', LucideIcons.split, l10n.joinTakeApart),
        if (entry == null &&
            ref.watch(songMergeProvider(songId))?.versionId != null &&
            ref.watch(joinedTargetsProvider(songId)).isNotEmpty)
          menuItem('give_joined', LucideIcons.users, l10n.joinedGive),
        menuItem(
          'favorite',
          song?.isFavorite ?? false ? Icons.star : Icons.star_border,
          song?.isFavorite ?? false
              ? l10n.favoriteRemove
              : l10n.favoriteAdd,
        ),
        menuItem(
          'practice',
          LucideIcons.target,
          practicing ? l10n.practiceListRemove : l10n.practiceListAdd,
        ),
        if (entry == null)
          menuItem('to_set', LucideIcons.listPlus, l10n.songAddToSet),
        if (entry == null && (shared ? editable : targets.isNotEmpty))
          menuItem('share', LucideIcons.users, shared ? l10n.shareChange : l10n.shareWithGroup),
        if (entry == null &&
            shared &&
            copyable)
          menuItem('copy_personal', LucideIcons.copy, l10n.copyToPersonal),
        if (entry == null && edition != null)
          menuItem('own', LucideIcons.check, l10n.copyIsHere),
        const PopupMenuDivider(),
        menuItem('export_cho', LucideIcons.fileText, l10n.songExportChordPro),
        menuItem('export_pdf', LucideIcons.fileDown, l10n.songExportPdf),
        menuItem('export_pdf2', LucideIcons.columns, l10n.songExportPdf2),
        menuItem('export_midi', LucideIcons.music4, l10n.songExportMidi),
        menuItem('export_musicxml', LucideIcons.fileAudio, l10n.songExportMusicXml),
        if (ref.watch(songMergeProvider(songId))?.versionId != null)
          menuItem('export_combined', LucideIcons.combine, l10n.exportCombined),
        if (entry == null && songReportable(song))
          menuItem('report', LucideIcons.flag, l10n.reportContent),
        if (entry == null && editable) const PopupMenuDivider(),
        if (entry == null && editable)
          menuItem('edit_original', LucideIcons.pencil, l10n.songEditOriginal),
        if (entry == null && editable)
          menuItem('replace_score', LucideIcons.fileInput, l10n.songReplaceScore),
        if (entry == null && editable)
          menuItem('delete', LucideIcons.trash2, l10n.songDelete),
      ],
    );
  }
}
