import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';
import 'package:songsetcentral/core/notation/verovio_view.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/my_voice.dart';
import 'package:songsetcentral/features/songs/data/reading_profile.dart';
import 'package:songsetcentral/features/songs/data/song_export.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/my_part_bar.dart';
import 'package:songsetcentral/features/songs/widgets/sectioned_sheet_view.dart';
import 'package:songsetcentral/features/songs/widgets/version_banner.dart';
import 'package:songsetcentral/features/songs/widgets/view_sheet.dart';
import 'package:songsetcentral/features/songs/data/ink.dart';
import 'package:songsetcentral/features/songs/data/ink_layers.dart';
import 'package:songsetcentral/features/songs/widgets/ink_view.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Notes as they came, or everything of the song together.
enum NotationMode {
  /// Classical notes with their text.
  notes,

  /// Notes, text, chords and tablature as layers that are shown or not.
  combined,
}

/// The notes of a song in the reader. Parts, layers, key and capo are chosen in
/// one sheet ([showViewSheet]), so the music gets the page. What is chosen is
/// kept for the song.
class NotationView extends ConsumerStatefulWidget {
  const NotationView({
    super.key,
    required this.songId,
    this.mode = NotationMode.notes,
    this.transpose = 0,
    this.onTranspose,
  });

  final String songId;
  final NotationMode mode;

  /// The person's own moving, on top of version and setlist.
  final int transpose;
  final ValueChanged<int>? onTranspose;

  @override
  ConsumerState<NotationView> createState() => _NotationViewState();
}

class _NotationViewState extends ConsumerState<NotationView> {
  String? _selectedId;
  MusicEvent? _selectedEvent;
  double _tempoFactor = 1.0;
  bool _loop = false;
  int _loopFrom = 0;
  int? _loopTo; // null = to the end
  ({String id, int request})? _jump;
  ({String xml, double ratio, int request})? _print;

  int _maxMeasure(SongScore score, Set<String> visible) {
    var max = 0;
    for (final p in score.parts) {
      if (!visible.contains(p.id)) continue;
      for (final m in p.measures) {
        if (m.index > max) max = m.index;
      }
    }
    return max;
  }

  /// Plays (or stops) the currently visible parts at the chosen tempo — the
  /// "hear/solo my part" feature. Schedule is built from the live SongView
  /// visibility, so soloing a voice both shows and sounds only that line.
  Future<void> _togglePlay(
      SongPlayer player, SongScore score, Set<String> visible) async {
    final status = player.status.value;
    if (status == PlaybackStatus.playing || status == PlaybackStatus.loading) {
      await player.stop();
      return;
    }
    final l10n = context.l10n;
    final bpm =
        ref.read(songProvider(widget.songId)).value?.bpm?.toDouble() ?? 100.0;
    final maxM = _maxMeasure(score, visible);
    final region = _loop
        ? (
            fromMeasure: _loopFrom.clamp(0, maxM),
            toMeasure: (_loopTo ?? maxM).clamp(_loopFrom, maxM),
          )
        : null;
    final schedule = buildPlaybackSchedule(
      score,
      visibleParts: visible,
      tempoFactor: _tempoFactor,
      defaultBpm: bpm,
      region: region,
    );
    if (schedule.isEmpty) {
      _snack(l10n.playbackNoNotes);
      return;
    }
    try {
      await player.play(schedule, loop: _loop);
    } on PlaybackException catch (e) {
      _snack(e.reason == PlaybackException.noSoundfont
          ? l10n.playbackNoSoundfont
          : l10n.playbackError);
    }
  }

  /// Jumps to the first bar of a step of the order: scrolls the notes there
  /// and marks its first note.
  void _goTo(SongScore score, Set<String> visible, SequenceStep step) {
    final bar = (step.from ?? 1) - 1;
    for (final (p, part) in score.parts.indexed) {
      if (!visible.contains(part.id)) continue;
      for (final m in part.measures) {
        if (m.index != bar || m.voices.every((v) => v.events.isEmpty)) continue;
        final voice = m.voices.indexWhere((v) => v.events.isNotEmpty);
        final id = scoreElementId(p, m.index, voice, 0);
        setState(() {
          _selectedId = id;
          _selectedEvent = null;
          _jump = (id: id, request: (_jump?.request ?? 0) + 1);
          if (_loop) {
            _loopFrom = bar;
            _loopTo = (step.to ?? step.from ?? 1) - 1;
          }
        });
        return;
      }
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// What is shown, on paper: notes as they are engraved, or the sheet.
  Future<void> _printView(
      SongScore score, ShownScore shown, Set<ScoreLayer> layers) async {
    final song = ref.read(songProvider(widget.songId)).value;
    if (song == null) return;
    if (layers.contains(ScoreLayer.notes) || layers.contains(ScoreLayer.tab)) {
      setState(() => _print = (
            xml: songScoreToMusicXml(score,
                visibleParts: shown.parts,
                options:
                    MusicXmlOptions.view(layers: layers, capo: shown.capo)),
            ratio: notesPageHeight / notesPageWidth,
            request: (_print?.request ?? 0) + 1,
          ));
      return;
    }
    await shareSongPdf(
      song,
      document: scoreSheetDocument(score, shown),
      look: SheetLook(
        chords: layers.contains(ScoreLayer.chords),
        text: layers.contains(ScoreLayer.text),
        chorus: context.l10n.sectionChorus,
        note: shown.capo == 0 ? '' : context.l10n.viewCapoAt(shown.capo),
      ),
    );
  }

  Future<void> _printed(List<Uint8List> pages) async {
    final song = ref.read(songProvider(widget.songId)).value;
    if (song == null || pages.isEmpty) {
      _snack(context.l10n.viewPrintFailed);
      return;
    }
    final capo = ref.read(songViewProvider(widget.songId)).value?.capo ?? 0;
    await shareNotesPdf(song, pages,
        note: capo == 0 || widget.mode == NotationMode.notes
            ? ''
            : context.l10n.viewCapoAt(capo));
  }

  void _onTapElement(SongScore score, String svgId) {
    final address = parseScoreElementId(svgId);
    final event = address?.resolve(score);
    setState(() {
      _selectedId = address == null
          ? null
          : scoreElementId(address.partIndex, address.measureIndex,
              address.voiceIndex, address.eventIndex);
      _selectedEvent = event;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final combined = widget.mode == NotationMode.combined;
    final request = songRequest(widget.songId);
    final scoreAsync = combined
        ? ref.watch(combinedScoreProvider(request))
        : ref.watch(songScoreProvider(widget.songId));
    ref.watch(songViewProvider(widget.songId));

    return scoreAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const Center(child: ErrorState()),
      data: (original) {
        if (original == null || original.parts.isEmpty) {
          return Padding(
            padding: AppTokens.pagePadding,
            child: EmptyState(
              icon: Icons.music_note_outlined,
              title: l10n.notationEmptyTitle,
              message: l10n.notationEmptyBody,
            ),
          );
        }
        final score = _moved(original);
        final shown = ShownScore.watch(ref, widget.songId, score);
        final layers = combined
            ? shown.layers
            : const {ScoreLayer.notes, ScoreLayer.text};
        final visible = shown.parts;
        final mine = ref.watch(myPartProvider(widget.songId));
        final controller = ref.read(songViewProvider(widget.songId).notifier);
        final player = ref.watch(songPlayerProvider);
        final maxBar = _maxMeasure(score, visible);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              label: combined
                  ? readingLabel(l10n, ReadingView.of(layers))
                  : l10n.viewTitle,
              detail: [
                if (score.parts.length > 1 && visible.length == 1)
                  score.partById(visible.first)?.name ?? '',
                if (combined &&
                    shown.capo > 0 &&
                    layers.contains(ScoreLayer.chords))
                  l10n.viewCapoAt(shown.capo),
                if (widget.transpose != 0)
                  '${widget.transpose > 0 ? '+' : ''}${widget.transpose}',
              ].where((t) => t.isNotEmpty).join(' · '),
              onView: () => showViewSheet(
                context,
                songId: widget.songId,
                score: score,
                layers: combined,
                transpose: widget.transpose,
                onTranspose: widget.onTranspose,
                onPrint: () => _printView(score, shown, layers),
              ),
              onEdit: () => context.push(combined
                  ? '/songs/${widget.songId}/score-text'
                  : '/songs/${widget.songId}/notation-edit'),
              editTooltip:
                  combined ? l10n.scoreTextEdit : l10n.notationEdit,
              playStatus: player.status,
              onPlayStop: () => _togglePlay(player, score, visible),
              tempoFactor: _tempoFactor,
              onTempo: (v) => setState(() => _tempoFactor = v),
              loop: _loop,
              onLoopToggle: () => setState(() => _loop = !_loop),
            ),
            if (mine != null)
              MyPartBar(
                part: mine,
                score: score,
                active: !shown.ownParts,
                onChoose: controller.setVisible,
                onShowAll: () => controller
                    .setVisible({for (final p in score.parts) p.id}),
              ),
            if (combined)
              LayerNotes(songId: widget.songId, score: score, shown: shown),
            if (_loop)
              _LoopRangeBar(
                from: _loopFrom,
                to: (_loopTo ?? maxBar).clamp(_loopFrom, maxBar),
                max: maxBar,
                onFrom: (d) => setState(() {
                  _loopFrom = (_loopFrom + d).clamp(0, maxBar);
                  if (_loopTo != null && _loopTo! < _loopFrom) {
                    _loopTo = _loopFrom;
                  }
                }),
                onTo: (d) => setState(() {
                  _loopTo = ((_loopTo ?? maxBar) + d).clamp(_loopFrom, maxBar);
                }),
              ),
            SequenceBar(
              songId: widget.songId,
              onStep: (s) => _goTo(score, visible, s),
            ),
            const Divider(height: 1),
            Expanded(
              child: layers.contains(ScoreLayer.notes) ||
                      layers.contains(ScoreLayer.tab) &&
                          ScoreContents(score).tab
                  ? _buildStaff(score, visible, layers, shown.capo)
                  : ScoreSheet(score: score, shown: shown),
            ),
            if (_selectedEvent != null) _SelectionBanner(event: _selectedEvent!),
          ],
        );
      },
    );
  }

  SongScore? _base;
  SongScore? _result;
  int _by = 0;

  /// The score in the key the person chose; moved once, not on every build.
  SongScore _moved(SongScore score) {
    if (widget.transpose == 0) return score;
    if (!identical(_base, score) || _by != widget.transpose) {
      _base = score;
      _by = widget.transpose;
      _result = transposeScore(score, widget.transpose);
    }
    return _result!;
  }

  Widget _buildStaff(SongScore score, Set<String> visible,
      Set<ScoreLayer> layers, int capo) {
    final l10n = context.l10n;
    if (!verovioViewSupported) {
      return Center(
        child: Padding(
          padding: AppTokens.pagePadding,
          child: Text(l10n.notationUnsupported, textAlign: TextAlign.center),
        ),
      );
    }
    final xml = songScoreToMusicXml(
      score,
      visibleParts: visible,
      options: MusicXmlOptions.view(layers: layers, capo: capo),
    );
    final target = scoreInk(
      widget.songId,
      ref
          .watch(songVersionViewProvider(songRequest(widget.songId)))
          .value
          ?.version
          ?.id,
      visible,
    );
    final look = ref.watch(inkLookProvider(target));
    return Column(
      children: [
        Expanded(
          child: VerovioView(
            musicXml: xml,
            selectedElementId: _selectedId,
            scrollTo: _jump,
            print: _print,
            onPages: _printed,
            onElementTap: (id) => _onTapElement(score, id),
            ink: (
              strokes: InkStroke.encode(look.state.strokes),
              tool: look.state.tool?.name ?? '',
              under: InkStroke.encode(look.under),
            ),
            onInk: (json) => ref
                .read(inkProvider(look.active).notifier)
                .change(InkStroke.decode(json)),
          ),
        ),
        InkBar(
          target: target,
          onShowParts: (ids) => ref
              .read(songViewProvider(widget.songId).notifier)
              .setVisible({...ids}),
        ),
      ],
    );
  }
}

/// Text and chords of the notes without the notes: what a guitarist reads.
class ScoreSheet extends StatelessWidget {
  const ScoreSheet({
    super.key,
    required this.score,
    required this.shown,
    this.fontScale = 1,
  });

  final SongScore score;
  final ShownScore shown;
  final double fontScale;

  @override
  Widget build(BuildContext context) => SectionedSheetView(
        document: scoreSheetDocument(score, shown),
        showChords: shown.layers.contains(ScoreLayer.chords),
        showText: shown.layers.contains(ScoreLayer.text) ||
            !shown.layers.contains(ScoreLayer.chords),
        fontScale: fontScale,
      );
}

/// The sheet of [score] with chords as gripped.
ChordProDocument scoreSheetDocument(SongScore score, ShownScore shown) {
  final doc = ChordProDocument.parse(songScoreToChordPro(
    score,
    visibleParts: shown.parts,
    textFromAnyPart: true,
  ));
  if (shown.capo == 0) return doc;
  final key = doc.key == null ? null : transposeKeyText(doc.key!, -shown.capo);
  return transposeText(doc, -shown.capo, targetKey: key);
}

/// Says what the song does not have of what should be shown, and offers to get
/// it where that is possible.
class LayerNotes extends ConsumerWidget {
  const LayerNotes({
    super.key,
    required this.songId,
    required this.score,
    required this.shown,
  });

  final String songId;
  final SongScore score;
  final ShownScore shown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final has = ScoreContents(score);
    final song = ref.watch(originalSongProvider(songId)).value;
    final merge = ref.watch(songMergeProvider(songId));
    final text = song != null && hasChordProText(song.bodyChordPro);
    final marks = merge?.state == JoinState.review.name
        ? marksOf(merge!).length
        : 0;
    final notes = <String>[
      if (shown.layers.contains(ScoreLayer.chords) && !has.chords)
        l10n.missingChords,
      if (shown.layers.contains(ScoreLayer.text) && has.sung.isEmpty)
        l10n.missingText
      else if (shown.layers.contains(ScoreLayer.text) &&
          shown.drawn &&
          !shown.parts.any(has.sung.contains))
        l10n.missingTextHere([
          for (final p in score.parts)
            if (has.sung.contains(p.id)) p.name,
        ].join(', ')),
      if (shown.layers.contains(ScoreLayer.tab) && !has.tab) l10n.missingTab,
    ];
    final outdated =
        merge != null && song != null && SongJoiner.outdated(merge, song);
    final canJoin = text &&
        (outdated ||
            merge == null && (!has.chords || has.sung.isEmpty));
    // The person's own joined notes that the group does not have (like this).
    final versions = ref.watch(songVersionsProvider(songId)).value ?? const [];
    final mine =
        versions.where((v) => v.id == merge?.versionId).firstOrNull;
    final given = versions.any((v) => v.joined && v.workspaceId != null);
    final canGive = mine != null &&
        marks == 0 &&
        !outdated &&
        ref.watch(joinedTargetsProvider(songId)).isNotEmpty &&
        !versions.any((v) =>
            v.joined && v.workspaceId != null && v.scoreDoc == mine.scoreDoc);
    if (notes.isEmpty && marks == 0 && !outdated && !canGive) {
      return const SizedBox.shrink();
    }
    final muted = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: context.palette.muted);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
      child: Wrap(
        spacing: AppTokens.space8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (outdated) Text(l10n.joinOutdated, style: muted),
          for (final n in notes) Text(n, style: muted),
          if (marks > 0)
            TextButton.icon(
              onPressed: () => context.push('/songs/$songId/score-text'),
              icon: const Icon(LucideIcons.eye, size: 16),
              label: Text(l10n.reviewPlaces(marks, l10n.reviewTitle)),
            ),
          if (canGive)
            TextButton.icon(
              onPressed: () => giveJoinedNotes(context, ref, songId),
              icon: const Icon(LucideIcons.users, size: 16),
              label: Text(
                  given ? l10n.joinedGiveAgain : l10n.joinedGiveShort),
            ),
          if (canJoin)
            TextButton.icon(
              onPressed: () => joinSong(context, ref, songId),
              icon: const Icon(LucideIcons.combine, size: 16),
              label: Text(outdated ? l10n.joinAgain : l10n.joinNow),
            ),
        ],
      ),
    );
  }
}

/// Joins text and notes of one song and says what came out.
Future<void> joinSong(
    BuildContext context, WidgetRef ref, String songId) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final joiner = ref.read(songJoinerProvider);
  final state =
      await joiner.merge(songId, versionName: l10n.joinVersionName);
  final merge = await joiner.mergeOf(songId);
  messenger.showSnackBar(SnackBar(
    content: Text(switch (state) {
      JoinState.ready => l10n.joinReady,
      JoinState.review => l10n.joinReview(marksOf(merge!).length),
      JoinState.failed => l10n.joinFailed,
    }),
  ));
}

/// Gives the joined notes to a group: at once when there is only one, else
/// after asking which.
Future<void> giveJoinedNotes(
    BuildContext context, WidgetRef ref, String songId) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final groups = ref.read(joinedTargetsProvider(songId));
  final group = groups.length < 2
      ? groups.firstOrNull
      : await showDialog<Workspace>(
          context: context,
          builder: (context) => SimpleDialog(
            title: Text(l10n.chooseGroup),
            children: [
              for (final g in groups)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, g),
                  child: Text(g.name),
                ),
            ],
          ),
        );
  if (group == null) return;
  final done = await ref.read(songJoinerProvider).giveToGroup(
      songId, group.id, versionName: l10n.joinVersionName);
  if (done) {
    messenger.showSnackBar(
        SnackBar(content: Text(l10n.joinedGiven(group.name))));
  }
}

/// One line above the music: what is shown, and playing it.
class _Header extends StatelessWidget {
  const _Header({
    required this.label,
    required this.detail,
    required this.onView,
    required this.onEdit,
    required this.editTooltip,
    required this.playStatus,
    required this.onPlayStop,
    required this.tempoFactor,
    required this.onTempo,
    required this.loop,
    required this.onLoopToggle,
  });

  final String label;
  final String detail;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final String editTooltip;
  final ValueListenable<PlaybackStatus> playStatus;
  final VoidCallback onPlayStop;
  final double tempoFactor;
  final ValueChanged<double> onTempo;
  final bool loop;
  final VoidCallback onLoopToggle;

  static const List<double> _tempoSteps = [0.5, 0.75, 1.0, 1.25, 1.5];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space8, vertical: AppTokens.space4),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: onView,
                icon: const Icon(LucideIcons.layers, size: 18),
                label: Text(
                  detail.isEmpty ? label : '$label · $detail',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          ValueListenableBuilder<PlaybackStatus>(
            valueListenable: playStatus,
            builder: (context, status, _) {
              final busy = status == PlaybackStatus.playing ||
                  status == PlaybackStatus.loading;
              return IconButton(
                tooltip: busy ? l10n.playbackStop : l10n.playbackPlay,
                onPressed: onPlayStop,
                icon: status == PlaybackStatus.loading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(busy ? LucideIcons.square : LucideIcons.play),
              );
            },
          ),
          PopupMenuButton<double>(
            tooltip: l10n.playbackTempo,
            initialValue: tempoFactor,
            icon: Badge(
              isLabelVisible: tempoFactor != 1,
              label: Text('${(tempoFactor * 100).round()} %'),
              child: const Icon(LucideIcons.gauge),
            ),
            onSelected: (v) => v == -1 ? onLoopToggle() : onTempo(v),
            itemBuilder: (context) => [
              for (final f in _tempoSteps)
                CheckedPopupMenuItem(
                  value: f,
                  checked: f == tempoFactor,
                  child: Text(l10n.playbackTempoValue((f * 100).round())),
                ),
              const PopupMenuDivider(),
              CheckedPopupMenuItem(
                value: -1,
                checked: loop,
                child: Text(l10n.playbackLoop),
              ),
            ],
          ),
          IconButton(
            tooltip: editTooltip,
            icon: const Icon(LucideIcons.pencil),
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }
}

class _SelectionBanner extends StatelessWidget {
  const _SelectionBanner({required this.event});

  final MusicEvent event;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final label = event.isRest || event.pitches.isEmpty
        ? l10n.notationRest
        : event.pitches.map(_pitchName).join(' · ');
    return Material(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space16,
          vertical: AppTokens.space12,
        ),
        child: Row(
          children: [
            Icon(Icons.touch_app_outlined,
                size: 18, color: theme.colorScheme.onPrimaryContainer),
            const SizedBox(width: AppTokens.space8),
            Expanded(
              child: Text(
                l10n.notationSelected(label),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact bar to set the loop's inclusive measure range (1-based display).
class _LoopRangeBar extends StatelessWidget {
  const _LoopRangeBar({
    required this.from,
    required this.to,
    required this.max,
    required this.onFrom,
    required this.onTo,
  });

  final int from;
  final int to;
  final int max;
  final ValueChanged<int> onFrom; // delta
  final ValueChanged<int> onTo;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space12, vertical: AppTokens.space4),
        child: Row(
          children: [
            const Icon(Icons.repeat, size: 16),
            const SizedBox(width: AppTokens.space8),
            Text(l10n.playbackLoopMeasures, style: theme.textTheme.labelMedium),
            const Spacer(),
            _MiniStepper(value: from + 1, onDelta: onFrom),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppTokens.space4),
              child: Text('–'),
            ),
            _MiniStepper(value: to + 1, onDelta: onTo),
          ],
        ),
      ),
    );
  }
}

class _MiniStepper extends StatelessWidget {
  const _MiniStepper({required this.value, required this.onDelta});
  final int value;
  final ValueChanged<int> onDelta;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => onDelta(-1),
          icon: const Icon(Icons.remove, size: 18),
        ),
        SizedBox(
          width: 24,
          child: Text('$value', textAlign: TextAlign.center),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => onDelta(1),
          icon: const Icon(Icons.add, size: 18),
        ),
      ],
    );
  }
}

String _pitchName(Pitch p) {
  final accidental = switch (p.alter) {
    2 => '𝄪',
    1 => '♯',
    -1 => '♭',
    -2 => '𝄫',
    _ => '',
  };
  return '${p.step}$accidental${p.octave}';
}
