import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_edit.dart';
import 'package:songsetcentral/core/music/song_score_musicxml.dart';
import 'package:songsetcentral/core/notation/verovio_view.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/unsaved_guard.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Stage-1 structured notation editor (§5A): a palette mutates the canonical
/// [SongScore] and Verovio re-renders; tapping a note selects it (via the SVG
/// element id ↔ model address contract). Edits only the first part.
class NotationEditorScreen extends ConsumerStatefulWidget {
  const NotationEditorScreen({super.key, required this.songId});

  final String songId;

  @override
  ConsumerState<NotationEditorScreen> createState() =>
      _NotationEditorScreenState();
}

class _NotationEditorScreenState extends ConsumerState<NotationEditorScreen> {
  SongScore? _score;
  SongVersionView? _view;
  bool _hasOriginal = false;
  bool _loading = true;
  bool _dirty = false;

  ScoreAddress? _sel;
  String? _selId;
  NoteDuration _dur = const NoteDuration(base: 'quarter');
  Pitch _lastPitch = const Pitch(step: 'C', octave: 4);

  static const _durations = ['whole', 'half', 'quarter', 'eighth', '16th'];
  static const _durationLabels = ['𝅝', '𝅗𝅥', '♩', '♪', '𝅘𝅥𝅯'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // The notes as they are shown: those of the version in use, in its key.
    // The providers are kept alive by the watch in [build].
    final song = await _loaded(songVersionViewProvider(songRequest(widget.songId)));
    final score = await _loaded(songScoreProvider(widget.songId));
    final original =
        await ref.read(songRepositoryProvider).originalScore(widget.songId);
    if (!mounted) return;
    setState(() {
      _view = song;
      _hasOriginal = original != null;
      _score = score ?? blankScore();
      _loading = false;
    });
  }

  /// The first value of a provider that loads.
  Future<T> _loaded<T>(ProviderListenable<AsyncValue<T>> provider) {
    final done = Completer<T>();
    late final ProviderSubscription<AsyncValue<T>> sub;
    sub = ref.listenManual(provider, (_, v) {
      if (done.isCompleted) return;
      if (v.hasValue) done.complete(v.value as T);
      if (v.hasError) done.completeError(v.error!, v.stackTrace);
    }, fireImmediately: true);
    return done.future.whenComplete(() => sub.close());
  }

  /// Whether saving has to make an own version: the original notes and versions
  /// the person may not edit are never changed here.
  bool get _savesAsVersion {
    final version = _view?.version;
    if (version == null) return _hasOriginal || !_mayEditSong;
    return !ref.read(versionRightsProvider(version)).edit;
  }

  bool get _mayEditSong {
    final song = _view?.original;
    return song == null || ref.read(songEditableProvider(song));
  }

  String get _partId => _score!.parts.first.id;

  void _apply(SongScore Function(SongScore) op) {
    setState(() {
      _score = op(_score!);
      _dirty = true;
    });
  }

  void _select(String svgId) {
    final addr = parseScoreElementId(svgId);
    if (addr == null) return;
    final event = addr.resolve(_score!);
    setState(() {
      _sel = addr;
      _selId = scoreElementId(
          addr.partIndex, addr.measureIndex, addr.voiceIndex, addr.eventIndex);
      if (event != null) {
        _dur = event.duration;
        if (event.pitches.isNotEmpty) _lastPitch = event.pitches.first;
      }
    });
  }

  void _selectAddress(ScoreAddress addr) {
    _sel = addr;
    _selId = scoreElementId(
        addr.partIndex, addr.measureIndex, addr.voiceIndex, addr.eventIndex);
  }

  void _transpose(int semitones) {
    if (_sel == null) return;
    _apply((s) => transposeEvent(s, _sel!, semitones));
    final p = _sel!.resolve(_score!)?.pitches;
    if (p != null && p.isNotEmpty) _lastPitch = p.first;
  }

  void _setDuration(NoteDuration d) {
    setState(() => _dur = d);
    if (_sel != null) _apply((s) => setEventDuration(s, _sel!, d));
  }

  void _toggleDot() {
    final d = _dur.copyWith(dots: _dur.dots == 0 ? 1 : 0);
    _setDuration(d);
  }

  void _addNote({required bool rest}) {
    final event = MusicEvent(
      type: rest ? EventType.rest : EventType.note,
      duration: _dur,
      pitches: rest ? const [] : [_lastPitch],
    );
    if (_sel != null) {
      _apply((s) => insertEventAfter(s, _sel!, event));
      setState(() => _selectAddress(ScoreAddress(
            partIndex: _sel!.partIndex,
            measureIndex: _sel!.measureIndex,
            voiceIndex: _sel!.voiceIndex,
            eventIndex: _sel!.eventIndex + 1,
          )));
    } else {
      final part = _score!.parts.first;
      final mIndex =
          part.measures.isEmpty ? 0 : part.measures.last.index;
      final prevLen = part.measures.isEmpty
          ? 0
          : (part.measures.last.voices.isEmpty
              ? 0
              : part.measures.last.voices.first.events.length);
      _apply((s) => appendEvent(s, 0, mIndex, 0, event));
      setState(() => _selectAddress(ScoreAddress(
          partIndex: 0,
          measureIndex: mIndex,
          voiceIndex: 0,
          eventIndex: prevLen)));
    }
  }

  void _toggleRest() {
    if (_sel == null) return;
    _apply((s) => toggleRest(s, _sel!));
  }

  void _delete() {
    if (_sel == null) return;
    _apply((s) => deleteEvent(s, _sel!));
    setState(() {
      _sel = null;
      _selId = null;
    });
  }

  void _addMeasure() => _apply((s) => appendMeasure(s, 0));

  Future<void> _save() async {
    if (_score == null) return;
    final repo = ref.read(songRepositoryProvider);
    final version = _view?.version;
    if (_savesAsVersion) {
      final id = await repo.createVersion(
        songId: widget.songId,
        name: context.l10n.notationEditedVersionName,
        copyOf: version,
      );
      await repo.saveVersionScore(id, _score!);
      await repo.setActiveVersion(widget.songId, id);
      _view = await _loaded(
          songVersionViewProvider(songRequest(widget.songId, version: id)));
    } else if (version != null) {
      await repo.saveVersionScore(version.id, _score!);
    } else {
      await repo.saveSongScore(widget.songId, _score!);
      if (_view?.original.serverId != null) {
        await repo.keepScoreAsFile(widget.songId, _score!);
      }
    }
    setState(() => _dirty = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.notationEditSaved)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final page = Scaffold(
      appBar: AppBar(
        title: Text(l10n.notationEditTitle),
        actions: [
          IconButton(
            tooltip: l10n.notationEditAddMeasure,
            icon: const Icon(LucideIcons.plusSquare),
            onPressed: _loading ? null : _addMeasure,
          ),
          IconButton(
            tooltip: l10n.notationSaveAction,
            icon: const Icon(LucideIcons.save),
            onPressed: (_loading || !_dirty) ? null : _save,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppTokens.space16,
                      AppTokens.space8, AppTokens.space16, 0),
                  child: Text(
                    _savesAsVersion
                        ? l10n.notationEditCreatesVersion
                        : l10n.notationEditHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Expanded(child: _buildCanvas()),
                const Divider(height: 1),
                _Palette(
                  durations: _durations,
                  labels: _durationLabels,
                  selectedDuration: _dur.base,
                  dotted: _dur.dots > 0,
                  hasSelection: _sel != null,
                  onDuration: (base) => _setDuration(_dur.copyWith(base: base)),
                  onToggleDot: _toggleDot,
                  onPitchUp: () => _transpose(1),
                  onPitchDown: () => _transpose(-1),
                  onOctaveUp: () => _transpose(12),
                  onOctaveDown: () => _transpose(-12),
                  onAddNote: () => _addNote(rest: false),
                  onAddRest: () => _addNote(rest: true),
                  onToggleRest: _toggleRest,
                  onDelete: _delete,
                ),
              ],
            ),
    );
    return UnsavedGuard(
      changed: () => _dirty,
      child: page,
    );
  }

  Widget _buildCanvas() {
    if (!verovioViewSupported) {
      return Center(
        child: EmptyState(
          icon: Icons.music_note_outlined,
          title: context.l10n.notationUnsupported,
        ),
      );
    }
    final xml = songScoreToMusicXml(_score!, visibleParts: {_partId});
    return VerovioView(
      musicXml: xml,
      selectedElementId: _selId,
      onElementTap: _select,
    );
  }
}

class _Palette extends StatelessWidget {
  const _Palette({
    required this.durations,
    required this.labels,
    required this.selectedDuration,
    required this.dotted,
    required this.hasSelection,
    required this.onDuration,
    required this.onToggleDot,
    required this.onPitchUp,
    required this.onPitchDown,
    required this.onOctaveUp,
    required this.onOctaveDown,
    required this.onAddNote,
    required this.onAddRest,
    required this.onToggleRest,
    required this.onDelete,
  });

  final List<String> durations;
  final List<String> labels;
  final String selectedDuration;
  final bool dotted;
  final bool hasSelection;
  final ValueChanged<String> onDuration;
  final VoidCallback onToggleDot;
  final VoidCallback onPitchUp;
  final VoidCallback onPitchDown;
  final VoidCallback onOctaveUp;
  final VoidCallback onOctaveDown;
  final VoidCallback onAddNote;
  final VoidCallback onAddRest;
  final VoidCallback onToggleRest;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      top: false,
      child: Padding(
        padding: AppTokens.pagePadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: AppTokens.space8,
              children: [
                for (var i = 0; i < durations.length; i++)
                  ChoiceChip(
                    label: Text(labels[i],
                        style: const TextStyle(fontSize: 18)),
                    selected: selectedDuration == durations[i],
                    onSelected: (_) => onDuration(durations[i]),
                  ),
                FilterChip(
                  label: const Text('.', style: TextStyle(fontSize: 18)),
                  selected: dotted,
                  onSelected: (_) => onToggleDot(),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton.filledTonal(
                  tooltip: l10n.notationEditPitchDown,
                  icon: const Icon(LucideIcons.chevronDown),
                  onPressed: hasSelection ? onPitchDown : null,
                ),
                IconButton.filledTonal(
                  tooltip: l10n.notationEditPitchUp,
                  icon: const Icon(LucideIcons.chevronUp),
                  onPressed: hasSelection ? onPitchUp : null,
                ),
                IconButton.filledTonal(
                  tooltip: l10n.notationEditOctaveDown,
                  icon: const Icon(LucideIcons.chevronsDown),
                  onPressed: hasSelection ? onOctaveDown : null,
                ),
                IconButton.filledTonal(
                  tooltip: l10n.notationEditOctaveUp,
                  icon: const Icon(LucideIcons.chevronsUp),
                  onPressed: hasSelection ? onOctaveUp : null,
                ),
                IconButton.filledTonal(
                  tooltip: l10n.notationEditToggleRest,
                  icon: const Icon(LucideIcons.pause),
                  onPressed: hasSelection ? onToggleRest : null,
                ),
                IconButton.filledTonal(
                  tooltip: l10n.notationEditDelete,
                  icon: const Icon(LucideIcons.trash2),
                  onPressed: hasSelection ? onDelete : null,
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(LucideIcons.plus, size: 18),
                    label: Text(l10n.notationEditAddNote),
                    onPressed: onAddNote,
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(LucideIcons.minus, size: 18),
                    label: Text(l10n.notationEditAddRest),
                    onPressed: onAddRest,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
