import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/music_settings.dart';
import 'package:songsetcentral/core/music/read_as.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/notation/verovio_view.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/practice/widgets/range_hint.dart';
import 'package:songsetcentral/features/songs/data/my_voice.dart';
import 'package:songsetcentral/features/songs/data/reading_profile.dart';
import 'package:songsetcentral/features/songs/data/song_export.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/key_capo.dart';
import 'package:songsetcentral/features/songs/widgets/my_part_bar.dart';
import 'package:songsetcentral/features/songs/widgets/practice_track.dart';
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
    this.request,
    this.transpose = 0,
    this.steps,
    this.onTranspose,
    this.onSaveKey,
  });

  final String songId;
  final NotationMode mode;

  /// The version to show; null = as in the library.
  final SongRequest? request;

  /// The person's own moving, on top of version and setlist.
  final int transpose;

  /// How far the version itself is moved, when that is what changes here.
  final int? steps;
  final ValueChanged<int>? onTranspose;

  /// Keeps the key as a version; true = done.
  final Future<bool> Function()? onSaveKey;

  @override
  ConsumerState<NotationView> createState() => _NotationViewState();
}

class _NotationViewState extends ConsumerState<NotationView> {
  SongRequest get _request => widget.request ?? songRequest(widget.songId);

  String? _selectedId;
  MusicEvent? _selectedEvent;
  double _tempoFactor = 1.0;
  bool _loop = false;
  bool _countIn = false;
  bool _picking = false;
  bool _settings = false;
  int? _loopFrom; // null = the whole song
  int? _loopTo;
  int? _barNow;
  PlaybackSchedule? _schedule;
  Timer? _follow;
  late final SongPlayer _playing = ref.read(songPlayerProvider);
  ({String id, int request})? _jump;
  ({String xml, double ratio, int request})? _print;

  @override
  void initState() {
    super.initState();
    _playing;
  }

  @override
  void dispose() {
    if (_follow != null) _playing.stop();
    _follow?.cancel();
    super.dispose();
  }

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

  /// Plays (or stops) the parts that are shown: who shows only their own voice
  /// hears only that one.
  Future<void> _togglePlay(
      SongPlayer player, SongScore score, Set<String> visible) async {
    final status = player.status.value;
    if (status == PlaybackStatus.playing || status == PlaybackStatus.loading) {
      return player.stop();
    }
    await _play(player, score, visible);
  }

  Future<void> _play(SongPlayer player, SongScore score, Set<String> visible,
      {int? from, bool countIn = true}) async {
    final l10n = context.l10n;
    final bpm =
        ref.read(songVersionViewProvider(_request)).value?.song.bpm?.toDouble() ?? 100.0;
    final last = _maxMeasure(score, visible);
    final schedule = buildPlaybackSchedule(
      score,
        voice: ref.read(musicSettingsProvider).voice,
      visibleParts: visible,
      tempoFactor: _tempoFactor,
      defaultBpm: bpm,
      region: _loop && _loopFrom != null
          ? (
              fromMeasure: _loopFrom!.clamp(0, last),
              toMeasure: (_loopTo ?? _loopFrom!).clamp(0, last),
            )
          : null,
      from: from,
      countIn: countIn && _countIn ? 1 : 0,
    );
    if (schedule.isEmpty) return _snack(l10n.playbackNoNotes);
    _schedule = schedule;
    try {
      await player.play(schedule, loop: _loop);
      _follow ??= Timer.periodic(const Duration(milliseconds: 50), (_) {
        final at = player.position;
        final bar = at == null
            ? null
            : _schedule?.barAt(at.inMicroseconds / 1e6);
        if (mounted && bar != _barNow) setState(() => _barNow = bar);
        if (player.status.value != PlaybackStatus.playing) {
          _follow?.cancel();
          _follow = null;
          if (mounted && _barNow != null) setState(() => _barNow = null);
        }
      });
    } on PlaybackException catch (e, st) {
      talker.handle(e, st, 'Playback');
      _snack(e.reason == PlaybackException.noSoundfont
          ? l10n.playbackNoSoundfont
          : l10n.playbackError);
    }
  }

  /// After the tempo or the loop changed: goes on from the present bar.
  void _again(SongPlayer player, SongScore score, Set<String> visible) {
    if (player.status.value != PlaybackStatus.playing) return;
    _play(player, score, visible, from: _barNow, countIn: false);
  }

  /// A bar was tapped while choosing the loop: the first, then the last.
  void _pick(int bar) => setState(() {
        final from = _loopFrom;
        if (from == null || _loopTo != null) {
          _loopFrom = bar;
          _loopTo = null;
        } else {
          _loopFrom = bar < from ? bar : from;
          _loopTo = bar < from ? from : bar;
          _picking = false;
        }
      });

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
            _picking = false;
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
    final song = ref.read(songVersionViewProvider(_request)).value?.song;
    if (song == null) return;
    if (layers.contains(ScoreLayer.notes) || layers.contains(ScoreLayer.tab)) {
      setState(() => _print = (
            xml: songScoreToMusicXml(_read(score, shown.pitch),
                visibleParts: shown.parts,
                options: MusicXmlOptions.view(
                    layers: layers,
                    capo: shown.capo,
                    autoClef: shown.view.autoClef,
                    verses: shown.verses)),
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
    final song = ref.read(songVersionViewProvider(_request)).value?.song;
    if (song == null || pages.isEmpty) {
      _snack(context.l10n.viewPrintFailed);
      return;
    }
    final capo = ref.read(songCapoProvider(_request)).fret;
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
    final request = _request;
    final scoreAsync = combined
        ? ref.watch(combinedScoreProvider(request))
        : ref.watch(songRequestScoreProvider(request));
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
        final steps = widget.steps ?? widget.transpose;
        final key = keyOfScore(original);
        final version = request.version == null || request.version!.isEmpty
            ? ''
            : '?version=${request.version}';
        final shown = ShownScore.watch(ref, request, score);
        final layers = combined
            ? shown.layers
            : const {ScoreLayer.notes, ScoreLayer.text};
        final visible = shown.parts;
        final mine = ref.watch(myPartProvider(request));
        final controller = ref.read(songViewProvider(widget.songId).notifier);
        final player = ref.watch(songPlayerProvider);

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
                if (shown.pitch != InstrumentPitch.c)
                  pitchName(l10n, shown.pitch),
                if (steps != 0)
                  [?keyOfScore(score), '(${signedSteps(steps)})']
                      .join(' '),
              ].where((t) => t.isNotEmpty).join(' · '),
              onView: () => showViewSheet(
                context,
                request: request,
                score: score,
                layers: combined,
                songKey: key == null || widget.steps == null
                    ? key
                    : transposeKey(key, -steps),
                transpose: steps,
                onTranspose: widget.onTranspose,
                onSaveKey: widget.onSaveKey,
                onPrint: () => _printView(score, shown, layers),
              ),
              onEdit: () => context.push(combined
                  ? '/songs/${widget.songId}/score-text$version'
                  : '/songs/${widget.songId}/notation-edit$version'),
              editTooltip:
                  combined ? l10n.scoreTextEdit : l10n.notationEdit,
              playStatus: player.status,
              onPlayStop: () => _togglePlay(player, score, visible),
              settings: _settings,
              changed: _tempoFactor != 1 || _loop,
              onSettings: () => setState(() => _settings = !_settings),
              onSing: () {
                player.stop();
                final one = visible.length == 1 ? visible.first : null;
                context.push(Uri(
                  path: '/songs/${widget.songId}/sing',
                  queryParameters: {
                    'version': ?request.version,
                    'key': ?request.keyOverride,
                    if (widget.transpose != 0) 't': '${widget.transpose}',
                    'part': ?one,
                  },
                ).toString());
              },
              onTrack: () {
                player.stop();
                showPracticeTrack(context, request: request, score: score);
              },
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
            if (_singer(score, visible, mine) case final part?)
              RangeHint(
                score: score,
                partId: part,
                onMove: widget.onTranspose == null
                    ? null
                    : (by) =>
                        widget.onTranspose!(clampTranspose(steps + by)),
              ),
            if (combined)
              LayerNotes(songId: widget.songId, score: score, shown: shown),
            if (_settings)
              _PlayBar(
                tempo: _tempoFactor,
                onTempo: (v) => setState(() => _tempoFactor = v),
                onTempoEnd: () => _again(player, score, visible),
                countIn: _countIn,
                onCountIn: (v) => setState(() => _countIn = v),
                loop: _loop,
                picking: _picking,
                from: _loopFrom,
                to: _loopTo,
                onLoop: (v) {
                  setState(() {
                    _loop = v;
                    _picking = v && _loopFrom == null;
                  });
                  if (!_picking) _again(player, score, visible);
                },
                onPick: () => setState(() {
                  _loopFrom = _loopTo = null;
                  _picking = !_picking;
                }),
              ),
            SequenceBar(
              request: request,
              onStep: (s) => _goTo(score, visible, s),
            ),
            const Divider(height: 1),
            Expanded(
              child: layers.contains(ScoreLayer.notes) ||
                      layers.contains(ScoreLayer.tab) &&
                          ScoreContents(score).tab
                  ? _buildStaff(
                      _read(score, shown.pitch), visible, layers, shown)
                  : ScoreSheet(score: score, shown: shown),
            ),
            if (_selectedEvent != null) _SelectionBanner(event: _selectedEvent!),
          ],
        );
      },
    );
  }

  /// The part the person sings here, as far as that is clear.
  String? _singer(SongScore score, Set<String> visible, MyPart? mine) {
    if (visible.length != 1) return null;
    final part = score.partById(visible.first);
    if (part == null) return null;
    final own = mine != null &&
        mine.match.isClear &&
        mine.match.parts.any((i) => score.parts[i].id == part.id);
    return part.kind == PartKind.voice || own ? part.id : null;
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

  SongScore? _readFrom;
  InstrumentPitch _readFor = InstrumentPitch.c;
  SongScore? _readResult;

  /// As the person's instrument reads it.
  SongScore _read(SongScore score, InstrumentPitch pitch) {
    if (pitch == InstrumentPitch.c) return score;
    if (!identical(_readFrom, score) || _readFor != pitch) {
      _readFrom = score;
      _readFor = pitch;
      _readResult = readAs(score, pitch);
    }
    return _readResult!;
  }

  Widget _buildStaff(SongScore score, Set<String> visible,
      Set<ScoreLayer> layers, ShownScore shown) {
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
      options: MusicXmlOptions.view(
          layers: layers,
          capo: shown.capo,
          autoClef: shown.view.autoClef,
          verses: shown.verses),
    );
    final target = scoreInk(
      widget.songId,
      inkVersion(
          ref.watch(songVersionViewProvider(_request)).value?.version),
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
            barTaps: _picking,
            play: _barNow == null && (!_loop || _loopFrom == null)
                ? null
                : (
                    bar: _barNow,
                    from: _loop ? _loopFrom : null,
                    to: _loop ? _loopTo ?? _loopFrom : null,
                  ),
            onElementTap: (id) {
              if (id.startsWith('measure:')) {
                if (_picking) _pick(int.parse(id.substring(8)));
              } else {
                _onTapElement(score, id);
              }
            },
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
  final by = shown.pitch.semitones - shown.capo;
  if (by == 0) return doc;
  final key = doc.key == null ? null : transposeKey(doc.key!, by);
  return transposeText(doc, by, targetKey: key);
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
    required this.settings,
    required this.changed,
    required this.onSettings,
    required this.onSing,
    required this.onTrack,
  });

  final String label;
  final String detail;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final String editTooltip;
  final ValueListenable<PlaybackStatus> playStatus;
  final VoidCallback onPlayStop;

  /// Whether tempo, loop and count-in are shown, and differ from the usual.
  final bool settings;
  final bool changed;
  final VoidCallback onSettings;
  final VoidCallback onSing;
  final VoidCallback onTrack;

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
          IconButton(
            tooltip: l10n.playSettings,
            isSelected: settings,
            icon: Badge(
              isLabelVisible: changed && !settings,
              smallSize: 8,
              child: const Icon(LucideIcons.gauge),
            ),
            onPressed: onSettings,
          ),
          if (MediaQuery.sizeOf(context).width >= 380)
            IconButton(
              tooltip: l10n.singTitle,
              icon: const Icon(LucideIcons.mic),
              onPressed: onSing,
            ),
          PopupMenuButton<VoidCallback>(
            tooltip: l10n.menuMore,
            onSelected: (run) => run(),
            itemBuilder: (_) => [
              menuItem(onSing, LucideIcons.mic, l10n.singTitle),
              menuItem(onTrack, LucideIcons.headphones, l10n.trackTitle),
              menuItem(onEdit, LucideIcons.pencil, editTooltip),
            ],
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

/// Tempo, count-in and loop of the playback.
class _PlayBar extends StatelessWidget {
  const _PlayBar({
    required this.tempo,
    required this.onTempo,
    required this.onTempoEnd,
    required this.countIn,
    required this.onCountIn,
    required this.loop,
    required this.picking,
    required this.from,
    required this.to,
    required this.onLoop,
    required this.onPick,
  });

  final double tempo;
  final ValueChanged<double> onTempo;
  final VoidCallback onTempoEnd;
  final bool countIn;
  final ValueChanged<bool> onCountIn;
  final bool loop;
  final bool picking;
  final int? from;
  final int? to;
  final ValueChanged<bool> onLoop;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ColoredBox(
      color: context.palette.surfaceAlt,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(l10n.playTempo((tempo * 100).round())),
                Expanded(
                  child: Slider(
                    value: tempo,
                    min: 0.3,
                    max: 1.5,
                    semanticFormatterCallback: (v) => '${(v * 100).round()} %',
                    onChanged: (v) =>
                        // Easy to find the written tempo again.
                        onTempo((v - 1).abs() < 0.02 ? 1 : v),
                    onChangeEnd: (_) => onTempoEnd(),
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: AppTokens.space8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilterChip(
                  label: Text(l10n.playCountIn),
                  selected: countIn,
                  onSelected: onCountIn,
                ),
                FilterChip(
                  label: Text(l10n.playLoop),
                  selected: loop,
                  onSelected: onLoop,
                ),
                if (loop && from != null && !picking)
                  TextButton(
                    onPressed: onPick,
                    child: Text('${l10n.playLoopBars(from! + 1, (to ?? from!) + 1)} · '
                        '${l10n.playLoopChange}'),
                  ),
                if (loop && picking)
                  Text(l10n.playLoopPick,
                      style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ],
        ),
      ),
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
  return spelled('${p.step}$accidental${p.octave}');
}
