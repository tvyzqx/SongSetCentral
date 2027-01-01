import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/harmony_text.dart';
import 'package:songsetcentral/core/music/lyrics_edit.dart';
import 'package:songsetcentral/core/music/song_merge.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/notation/verovio_view.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/unsaved_guard.dart';
import 'package:songsetcentral/features/settings/music_card.dart';
import 'package:songsetcentral/features/songs/data/score_save.dart';
import 'package:songsetcentral/features/songs/data/song_join.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/syllable_store.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Why a place should be looked at, for the person.
String mergeReasonText(AppLocalizations l10n, MergeMark m) =>
    switch (m.reason) {
      MergeReason.count => l10n.whyCount,
      MergeReason.between => l10n.whyBetween,
      MergeReason.held => l10n.whyHeld,
      MergeReason.verses => l10n.whyVerses,
      MergeReason.words => l10n.whyWords,
      MergeReason.key => l10n.whyKey,
      MergeReason.part => l10n.whyPart,
      MergeReason.noNotes => l10n.whyNoNotes(m.text),
      MergeReason.language => l10n.whyLanguage,
    };

/// Places that belong together: neighbouring marks with one reason. A phrase
/// is looked at once, not syllable by syllable.
List<List<MergeMark>> mergePassages(List<MergeMark> marks) {
  final out = <List<MergeMark>>[];
  for (final m in marks) {
    final last = out.lastOrNull?.last;
    if (last != null &&
        m.measure != null &&
        last.measure != null &&
        m.measure! - last.measure! <= 1 &&
        out.last.first.measure! + 4 > m.measure!) {
      out.last.add(m);
    } else {
      out.add([m]);
    }
  }
  return out;
}

typedef _Step = ({SongScore score, List<MergeMark> marks});

/// Text and chords right at the notes: typing, moving, splitting, joining; and
/// the places the joining was not sure about, one after the other. Nothing is
/// stored before "Save", and every step can be undone.
class ScoreTextScreen extends ConsumerStatefulWidget {
  const ScoreTextScreen({super.key, required this.songId, this.version});

  final String songId;

  /// The version to change; null = the one in use.
  final String? version;

  @override
  ConsumerState<ScoreTextScreen> createState() => _ScoreTextScreenState();
}

class _ScoreTextScreenState extends ConsumerState<ScoreTextScreen> {
  SongRequest get _request =>
      songRequest(widget.songId, version: widget.version);

  final List<_Step> _steps = [];
  int _at = 0;
  int _saved = 0;

  SongVersionView? _view;
  bool _hasOriginal = false;
  bool _joined = false;
  bool _loading = true;

  int _part = 0;
  int _voice = 0;
  int _verse = 1;

  /// The place that is worked on: a note and the beat above it.
  int? _slot;
  int _bar = 0;
  double _beat = 0;
  String? _selected;
  ({String id, int request})? _jump;

  final _syllable = TextEditingController();
  final _chord = TextEditingController();
  bool _badChord = false;

  _Step get _step => _steps[_at];
  SongScore get _score => _step.score;
  SungLine get _line => SungLine(_score, _part, _voice, _verse);
  List<List<MergeMark>> get _places => mergePassages(_step.marks);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _syllable.dispose();
    _chord.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final view = await firstValue(
        ref, songVersionViewProvider(_request));
    final repo = ref.read(songRepositoryProvider);
    final joiner = ref.read(songJoinerProvider);
    final merge = await joiner.mergeOf(widget.songId);
    SongScore? score;
    var marks = const <MergeMark>[];
    final own = (view?.version?.scoreDoc ?? '').isNotEmpty;
    if (merge?.versionId != null && !own) {
      final doc = (await repo.getVersion(merge!.versionId!))?.scoreDoc;
      if (doc != null && doc.isNotEmpty) {
        // As it was joined, whatever key is played today.
        score = decodeSongScore(doc);
        marks = merge.state == JoinState.review.name ? marksOf(merge) : marks;
        _joined = true;
      }
    }
    if (score == null) {
      score = await firstValue(ref, songRequestScoreProvider(_request));
      _joined = false;
    }
    final original = await repo.originalScore(widget.songId);
    if (!mounted) return;
    setState(() {
      _view = view;
      _hasOriginal = original != null;
      _steps
        ..clear()
        ..addAll([if (score != null) (score: score, marks: marks)]);
      _at = _saved = 0;
      _loading = false;
      if (score != null) _choosePart(score, marks);
    });
    if (marks.isNotEmpty) _goTo(0);
  }

  void _choosePart(SongScore score, List<MergeMark> marks) {
    final place = marks.where((m) => m.measure != null || m.part != 0).firstOrNull;
    if (place != null) {
      _part = place.part;
      _voice = place.voice;
      return;
    }
    for (final (pi, p) in score.parts.indexed) {
      for (final m in p.measures) {
        for (final (vi, v) in m.voices.indexed) {
          if (v.events.any((e) => e.lyrics.isNotEmpty)) {
            _part = pi;
            _voice = vi;
            return;
          }
        }
      }
    }
  }

  int get _verses {
    var most = 1;
    for (final m in _score.parts[_part].measures) {
      for (final v in m.voices) {
        for (final e in v.events) {
          for (final l in e.lyrics) {
            if (l.verse > most) most = l.verse;
          }
        }
      }
    }
    return most;
  }

  void _apply(SongScore? next, {List<MergeMark>? marks}) {
    if (next == null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(context.l10n.scoreTextNoRoom)));
      return;
    }
    setState(() {
      _steps
        ..removeRange(_at + 1, _steps.length)
        ..add((score: next, marks: marks ?? _step.marks));
      _at = _steps.length - 1;
      if (_saved > _at) _saved = -1;
    });
    _fill();
  }

  void _undo(int by) {
    setState(() => _at = (_at + by).clamp(0, _steps.length - 1));
    _fill();
  }

  // ── choosing a place ──────────────────────────────────────────────────────

  void _tapped(String id) {
    if (id.startsWith('harm:')) {
      final parts = id.split(':');
      final bar = int.parse(parts[1]);
      final beat = _beatOfStamp(bar, double.tryParse(parts[2]) ?? 1);
      _choose(bar, beat, chord: true);
      return;
    }
    final a = parseScoreElementId(id);
    if (a == null) return;
    if (a.partIndex != _part) return;
    final verse = RegExp(r'\|v(\d+)$').firstMatch(id)?.group(1);
    setState(() {
      _voice = a.voiceIndex;
      if (verse != null) _verse = int.parse(verse);
    });
    _choose(a.measureIndex, beatOf(_score, a));
  }

  /// The engraver counts beats from 1 in the unit of the time signature.
  double _beatOfStamp(int bar, double stamp) =>
      (stamp - 1) * 4 / _beatType(bar);

  double _stampOfBeat(int bar, double beat) => beat * _beatType(bar) / 4 + 1;

  int _beatType(int bar) {
    var type = 4;
    for (final t in _score.global.timeSignatures) {
      if (t.measureIndex <= bar) type = t.beatType;
    }
    return type;
  }

  void _choose(int bar, double beat, {bool chord = false}) {
    final line = _line;
    // The note that sounds there; a chord may stand over a held one.
    var slot = -1;
    var exact = false;
    for (final (i, s) in line.slots.indexed) {
      if (s.measureIndex != bar) continue;
      final b = beatOf(_score, s);
      if (b <= beat + 1e-3) {
        slot = i;
        exact = (b - beat).abs() < 1e-3;
      }
    }
    setState(() {
      _slot = slot >= 0 && (exact || !chord) ? slot : null;
      _bar = bar;
      _beat = beat;
      _selected = chord
          ? 'harm:$bar:${_num(_stampOfBeat(bar, beat))}'
          : _slot == null
              ? null
              : _idOf(line.slots[_slot!]);
      _badChord = false;
    });
    _fill();
  }

  static String _num(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : '$v';

  String _idOf(ScoreAddress a) => scoreElementId(
      a.partIndex, a.measureIndex, a.voiceIndex, a.eventIndex);

  /// Puts what is at the place into the fields.
  void _fill() {
    final line = _line;
    final i = _slot;
    _syllable.text = i == null || i >= line.slots.length
        ? ''
        : (line.lyrics[i]?.text ?? '').replaceAll('‿', ' ');
    final chord = chordAt(_score, _bar, _beat);
    _chord.text = chord == null ? '' : harmonyLabel(chord);
  }

  void _goTo(int place) {
    final places = _places;
    if (places.isEmpty) return;
    final p = places[place % places.length];
    final m = p.firstWhere((m) => m.measure != null, orElse: () => p.first);
    if (m.measure == null) {
      setState(() {
        _slot = null;
        _selected = null;
      });
      return;
    }
    setState(() {
      _part = m.part;
      _voice = m.voice;
      _verse = m.verse;
    });
    if (m.isChord) {
      _choose(m.measure!, m.beat!, chord: true);
    } else {
      _choose(
        m.measure!,
        beatOf(
          _score,
          ScoreAddress(
            partIndex: m.part,
            measureIndex: m.measure!,
            voiceIndex: m.voice,
            eventIndex: m.event ?? 0,
          ),
        ),
      );
    }
    setState(() => _jump =
        (id: _selected ?? '', request: (_jump?.request ?? 0) + 1));
  }

  /// The place the selection is in, by its number.
  int? get _here {
    for (final (i, p) in _places.indexed) {
      if (p.any((m) => m.measure == _bar) && (_slot != null || _selected != null)) {
        return i;
      }
      if (p.first.measure == null && _selected == null) return i;
    }
    return null;
  }

  void _confirm() {
    final here = _here;
    if (here == null) return;
    final done = _places[here];
    _apply(_score, marks: [
      for (final m in _step.marks)
        if (!done.contains(m)) m,
    ]);
    if (_places.isNotEmpty) {
      _goTo(here >= _places.length ? 0 : here);
    }
  }

  // ── changing it ───────────────────────────────────────────────────────────

  void _setSyllable(String text) {
    final i = _slot;
    if (i == null) return;
    final line = _line;
    if ((line.lyrics[i]?.text ?? '') == text.trim().replaceAll(' ', '‿')) {
      return;
    }
    _apply(line.setText(i, text));
    if (text.contains('-')) _learn(i);
  }

  void _setChord(String text) {
    final now = chordAt(_score, _bar, _beat);
    if (text.trim().isEmpty) {
      if (now != null) _apply(setChord(_score, _bar, _beat, null));
      setState(() => _badChord = false);
      return;
    }
    final chord = harmonyFrom(text, _beat);
    setState(() => _badChord = chord == null);
    if (chord == null || now != null && harmonyLabel(now) == harmonyLabel(chord)) {
      return;
    }
    _apply(setChord(_score, _bar, _beat, chord));
  }

  void _move(int by) {
    final i = _slot;
    if (i != null && _line.lyrics[i] != null && !(_selected ?? '').startsWith('harm')) {
      final next = by > 0 ? _line.later(i) : _line.earlier(i);
      _apply(next);
      if (next != null) {
        final slots = _line.slots;
        final to = (i + by).clamp(0, slots.length - 1);
        _choose(slots[to].measureIndex, beatOf(_score, slots[to]));
      }
      return;
    }
    final moved = moveChord(_line, _bar, _beat, by);
    _apply(moved?.$1);
    if (moved != null) _choose(moved.$2, moved.$3, chord: true);
  }

  Future<void> _split() async {
    final i = _slot;
    final text = i == null ? null : _line.lyrics[i]?.text;
    if (i == null || text == null) return;
    final cuts = [
      for (var k = 1; k < text.length; k++)
        if (RegExp(r'^\p{L}', unicode: true).hasMatch(text.substring(k)) &&
            RegExp(r'\p{L}$', unicode: true).hasMatch(text.substring(0, k)))
          k,
    ];
    if (cuts.isEmpty) return;
    final cut = cuts.length == 1
        ? cuts.first
        : await showDialog<int>(
            context: context,
            builder: (context) => SimpleDialog(
              title: Text(context.l10n.scoreTextSplit),
              children: [
                for (final k in cuts)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(context, k),
                    child: Text('${text.substring(0, k)} - ${text.substring(k)}'),
                  ),
              ],
            ),
          );
    if (cut == null || !mounted) return;
    _apply(_line.split(i, [text.substring(0, cut), text.substring(cut)]));
    _learn(i);
  }

  void _join() {
    final i = _slot;
    if (i == null) return;
    _apply(_line.join(i));
    _learn(i);
  }

  /// How a word is split is remembered for the next songs.
  Future<void> _learn(int slot) async {
    final line = _line;
    if (slot >= line.slots.length || line.lyrics[slot] == null) return;
    final word = line.word(slot);
    final store = await ref.read(syllableStoreProvider.future);
    await store.learn(word.syllables.join(), word.syllables);
  }

  Future<void> _singer() async {
    final l10n = context.l10n;
    final part = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.scoreTextSings),
        children: [
          for (final (i, p) in _score.parts.indexed)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, i),
              child: Text(p.name),
            ),
        ],
      ),
    );
    if (part == null || !mounted) return;
    if (part == _part) {
      _apply(_score, marks: [
        for (final m in _step.marks)
          if (m.reason != MergeReason.part) m,
      ]);
      return;
    }
    await ref.read(songJoinerProvider).merge(widget.songId,
        versionName: l10n.joinVersionName, part: (index: part));
    if (mounted) await _load();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final step = _step;
    if (_joined) {
      await ref
          .read(songJoinerProvider)
          .correct(widget.songId, step.score, step.marks);
    } else {
      _view = await saveEditedScore(
        ref,
        widget.songId,
        _view,
        step.score,
        hasOriginal: _hasOriginal,
        versionName: l10n.notationEditedVersionName,
      );
    }
    if (!mounted) return;
    setState(() => _saved = _at);
    messenger.showSnackBar(SnackBar(content: Text(l10n.scoreTextSaved)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ready = !_loading && _steps.isNotEmpty;
    return UnsavedGuard(
      changed: () => ready && _at != _saved,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.scoreTextTitle),
          actions: [
            IconButton(
              tooltip: l10n.scoreTextUndo,
              icon: const Icon(LucideIcons.undo2),
              onPressed: ready && _at > 0 ? () => _undo(-1) : null,
            ),
            IconButton(
              tooltip: l10n.scoreTextRedo,
              icon: const Icon(LucideIcons.redo2),
              onPressed:
                  ready && _at + 1 < _steps.length ? () => _undo(1) : null,
            ),
            IconButton(
              tooltip: l10n.notationSaveAction,
              icon: const Icon(LucideIcons.save),
              onPressed: ready && _at != _saved ? _save : null,
            ),
          ],
        ),
        body: _loading
            ? const LoadingState()
            : _steps.isEmpty
                ? EmptyState(
                    icon: LucideIcons.music,
                    title: l10n.notationEmptyTitle,
                    message: l10n.notationEmptyBody,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AtMost(
                        0.3,
                        child: _PlaceBar(
                          places: _places,
                          here: _here,
                          onNext: () => _goTo((_here ?? -1) + 1),
                          onOk: _confirm,
                          onSinger: _singer,
                          joined: _joined,
                        ),
                      ),
                      Expanded(child: _canvas()),
                      const Divider(height: 1),
                      _panel(),
                    ],
                  ),
      ),
    );
  }

  Widget _canvas() {
    if (!verovioViewSupported) {
      return Center(child: Text(context.l10n.notationUnsupported));
    }
    return VerovioView(
      international: true,
      musicXml: songScoreToMusicXml(
        _score,
        visibleParts: {_score.parts[_part].id},
        options: const MusicXmlOptions.view(),
      ),
      selectedElementId: _selected,
      scrollTo: _jump,
      onElementTap: _tapped,
      marks: jsonEncode({
        'notes': [
          for (final m in _step.marks)
            if (m.event != null && m.part == _part)
              [
                scoreElementId(m.part, m.measure!, m.voice, m.event!),
                m.verse,
              ],
        ],
        'chords': [
          for (final m in _step.marks)
            if (m.isChord)
              'harm:${m.measure}:${_num(_stampOfBeat(m.measure!, m.beat!))}',
        ],
      }),
    );
  }

  Widget _panel() {
    final l10n = context.l10n;
    final chosen = _slot != null || _selected != null;
    if (!chosen) {
      return SafeArea(
        top: false,
        child: AtMost(
          0.25,
          child: Padding(
            padding: AppTokens.pagePadding,
            child: Text(l10n.scoreTextHint),
          ),
        ),
      );
    }
    final line = _line;
    final i = _slot;
    final has = i != null && i < line.slots.length && line.lyrics[i] != null;
    final onChord = (_selected ?? '').startsWith('harm');
    Widget tool(IconData icon, String tip, VoidCallback? run) =>
        IconButton.filledTonal(tooltip: tip, onPressed: run, icon: Icon(icon));
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.45),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTokens.space12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(l10n.scoreTextBar(_bar + 1),
                      style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(width: AppTokens.space12),
                  Expanded(
                    child: DropdownButton<int>(
                    isExpanded: true,
                    value: _verse,
                    onChanged: (v) {
                      setState(() => _verse = v ?? 1);
                      _fill();
                    },
                    items: [
                      for (var v = 1; v <= _verses; v++)
                        DropdownMenuItem(
                            value: v, child: Text(l10n.scoreTextVerse(v))),
                      if (_verses < 12)
                        DropdownMenuItem(
                          value: _verses + 1,
                          child: Text(l10n.scoreTextNewVerse),
                        ),
                      if (_verse > _verses + 1)
                        DropdownMenuItem(
                            value: _verse,
                            child: Text(l10n.scoreTextVerse(_verse))),
                    ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.space8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('syllable'),
                      controller: _syllable,
                      enabled: i != null,
                      decoration: InputDecoration(
                        labelText: l10n.scoreTextSyllable,
                        helperText: l10n.scoreTextSyllableHint,
                        helperMaxLines: 2,
                      ),
                      onSubmitted: _setSyllable,
                      onTapOutside: (_) {
                        FocusManager.instance.primaryFocus?.unfocus();
                        _setSyllable(_syllable.text);
                      },
                    ),
                  ),
                  const SizedBox(width: AppTokens.space12),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('chord'),
                      controller: _chord,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: l10n.scoreTextChord,
                        errorText: _badChord ? l10n.scoreTextChordBad : null,
                        errorMaxLines: 3,
                      ),
                      onSubmitted: _setChord,
                      onTapOutside: (_) {
                        FocusManager.instance.primaryFocus?.unfocus();
                        _setChord(_chord.text);
                      },
                    ),
                  ),
                ],
              ),
              const EditingNames(),
              const SizedBox(height: AppTokens.space8),
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space8,
                children: [
                  tool(LucideIcons.arrowLeft, l10n.scoreTextEarlier,
                      has || onChord ? () => _move(-1) : null),
                  tool(LucideIcons.arrowRight, l10n.scoreTextLater,
                      has || onChord ? () => _move(1) : null),
                  tool(LucideIcons.split, l10n.scoreTextSplit,
                      has ? _split : null),
                  tool(LucideIcons.combine, l10n.scoreTextJoin,
                      has ? _join : null),
                  tool(
                    LucideIcons.moveHorizontal,
                    l10n.scoreTextLonger,
                    has ? () => _apply(line.longer(i)) : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How many places are open, why this one is, and on to the next.
class _PlaceBar extends StatelessWidget {
  const _PlaceBar({
    required this.places,
    required this.here,
    required this.onNext,
    required this.onOk,
    required this.onSinger,
    required this.joined,
  });

  final List<List<MergeMark>> places;
  final int? here;
  final VoidCallback onNext;
  final VoidCallback onOk;
  final VoidCallback onSinger;
  final bool joined;

  @override
  Widget build(BuildContext context) {
    if (!joined) return const SizedBox.shrink();
    final l10n = context.l10n;
    final place = here == null ? null : places[here!];
    final reasons = {
      for (final m in place ?? const <MergeMark>[]) mergeReasonText(l10n, m),
    };
    return ColoredBox(
      color: context.palette.surfaceAlt,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space12, vertical: AppTokens.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                reasons.isEmpty
                    ? l10n.scoreTextPlaces(places.length)
                    : '${l10n.scoreTextPlaces(places.length)} · '
                        '${reasons.join(' · ')}',
              ),
            ),
            if (places.isNotEmpty)
              Wrap(
                spacing: AppTokens.space8,
                children: [
                  if (place != null)
                    TextButton.icon(
                      onPressed: onOk,
                      icon: const Icon(LucideIcons.check, size: 16),
                      label: Text(l10n.scoreTextOk),
                    ),
                  TextButton.icon(
                    onPressed: onNext,
                    icon: const Icon(LucideIcons.chevronRight, size: 16),
                    label: Text(l10n.scoreTextNextPlace),
                  ),
                  if (place?.any((m) => m.reason == MergeReason.part) ?? false)
                    TextButton.icon(
                      onPressed: onSinger,
                      icon: const Icon(LucideIcons.mic, size: 16),
                      label: Text(l10n.scoreTextSings),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
