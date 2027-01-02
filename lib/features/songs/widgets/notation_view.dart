import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/playback_schedule.dart';
import 'package:songsetcentral/core/audio/song_player.dart';
import 'package:songsetcentral/core/audio/song_player_provider.dart';
import 'package:songsetcentral/core/audio/sound_delay.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/music/harmony_text.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chord.dart' show semitonesBetween;
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/music_settings.dart';
import 'package:songsetcentral/core/music/read_as.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/music/written_out.dart';
import 'package:songsetcentral/core/notation/verovio_view.dart';
import 'package:songsetcentral/core/music/voice_match.dart' show VoiceStatus;
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/chords/chord_sheet.dart';
import 'package:songsetcentral/features/practice/widgets/range_hint.dart';
import 'package:songsetcentral/features/songs/data/my_voice.dart';
import 'package:songsetcentral/features/songs/data/reading_profile.dart';
import 'package:songsetcentral/features/songs/data/song_export.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/chord_patterns_view.dart';
import 'package:songsetcentral/features/songs/widgets/key_capo.dart';
import 'package:songsetcentral/features/songs/widgets/my_part_bar.dart';
import 'package:songsetcentral/features/songs/widgets/practice_track.dart';
import 'package:songsetcentral/features/songs/widgets/sectioned_sheet_view.dart';
import 'package:songsetcentral/features/songs/widgets/version_banner.dart';
import 'package:songsetcentral/features/songs/widgets/view_sheet.dart';
import 'package:songsetcentral/core/widgets/music_sign.dart';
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
    this.origin = (key: null, steps: 0),
    this.home = 0,
    this.onVersion,
    this.onTranspose,
    this.onSaveKey,
    this.voicesTab,
  });

  final String songId;
  final NotationMode mode;

  /// The version to show; null = as in the library.
  final SongRequest? request;

  /// The person's own moving, on top of version and setlist.
  final int transpose;

  /// The original key of the song, and how far what is kept lies above it.
  final ({String? key, int steps}) origin;

  /// Where resetting leads to, in steps from the original.
  final int home;

  /// Another version was chosen; null = that is not possible here.
  final VoidCallback? onVersion;

  /// Moves to so many steps above the original.
  final ValueChanged<int>? onTranspose;

  /// Keeps the key as a version; true = done.
  final Future<bool> Function()? onSaveKey;

  /// Which tab beside this one is for changing the parts; null = none.
  final int? voicesTab;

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

  /// Which bar of the original each bar on the page is, when the notes are
  /// written out; null = they are as they were written. All bars here are those
  /// on the page.
  List<int>? _source;

  /// The number printed at [bar], from 1.
  int _number(int bar) => (_source?.elementAtOrNull(bar) ?? bar) + 1;

  /// The notes were written out, or that was taken back: what was chosen stays
  /// at its bar.
  void _follows(List<int>? source) {
    if (listEquals(source, _source)) return;
    int? moved(int? bar, {int near = 0}) {
      if (bar == null) return null;
      final original = _number(bar) - 1;
      if (source == null) return original;
      return nearestBar(source, original, near: near);
    }

    final start = moved(_start);
    final from = moved(_loopFrom);
    final to = moved(_loopTo, near: from ?? 0);
    _source = source;
    _start = start;
    _loopFrom = from;
    _loopTo = from != null && to != null && to < from ? from : to;
    _selectedId = null;
    _selectedEvent = null;
    _barNow = null;
    if (_schedule != null) {
      _schedule = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _playing.stop();
      });
    }
  }

  /// Where playing begins; null = at the beginning.
  int? _start;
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
    await _play(player, score, visible, from: _start);
  }

  Future<void> _play(SongPlayer player, SongScore score, Set<String> visible,
      {int? from, bool countIn = true}) async {
    final l10n = context.l10n;
    final bpm =
        ref.read(songVersionViewProvider(_request)).value?.song.bpm?.toDouble() ?? 100.0;
    final last = _maxMeasure(score, visible);
    final region = _loop && _loopFrom != null
        ? (
            fromMeasure: _loopFrom!.clamp(0, last),
            toMeasure: (_loopTo ?? _loopFrom!).clamp(0, last),
          )
        : null;
    final count = countIn && _countIn;
    final schedule = buildPlaybackSchedule(
      score,
      voice: ref.read(musicSettingsProvider).voice,
      visibleParts: visible,
      tempoFactor: _tempoFactor,
      defaultBpm: bpm,
      region: region,
      // Without a count-in all of it is there, so that a tap can go back.
      from: count ? from : null,
      countIn: count ? 1 : 0,
    );
    if (schedule.isEmpty) return _snack(l10n.playbackNoNotes);
    final at = count || from == null ? null : _barIn(schedule, from);
    _schedule = schedule;
    _looping = _loop;
    try {
      await player.play(schedule,
          loop: _loop, from: _time(at?.start ?? 0));
      _follow ??= Timer.periodic(const Duration(milliseconds: 50), (_) {
        if (!mounted) return;
        final at = player.position;
        final bar = at == null
            ? null
            : _schedule?.barAt(
                at.inMicroseconds / 1e6 - ref.read(soundDelayProvider));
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

  static Duration _time(double seconds) =>
      Duration(microseconds: (seconds * 1e6).round());

  /// When [bar] sounds: of several times the one nearest to [near].
  static BarTime? _barIn(PlaybackSchedule s, int bar, {double near = 0}) {
    BarTime? best;
    for (final b in s.bars) {
      if (b.bar != bar) continue;
      if (best == null ||
          (b.start - near).abs() < (best.start - near).abs()) {
        best = b;
      }
    }
    return best;
  }

  /// A bar was tapped: playing begins there, or goes on there at once.
  void _tapBar(SongPlayer player, SongScore score, Set<String> visible,
      int bar) {
    if (_start == null) _knowsTaps();
    final status = player.status.value;
    if (status != PlaybackStatus.playing && status != PlaybackStatus.loading) {
      // The same once more: from the beginning again.
      setState(() => _start = _start == bar ? null : bar);
      return;
    }
    setState(() {
      _start = bar;
      // Beyond the loop: it was enough of it.
      if (_loopFrom case final from?
          when _loop && (bar < from || bar > (_loopTo ?? from))) {
        _loop = false;
      }
    });
    final now = (player.position?.inMicroseconds ?? 0) / 1e6;
    final to = _loop == _looping && _schedule != null
        ? _barIn(_schedule!, bar, near: now)
        : null;
    if (to != null && player.seek(_time(to.start))) return;
    _play(player, score, visible, from: bar, countIn: false);
  }

  /// Whether what is playing was begun as a loop.
  bool _looping = false;

  static const _tapsKey = 'notes_taps_known';

  void _knowsTaps() => ref
      .read(sharedPreferencesInstanceProvider)
      .setBool(_tapsKey, true);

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
  void _goTo(SongPlayer player, SongScore score, Set<String> visible,
      SequenceStep step) {
    int placed(int bar, int near) => _source == null
        ? bar
        : nearestBar(_source!, bar, near: near) ?? bar;
    final bar = placed((step.from ?? 1) - 1, _start ?? 0);
    for (final (p, part) in score.parts.indexed) {
      if (!visible.contains(part.id)) continue;
      for (final m in part.measures) {
        if (m.index != bar || m.voices.every((v) => v.events.isEmpty)) continue;
        final voice = m.voices.indexWhere((v) => v.events.isNotEmpty);
        final id = scoreElementId(p, m.index, voice, 0);
        setState(() {
          _selectedId = id;
          _selectedEvent = null;
          _start = bar;
          _jump = (id: id, request: (_jump?.request ?? 0) + 1);
          if (_loop) {
            _loopFrom = bar;
            _loopTo = placed((step.to ?? step.from ?? 1) - 1, bar);
            _picking = false;
          }
        });
        if (player.status.value == PlaybackStatus.playing) {
          _play(player, score, visible, from: bar, countIn: false);
        }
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
            xml: shown.feed(context.l10n, score,
                layers: layers, read: _read(score, shown.pitch)),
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
        note: capo == 0 ||
                widget.mode == NotationMode.notes &&
                    !(ref.read(songViewProvider(widget.songId)).value?.tab ??
                        false)
            ? ''
            : context.l10n.viewCapoAt(capo));
  }

  String? _chordAt(SongScore score, String id) => tappedChord(
        score,
        id,
        by: (ref.read(readingPitchProvider).value ?? InstrumentPitch.c)
                .semitones -
            ref.read(songCapoProvider(_request)).fret,
      );

  /// The bar of what was tapped, and the note, if it was one.
  void _onTapElement(SongPlayer player, SongScore score, Set<String> visible,
      String id) {
    if (!_picking && id.startsWith('harm:')) {
      if (_chordAt(score, id) case final chord?) {
        showChordSheet(context, chord,
            capo: ref.read(songCapoProvider(_request)).fret);
        return;
      }
    }
    final address = parseScoreElementId(id);
    final bar = address?.measureIndex ??
        (id.startsWith('measure:') || id.startsWith('harm:')
            ? int.tryParse(id.split(':')[1])
            : null);
    if (bar == null) return;
    if (_picking) return _pick(bar);
    setState(() {
      _selectedId = address == null
          ? null
          : scoreElementId(address.partIndex, address.measureIndex,
              address.voiceIndex, address.eventIndex);
      _selectedEvent = address?.resolve(score);
    });
    // Another note of the same bar is only looked at.
    if (_start == bar && address != null &&
        player.status.value != PlaybackStatus.playing) {
      return;
    }
    _tapBar(player, score, visible, bar);
    if (_start == null) {
      setState(() {
        _selectedId = null;
        _selectedEvent = null;
      });
    }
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
        final steps = widget.origin.steps + widget.transpose;
        final first = switch (keyOfScore(original)) {
          null => null,
          final now => switch (transposeKey(now, -widget.origin.steps)) {
              // As the song writes it, where it is the same.
              final k
                  when widget.origin.key != null &&
                      isKey(widget.origin.key) &&
                      semitonesBetween(k, widget.origin.key!) == 0 =>
                widget.origin.key,
              final k => k,
            },
        };
        final version = request.version == null || request.version!.isEmpty
            ? ''
            : '?version=${request.version}';
        final shown = ShownScore.watch(ref, request, score);
        final layers = combined
            ? shown.layers
            : shown.plain;
        final visible = shown.parts;
        final out = shown.out(score);
        _follows(out?.source);
        // What is on the page, and what is played.
        final page = out?.score ?? score;
        final mine = ref.watch(myPartProvider(request));
        final controller = ref.read(songViewProvider(widget.songId).notifier);
        final player = ref.watch(songPlayerProvider);
        void track() {
          player.stop();
          showPracticeTrack(context,
              request: request, score: score, parts: visible);
        }

        final drawn = layers.contains(ScoreLayer.notes) ||
            layers.contains(ScoreLayer.tab) && ScoreContents(score).tab;
        final target = scoreInk(
          widget.songId,
          inkVersion(
              ref.watch(songVersionViewProvider(request)).value?.version),
          visible,
        );
        final ink = ref.watch(inkLookProvider(target));
        final drawing = drawn && ink.state.tool != null;

        // The corners and the bar at the edge of a phone belong to the system.
        return SafeArea(
          top: false,
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TopBar(
              musicKey: widget.onTranspose == null
                  ? null
                  : [
                      ?switch (keyOfScore(score)) {
                        final k? => spelled(k),
                        _ => null,
                      },
                      if (steps != 0) '(${signedSteps(steps)})',
                      if (shown.pitch != InstrumentPitch.c)
                        '· ${pitchName(l10n, shown.pitch)}',
                      if (combined &&
                          shown.capo > 0 &&
                          layers.contains(ScoreLayer.chords) ||
                          shown.capo > 0 && layers.contains(ScoreLayer.tab))
                        '· ${l10n.viewCapoAt(shown.capo)}',
                    ].join(' '),
              parts: score.parts.length < 2
                  ? null
                  : visible.length == 1
                      ? score.partById(visible.first)?.name ?? ''
                      : visible.length == score.parts.length
                          ? l10n.notationAllParts
                          : l10n.notesPartsCount(visible.length),
              look: combined
                  ? readingLabel(l10n, ReadingView.of(layers))
                  : l10n.viewTitle,
              onOpen: (section) => showViewSheet(
                context,
                request: request,
                score: score,
                only: section,
                layers: combined,
                songKey: first,
                transpose: steps,
                home: widget.home,
                onVersion: widget.onVersion,
                onTranspose: widget.onTranspose,
                onSaveKey: widget.onSaveKey,
                onPrint: () => _printView(score, shown, layers),
                onTrack: track,
                onVoices: widget.voicesTab == null
                    ? null
                    : () => DefaultTabController.of(context)
                        .animateTo(widget.voicesTab!),
              ),
              onEdit: () => context.push(combined
                  ? '/songs/${widget.songId}/score-text$version'
                  : '/songs/${widget.songId}/notation-edit$version'),
              editTooltip:
                  combined ? l10n.scoreTextEdit : l10n.notationEdit,
              onTrack: track,
              onPrint: () => _printView(score, shown, layers),
            ),
            if (widget.transpose != 0 && widget.onTranspose != null)
              _MovedLine(
                text: switch ((first, keyOfScore(score))) {
                  (final from?, _?) when steps == 0 =>
                    l10n.songKeyNow(l10n.songKeyOriginal(spelled(from))),
                  (final from?, final to?) => l10n.notesMoved(
                      spelled(to), spelled(from), signedSteps(steps)),
                  _ => l10n.notesMovedSteps(signedSteps(steps)),
                },
                onSave: widget.onSaveKey,
                onReset: () => widget.onTranspose!(widget.home),
              )
            else if (ref.watch(songVersionViewProvider(request)).value?.version
                case final version? when !version.inSet)
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space12),
                child: Text(
                  l10n.songShowsVersion(version.name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: context.palette.muted),
                ),
              ),
            // A question stands here; the rest is among key and parts.
            if (mine != null &&
                !shown.ownParts &&
                mine.match.status == VoiceStatus.ambiguous)
              MyPartBar(
                part: mine,
                score: score,
                onChoose: controller.setVisible,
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
            SequenceBar(
              request: request,
              onStep: (s) => _goTo(player, page, visible, s),
            ),
            if (ref.watch(songVersionViewProvider(request)).value?.song
                case final song?)
              PatternsBar(
                songId: widget.songId,
                // The text may be kept in another key than the notes.
                patterns: patternsShown(
                    song,
                    widget.transpose +
                        (ref.watch(songMergeProvider(widget.songId))?.shift ??
                            0) +
                        shown.pitch.semitones -
                        (combined || layers.contains(ScoreLayer.tab)
                            ? shown.capo
                            : 0)),
                onChord: (c) => showChordSheet(context, c,
                    capo: combined || layers.contains(ScoreLayer.tab)
                        ? shown.capo
                        : 0),
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space12),
              ),
            const Divider(height: 1),
            Expanded(
              child: drawn
                  ? _buildStaff(player, score, page, visible, layers, shown, target)
                  : ScoreSheet(score: score, shown: shown),
            ),
            // While drawing only the pens are there.
            if (!drawing) ...[
              _PlayState(
                status: player.status,
                builder: (context, playing) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!playing && _start != null)
                      _StartLine(
                        bar: _number(_start!),
                        event: _selectedEvent,
                        onClear: () => setState(() {
                          _start = null;
                          _selectedId = null;
                          _selectedEvent = null;
                        }),
                      )
                    else if (drawn &&
                        playing &&
                        ref
                                .read(sharedPreferencesInstanceProvider)
                                .getBool(_tapsKey) !=
                            true)
                      Padding(
                        padding: const EdgeInsets.all(AppTokens.space8),
                        child: Text(
                          l10n.notesTapHint,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    if (_settings || _loop)
                      _PlayBar(
                        settings: _settings,
                        tempo: _tempoFactor,
                        onTempo: (v) => setState(() => _tempoFactor = v),
                        onTempoEnd: () => _again(player, page, visible),
                        countIn: _countIn,
                        onCountIn: (v) => setState(() => _countIn = v),
                        loop: _loop,
                        picking: _picking,
                        from: _loopFrom == null
                            ? null
                            : _number(_loopFrom!) - 1,
                        to: _loopTo == null ? null : _number(_loopTo!) - 1,
                        onPick: () => setState(() {
                          _loopFrom = _loopTo = null;
                          _picking = !_picking;
                        }),
                      ),
                    _PlayTools(
                      loading:
                          player.status.value == PlaybackStatus.loading,
                      playing: playing,
                      start: _start == null ? null : _number(_start!) - 1,
                      onPlayStop: () => _togglePlay(player, page, visible),
                      tempo: _tempoFactor,
                      settings: _settings,
                      onSettings: () =>
                          setState(() => _settings = !_settings),
                      loop: _loop,
                      onLoop: () {
                        setState(() {
                          _loop = !_loop;
                          _picking = _loop && _loopFrom == null;
                        });
                        if (!_picking) _again(player, page, visible);
                      },
                      onSing: () {
                        player.stop();
                        final one =
                            visible.length == 1 ? visible.first : null;
                        context.push(Uri(
                          path: '/songs/${widget.songId}/sing',
                          queryParameters: {
                            'version': ?request.version,
                            'key': ?request.keyOverride,
                            if (widget.transpose != 0)
                              't': '${widget.transpose}',
                            'part': ?one,
                          },
                        ).toString());
                      },
                      onInk: !drawn ? null : () => startInk(ref, target),
                    ),
                  ],
                ),
              ),
            ],
          ],
          ),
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

  Widget _buildStaff(SongPlayer player, SongScore moved, SongScore page,
      Set<String> visible,
      Set<ScoreLayer> layers, ShownScore shown, InkTarget target) {
    final score = _read(moved, shown.pitch);
    final l10n = context.l10n;
    if (!verovioViewSupported) {
      return Center(
        child: Padding(
          padding: AppTokens.pagePadding,
          child: Text(l10n.notationUnsupported, textAlign: TextAlign.center),
        ),
      );
    }
    final xml = shown.feed(l10n, moved, layers: layers, read: score);
    final look = ref.watch(inkLookProvider(target));
    final source = _source;
    List<InkStroke> marks(List<InkStroke> strokes) =>
        source == null ? strokes : spreadInk(strokes, source);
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
            placeTaps: true,
            play: _barNow == null &&
                    _start == null &&
                    (!_loop || _loopFrom == null)
                ? null
                : (
                    bar: _barNow ?? _start,
                    from: _loop ? _loopFrom : null,
                    to: _loop ? _loopTo ?? _loopFrom : null,
                  ),
            onElementTap: (id) =>
                _onTapElement(player, page, visible, id),
            ink: (
              strokes: InkStroke.encode(marks(look.state.strokes)),
              tool: look.state.tool?.name ?? '',
              under: InkStroke.encode(marks(look.under)),
            ),
            onInk: (json) => ref
                .read(inkProvider(look.active).notifier)
                .change(source == null
                    ? InkStroke.decode(json)
                    : gatherInk(
                        ref.read(inkProvider(look.active)).strokes,
                        InkStroke.decode(json),
                        source)),
          ),
        ),
        InkBar(
          target: target,
          button: false,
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
        onChord: (c) => showChordSheet(context, c, capo: shown.capo),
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
      if (shown.layers.contains(ScoreLayer.tab))
        if (!has.tab)
          l10n.missingTab
        else if (shown.tabs(l10n, score).octaves case final n when n != 0)
          l10n.tabOctave(n < 0 ? 'low' : 'high', n.abs()),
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

/// Above the music: what is shown. Each button says what is chosen and opens
/// the sheet for it.
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.musicKey,
    required this.parts,
    required this.look,
    required this.onOpen,
    required this.onEdit,
    required this.editTooltip,
    required this.onTrack,
    required this.onPrint,
  });

  /// Null = cannot be changed here.
  final String? musicKey;

  /// Null = there is only one.
  final String? parts;
  final String look;
  final ValueChanged<ViewSection> onOpen;
  final VoidCallback onEdit;
  final String editTooltip;
  final VoidCallback onTrack;
  final VoidCallback onPrint;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget button(ViewSection section, Widget icon, String text, String name) =>
        Tooltip(
          message: name,
          excludeFromSemantics: true,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 40),
              tapTargetSize: MaterialTapTargetSize.padded,
              visualDensity: VisualDensity.standard,
              padding:
                  const EdgeInsets.symmetric(horizontal: AppTokens.space8),
            ),
            onPressed: () => onOpen(section),
            child: Semantics(
              label: text.isEmpty || text == name ? name : '$name: $text',
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon,
                  if (text.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(text,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
    final buttons = [
      if (musicKey case final key?)
        button(ViewSection.key, const MusicSignIcon(MusicSign.key, size: 16),
            key, l10n.songKeyTitle),
      if (parts case final parts?)
        button(ViewSection.parts, const Icon(LucideIcons.users, size: 16),
            parts, l10n.viewParts),
      button(ViewSection.look, const Icon(LucideIcons.layers, size: 16), look,
          l10n.viewTitle),
    ];
    return Padding(
      padding: const EdgeInsets.only(left: AppTokens.space8),
      child: Row(
        children: [
          Expanded(
            child: largeText(context)
                ? Wrap(
                    spacing: AppTokens.space8,
                    children: buttons,
                  )
                : Row(
                    children: [
                      for (final (i, b) in buttons.indexed) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Flexible(child: b),
                      ],
                    ],
                  ),
          ),
          PopupMenuButton<VoidCallback>(
            tooltip: l10n.menuMore,
            icon: const Icon(LucideIcons.moreVertical),
            onSelected: (run) => run(),
            itemBuilder: (_) => [
              menuItem(onEdit, LucideIcons.pencil, editTooltip),
              menuItem(onTrack, LucideIcons.headphones, l10n.trackTitle),
              menuItem(onPrint, LucideIcons.printer, l10n.viewPrint),
            ],
          ),
        ],
      ),
    );
  }
}

/// The song is in another key than it is kept in: keep it, or go back.
class _MovedLine extends StatelessWidget {
  const _MovedLine({
    required this.text,
    required this.onSave,
    required this.onReset,
  });

  final String text;
  final VoidCallback? onSave;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ColoredBox(
      color: context.palette.surfaceAlt,
      child: Padding(
        padding: const EdgeInsets.only(left: AppTokens.space12),
        child: Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: AppTokens.space8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(text),
                  if (onSave != null)
                    TextButton.icon(
                      onPressed: onSave,
                      icon: const Icon(LucideIcons.gitBranch, size: 16),
                      label: Text(l10n.songKeySave),
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: l10n.settingsReset,
              onPressed: onReset,
              icon: const Icon(LucideIcons.undo2, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

/// Builds anew when playing begins or ends.
class _PlayState extends StatelessWidget {
  const _PlayState({required this.status, required this.builder});

  final ValueListenable<PlaybackStatus> status;
  final Widget Function(BuildContext context, bool playing) builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: status,
        builder: (context, s, _) => builder(context,
            s == PlaybackStatus.playing || s == PlaybackStatus.loading),
      );
}

/// Where playing begins, after a tap in the notes.
class _StartLine extends StatelessWidget {
  const _StartLine({
    required this.bar,
    required this.event,
    required this.onClear,
  });

  final int bar;
  final MusicEvent? event;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final note = switch (event) {
      null => null,
      final e when e.isRest || e.pitches.isEmpty => l10n.notationRest,
      final e => e.pitches.map(_pitchName).join(' · '),
    };
    return ColoredBox(
      color: context.palette.surfaceAlt,
      child: Padding(
        padding: const EdgeInsets.only(left: AppTokens.space12),
        child: Row(
          children: [
            Expanded(
              child: Text([l10n.notesStartsAt(bar), ?note].join(' · ')),
            ),
            TextButton(onPressed: onClear, child: Text(l10n.notesFromStart)),
          ],
        ),
      ),
    );
  }
}

/// Below the music, where the thumb is: playing and practising, each with its
/// name.
class _PlayTools extends StatelessWidget {
  const _PlayTools({
    required this.loading,
    required this.playing,
    required this.start,
    required this.onPlayStop,
    required this.tempo,
    required this.settings,
    required this.onSettings,
    required this.loop,
    required this.onLoop,
    required this.onSing,
    required this.onInk,
  });

  final bool loading;
  final bool playing;
  final int? start;
  final VoidCallback onPlayStop;
  final double tempo;
  final bool settings;
  final VoidCallback onSettings;
  final bool loop;
  final VoidCallback onLoop;
  final VoidCallback onSing;

  /// Null = there is nothing to draw on.
  final VoidCallback? onInk;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    Widget tool(Widget icon, String text, VoidCallback onPressed,
            {String? name, bool? on, bool gold = false}) =>
        Expanded(
          child: Tooltip(
            message: name ?? text,
            excludeFromSemantics: true,
            child: Semantics(
              button: true,
              toggled: on,
              label: name == null ? text : '$name: $text',
              excludeSemantics: true,
              onTap: onPressed,
              child: InkWell(
                onTap: onPressed,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        height: 30,
                        width: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: gold
                              ? AppColors.gold
                              : on ?? false
                                  ? colors.secondaryContainer
                                  : null,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: IconTheme.merge(
                          data: IconThemeData(
                            size: 20,
                            color: gold ? AppColors.ink : colors.onSurface,
                          ),
                          child: icon,
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          text,
                          maxLines: 1,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        children: [
          tool(
            loading
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(playing ? LucideIcons.square : LucideIcons.play),
            playing
                ? l10n.playbackStop
                : start == null
                    ? l10n.playbackPlay
                    : l10n.notesFromBar(start! + 1),
            onPlayStop,
            name: !playing && start != null ? l10n.playbackPlay : null,
            gold: true,
          ),
          tool(const Icon(LucideIcons.gauge),
              l10n.notesPercent((tempo * 100).round()), onSettings,
              name: l10n.playbackTempo, on: settings),
          tool(const Icon(LucideIcons.repeat), l10n.playLoop, onLoop,
              on: loop),
          tool(const Icon(LucideIcons.mic), l10n.singTitle, onSing),
          if (onInk case final ink?)
            tool(const Icon(LucideIcons.penTool), l10n.inkStart, ink),
        ],
      ),
    );
  }
}

/// Tempo, count-in and loop of the playback.
class _PlayBar extends StatelessWidget {
  const _PlayBar({
    required this.settings,
    required this.tempo,
    required this.onTempo,
    required this.onTempoEnd,
    required this.countIn,
    required this.onCountIn,
    required this.loop,
    required this.picking,
    required this.from,
    required this.to,
    required this.onPick,
  });

  /// Tempo and count-in; else only the bars of the loop.
  final bool settings;
  final double tempo;
  final ValueChanged<double> onTempo;
  final VoidCallback onTempoEnd;
  final bool countIn;
  final ValueChanged<bool> onCountIn;
  final bool loop;
  final bool picking;
  final int? from;
  final int? to;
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
            if (settings)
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
                if (settings)
                  FilterChip(
                    label: Text(l10n.playCountIn),
                    selected: countIn,
                    onSelected: onCountIn,
                  ),
                if (loop && from != null && !picking)
                  TextButton(
                    onPressed: onPick,
                    child: Text('${l10n.playLoopBars(from! + 1, (to ?? from!) + 1)} · '
                        '${l10n.playLoopChange}'),
                  ),
                if (loop && picking)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: AppTokens.space12),
                    child: Text(l10n.playLoopPick),
                  ),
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
