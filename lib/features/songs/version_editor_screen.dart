import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/capo.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/widgets/unsaved_guard.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/conflict_card.dart';
import 'package:songsetcentral/features/songs/widgets/key_capo.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/data/version_rights.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_editor.dart';
import 'package:songsetcentral/features/songs/widgets/keep_copy_row.dart';
import 'package:songsetcentral/features/songs/widgets/song_versions_tab.dart';
import 'package:songsetcentral/features/songs/widgets/version_history.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Shows and edits one version. Read-only when the edit policy says so; the
/// person can then copy it as their own.
class VersionEditorScreen extends ConsumerStatefulWidget {
  const VersionEditorScreen({
    super.key,
    required this.songId,
    required this.versionId,
  });

  final String songId;
  final String versionId;

  @override
  ConsumerState<VersionEditorScreen> createState() =>
      _VersionEditorScreenState();
}

class _VersionEditorScreenState extends ConsumerState<VersionEditorScreen> {
  final _name = TextEditingController();
  final _key = TextEditingController();
  final _tempo = TextEditingController();
  final _time = TextEditingController();
  final _style = TextEditingController();
  final _notes = TextEditingController();
  final _text = TextEditingController();
  int _transpose = 0;
  int _capo = 0;
  bool _ownText = false;
  List<SequenceStep>? _steps;
  String? _stepsBase;

  /// The version the fields were filled from; saving sends what differs.
  SongVersion? _loaded;

  @override
  void dispose() {
    for (final c in _fields) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(SongVersion v) {
    if (_loaded != null) return;
    _loaded = v;
    _name.text = v.name;
    _key.text = v.songKey ?? '';
    _tempo.text = v.bpm?.toString() ?? '';
    _time.text = v.timeSignature ?? '';
    _style.text = v.style ?? '';
    _notes.text = v.notes ?? '';
    _text.text = v.bodyChordPro;
    _transpose = v.transpose;
    _capo = v.capo;
    _ownText = v.bodyChordPro.trim().isNotEmpty;
    _steps = decodeSequence(v.sequenceJson);
    _stepsBase = v.sequenceBase;
    _saved = _state();
  }

  List<TextEditingController> get _fields =>
      [_name, _key, _tempo, _time, _style, _notes, _text];

  /// Everything that can be changed here, to notice unsaved input.
  String _saved = '';
  String _state() => [
        for (final c in _fields) c.text,
        _transpose,
        _capo,
        _ownText,
        encodeSequence(_steps),
      ].join('\u0000');

  String? _orNull(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _save(Song song) async {
    final old = _loaded!;
    Value<T> changed<T>(T now, T before) =>
        now == before ? const Value.absent() : Value(now);
    final body = _ownText ? chordProWithoutOtherNames(_text.text) : '';
    final sequence = encodeSequence(_steps);
    final name = _name.text.trim().isEmpty ? old.name : _name.text.trim();
    await ref.read(songRepositoryProvider).updateVersion(
          old.id,
          SongVersionsCompanion(
            name: changed(name, old.name),
            songKey: changed(_versionKey(song), old.songKey),
            transpose: changed(_transpose, old.transpose),
            capo: changed(_capo, old.capo),
            bpm: changed(int.tryParse(_tempo.text.trim()), old.bpm),
            timeSignature: changed(_orNull(_time), old.timeSignature),
            style: changed(_orNull(_style), old.style),
            notes: changed(_orNull(_notes), old.notes),
            bodyChordPro: changed(body, old.bodyChordPro),
            sequenceJson: changed(sequence, old.sequenceJson),
            sequenceBase:
                changed(sequence == null ? null : _stepsBase, old.sequenceBase),
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }

  /// With a key in the song the version's follows from the transposition;
  /// otherwise the person writes it down.
  String? _versionKey(Song song) {
    final songKey = song.songKey?.trim() ?? '';
    if (_ownText) {
      final key = _orNull(_key);
      return key == null ? null : withoutOtherNames(key);
    }
    // A version from before schema 4 may name a key without a transposition.
    return songKey.isEmpty || _transpose == 0 ? _loaded!.songKey : null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final song = ref.watch(originalSongProvider(widget.songId)).value;
    final versions = ref.watch(songVersionsProvider(widget.songId));
    final version = versions.value
        ?.where((v) => v.id == widget.versionId)
        .firstOrNull;
    if (song == null || version == null) {
      return Scaffold(
        appBar: AppBar(),
        body: versions.isLoading ? const LoadingState() : const SizedBox(),
      );
    }
    _fill(version);
    final rights = ref.watch(versionRightsProvider(version));
    final edit = rights.edit;
    final songKey = song.songKey?.trim() ?? '';
    final score = ref.watch(songScoreProvider(widget.songId)).value;

    final page = Scaffold(
      appBar: AppBar(
        title: Text(version.name, overflow: TextOverflow.ellipsis),
        actions: [
          if (version.serverId != null && version.remoteId != null)
            IconButton(
              tooltip: l10n.historyTitle,
              icon: const Icon(LucideIcons.history),
              onPressed: () async {
                await showVersionHistory(context, ref, version,
                    mayRestore: edit);
                // Fill the fields again when a state was restored.
                final now = await ref
                    .read(songRepositoryProvider)
                    .getVersion(version.id);
                if (mounted && now != null && now != _loaded) {
                  setState(() {
                    _loaded = null;
                    _fill(now);
                  });
                }
              },
            ),
          if (edit)
            TextButton(
              onPressed: () => _save(song),
              child: HeaderLabel(l10n.songSave),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppTokens.space16, AppTokens.space8, AppTokens.space16, 96),
        children: [
          ConflictCard.version(
            version,
            ref.read(serverRepositoryProvider),
            key: ValueKey(version.conflictJson),
          ),
          if (!edit) _ReadOnlyNotice(song: song, version: version),
          if (version.workspaceId != null && !version.inSet)
            _PolicyCard(version: version, mayChange: rights.changePolicy),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _name,
                  readOnly: !edit,
                  decoration: InputDecoration(labelText: l10n.versionName),
                ),
                const SizedBox(height: AppTokens.space12),
                if (!_ownText)
                  _KeyRow(
                    label: l10n.versionKey,
                    songKey: songKey,
                    transpose: _transpose,
                    onChanged:
                        edit ? (t) => setState(() => _transpose = t) : null,
                  )
                else
                  TextField(
                    controller: _key,
                    readOnly: !edit,
                    decoration: InputDecoration(labelText: l10n.versionKey),
                  ),
                const SizedBox(height: AppTokens.space12),
                DropdownButtonFormField<int>(
                  initialValue: _capo,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.versionCapo,
                    helperText: l10n.versionCapoHint,
                    helperMaxLines: 3,
                  ),
                  items: [
                    for (var f = 0; f <= 11; f++)
                      DropdownMenuItem(
                        value: f,
                        child: Text(capoLabel(l10n, f, null,
                            original: f == capoOf(song.bodyChordPro))),
                      ),
                  ],
                  onChanged: edit ? (f) => setState(() => _capo = f!) : null,
                ),
                const SizedBox(height: AppTokens.space12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _tempo,
                        readOnly: !edit,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.versionTempo,
                          hintText: song.bpm?.toString(),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTokens.space12),
                    Expanded(
                      child: TextField(
                        controller: _time,
                        readOnly: !edit,
                        decoration: InputDecoration(
                          labelText: l10n.versionTimeSignature,
                          hintText: '4/4',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: _style,
                  readOnly: !edit,
                  decoration: InputDecoration(
                    labelText: l10n.versionStyle,
                    hintText: l10n.versionStyleHint,
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: _notes,
                  readOnly: !edit,
                  minLines: 2,
                  maxLines: 6,
                  decoration: InputDecoration(labelText: l10n.versionNotes),
                ),
                const SizedBox(height: AppTokens.space8),
                Text(
                  l10n.versionEmptyMeansSong,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: context.palette.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          SequenceEditor(
            text: ChordProDocument.parse(
                _ownText ? _text.text : song.bodyChordPro),
            score: score,
            scoreBase: _scoreBase(version),
            steps: _steps,
            base: _stepsBase,
            onChanged: edit
                ? (steps, base) => setState(() {
                      _steps = steps;
                      _stepsBase = base;
                    })
                : null,
          ),
          const SizedBox(height: AppTokens.space16),
          _textCard(context, song, edit),
          if (!version.inSet) KeepCopyRow(songId: widget.songId),
          if (version.scoreDoc != null) ...[
            const SizedBox(height: AppTokens.space16),
            GlassCard(
              child: Row(
                children: [
                  const Icon(LucideIcons.music2),
                  const SizedBox(width: AppTokens.space12),
                  Expanded(child: Text(l10n.versionOwnNotes)),
                  if (edit)
                    TextButton(
                      onPressed: () => ref
                          .read(songRepositoryProvider)
                          .updateVersion(
                            version.id,
                            const SongVersionsCompanion(
                              scoreDoc: Value(null),
                              scoreFormatVersion: Value(null),
                              scoreFileKey: Value(null),
                              scoreFileRemoteId: Value(null),
                            ),
                          ),
                      child: Text(l10n.versionOwnNotesRemove),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
    return UnsavedGuard(
      fields: _fields,
      changed: () => _state() != _saved,
      child: page,
    );
  }

  String? _scoreBase(SongVersion version) {
    if ((version.scoreDoc ?? '').isNotEmpty) return null;
    final file = ref
        .watch(songAttachmentsProvider(widget.songId))
        .value
        ?.where((a) => a.kind == 'score')
        .lastOrNull;
    return file?.sha256 == null ? null : 'score:${file!.sha256}';
  }

  Widget _textCard(BuildContext context, Song song, bool edit) {
    final l10n = context.l10n;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.versionOwnText),
            subtitle: Text(l10n.versionOwnTextHint),
            value: _ownText,
            onChanged: !edit
                ? null
                : (on) async {
                    if (on) {
                      setState(() {
                        // Starts as it sounds now, in the version's key.
                        final key = song.songKey ?? '';
                        _text.text = _text.text.trim().isNotEmpty
                            ? _text.text
                            : _transpose == 0
                                ? song.bodyChordPro
                                : chordProSource(transposeText(
                                    ChordProDocument.parse(song.bodyChordPro),
                                    _transpose,
                                    targetKey: key.isEmpty
                                        ? null
                                        : transposeKey(key, _transpose),
                                  ));
                        if (key.isNotEmpty) {
                          _key.text = transposeKey(key, _transpose);
                        }
                        _ownText = true;
                      });
                      return;
                    }
                    if (await _confirmDropText(context)) {
                      setState(() {
                        _ownText = false;
                        _text.clear();
                      });
                    }
                  },
          ),
          if (_ownText)
            edit
                ? ChordProEditor(controller: _text)
                : SelectableText(_text.text),
        ],
      ),
    );
  }

  Future<bool> _confirmDropText(BuildContext context) async {
    final l10n = context.l10n;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.versionOwnTextRemove),
            content: Text(l10n.versionOwnTextRemoveBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.songCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.a11yDelete),
              ),
            ],
          ),
        ) ??
        false;
  }
}

class _KeyRow extends StatelessWidget {
  const _KeyRow({
    required this.label,
    required this.songKey,
    required this.transpose,
    required this.onChanged,
  });

  final String label;
  final String songKey;
  final int transpose;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sign = transpose > 0 ? '+$transpose' : '$transpose';
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          tooltip: l10n.a11yTransposeDown,
          onPressed: onChanged == null || transpose <= -maxVersionSteps
              ? null
              : () => onChanged!(transpose - 1),
          icon: const Icon(LucideIcons.minus, size: 16),
        ),
        const SizedBox(width: AppTokens.space12),
        Flexible(
          child: Semantics(
            liveRegion: true,
            child: Text(
              songKey.isEmpty
                  ? (transpose == 0 ? l10n.versionKeyFromSong : sign)
                  : transpose == 0
                  ? '${spelled(songKey)} (${l10n.versionKeyFromSong})'
                  : '${spelled(transposeKey(songKey, transpose))} ($sign)',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(width: AppTokens.space12),
        IconButton.filledTonal(
          tooltip: l10n.a11yTransposeUp,
          onPressed: onChanged == null || transpose >= maxVersionSteps
              ? null
              : () => onChanged!(transpose + 1),
          icon: const Icon(LucideIcons.plus, size: 16),
        ),
      ],
    );
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [Text(label), controls],
    );
  }
}

class _ReadOnlyNotice extends ConsumerWidget {
  const _ReadOnlyNotice({required this.song, required this.version});

  final Song song;
  final SongVersion version;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space16),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(LucideIcons.lock, color: context.palette.muted),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Text(version.editPolicy == policyLocked
                      ? l10n.versionReadOnlyLocked
                      : l10n.versionReadOnlyLeaders),
                ),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                icon: const Icon(LucideIcons.copy, size: 18),
                label: Text(l10n.versionCopyOwn),
                onPressed: () async {
                  final repo = ref.read(songRepositoryProvider);
                  final id = await repo.createVersion(
                    songId: song.id,
                    name: version.name,
                    copyOf: version,
                  );
                  await repo.setActiveVersion(song.id, id);
                  if (context.mounted) {
                    context.pushReplacement('/songs/${song.id}/version/$id');
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PolicyCard extends ConsumerWidget {
  const _PolicyCard({required this.version, required this.mayChange});

  final SongVersion version;
  final bool mayChange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hint = switch (version.editPolicy) {
      policyLocked => l10n.versionPolicyLockedHint,
      policyAll => l10n.versionPolicyAllHint,
      _ => l10n.versionPolicyLeadersHint,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space16),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.versionPolicy),
            const SizedBox(height: AppTokens.space8),
            WrappingChoice<String>(
              segments: [
                for (final p in [policyLocked, policyLeaders, policyAll])
                  ButtonSegment(value: p, label: Text(policyName(context, p))),
              ],
              selected: {version.editPolicy},
              onSelectionChanged: !mayChange
                  ? null
                  // At once, not with the other fields: unlocking has to come
                  // before changing.
                  : (s) => ref.read(songRepositoryProvider).updateVersion(
                        version.id,
                        SongVersionsCompanion(editPolicy: Value(s.first)),
                      ),
            ),
            const SizedBox(height: AppTokens.space8),
            Text(
              hint,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: context.palette.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Edits the order of the parts: sections of the text, or bar ranges when the
/// song has notes.
class SequenceEditor extends StatelessWidget {
  const SequenceEditor({
    super.key,
    required this.text,
    required this.score,
    required this.scoreBase,
    required this.steps,
    required this.base,
    required this.onChanged,
  });

  final ChordProDocument text;
  final SongScore? score;

  /// What bar numbers are tied to; null when the notes have no file.
  final String? scoreBase;
  final List<SequenceStep>? steps;
  final String? base;
  final void Function(List<SequenceStep>? steps, String? base)? onChanged;

  bool get _byBars => score != null && score!.parts.isNotEmpty;

  List<SequenceStep> get _available =>
      _byBars ? sequenceOfScore(score!) : sequenceOfText(text);

  String? get _currentBase => _byBars ? scoreBase : textSignature(text);

  bool get _outdated {
    if (steps == null || base == null || _currentBase == null) return false;
    return base != _currentBase;
  }

  String _name(BuildContext context, SequenceStep s) => s.label.isNotEmpty
      ? s.label
      : s.hasBars && s.from == 1 && s.to == (score == null ? 0 : lastBar(score!))
          ? context.l10n.sequenceWholeSong
          : s.hasBars
              ? context.l10n.sequenceBars(s.from!, s.to ?? s.from!)
              : '–';

  void _set(List<SequenceStep> next) =>
      onChanged!(next.isEmpty ? null : next, next.isEmpty ? null : _currentBase);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final current = steps;
    final edit = onChanged != null;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.sequenceTitle,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (edit && current != null)
                TextButton(
                  onPressed: () => onChanged!(null, null),
                  child: Text(l10n.sequenceReset),
                ),
            ],
          ),
          if (_outdated) ...[
            Text(
              l10n.sequenceOutdated,
              style: TextStyle(color: context.palette.warning),
            ),
            if (edit)
              TextButton(
                onPressed: () => onChanged!(current, _currentBase),
                child: Text(l10n.sequenceConfirm),
              ),
          ],
          if (current == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
              child: Text(
                l10n.sequenceAsWritten,
                style: TextStyle(color: context.palette.muted),
              ),
            )
          else
            ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              onReorder: (from, to) {
                final next = [...current];
                final moved = next.removeAt(from);
                next.insert(to > from ? to - 1 : to, moved);
                _set(next);
              },
              children: [
                for (final (i, s) in current.indexed)
                  _StepTile(
                    key: ValueKey('$i-${s.label}-${s.from}'),
                    index: i,
                    title: _name(context, s),
                    step: s,
                    edit: edit,
                    lastBar: score == null ? null : lastBar(score!),
                    onChanged: (n) => _set([...current]..[i] = n),
                    onRemove: () => _set([...current]..removeAt(i)),
                  ),
              ],
            ),
          if (edit)
            current == null
                ? TextButton.icon(
                    icon: const Icon(LucideIcons.listOrdered, size: 18),
                    label: Text(l10n.sequenceArrange),
                    onPressed:
                        _available.isEmpty ? null : () => _set(_available),
                  )
                : PopupMenuButton<SequenceStep>(
                    onSelected: (s) => _set([...current, s]),
                    itemBuilder: (_) => [
                      for (final s in _available)
                        PopupMenuItem(value: s, child: Text(_name(context, s))),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.all(AppTokens.space12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.plus, size: 18),
                          const SizedBox(width: AppTokens.space8),
                          Text(l10n.sequenceAdd),
                        ],
                      ),
                    ),
                  ),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({
    super.key,
    required this.index,
    required this.title,
    required this.step,
    required this.edit,
    required this.lastBar,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final String title;
  final SequenceStep step;
  final bool edit;
  final int? lastBar;
  final ValueChanged<SequenceStep> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        if (edit)
          ReorderableDragStartListener(
            index: index,
            child: const Padding(
              padding: EdgeInsets.all(AppTokens.space12),
              child: Icon(LucideIcons.gripVertical, size: 18),
            ),
          ),
        Expanded(
          child: InkWell(
            onTap: edit && step.hasBars ? () => _editBars(context) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title),
                  if (step.hasBars && step.label.isNotEmpty)
                    Text(
                      l10n.sequenceBars(step.from!, step.to ?? step.from!),
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: context.palette.muted),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (edit)
          IconButton(
            tooltip: l10n.sequenceLess,
            visualDensity: VisualDensity.compact,
            icon: const Icon(LucideIcons.minus, size: 16),
            onPressed: step.repeat <= 1
                ? null
                : () => onChanged(step.copyWith(repeat: step.repeat - 1)),
          ),
        Text(l10n.sequenceRepeat(step.repeat)),
        if (edit) ...[
          IconButton(
            tooltip: l10n.sequenceMore,
            visualDensity: VisualDensity.compact,
            icon: const Icon(LucideIcons.plus, size: 16),
            onPressed: () => onChanged(step.copyWith(repeat: step.repeat + 1)),
          ),
          IconButton(
            tooltip: l10n.sequenceRemove,
            icon: const Icon(LucideIcons.x, size: 16),
            onPressed: onRemove,
          ),
        ],
      ],
    );
  }

  Future<void> _editBars(BuildContext context) async {
    final l10n = context.l10n;
    final label = TextEditingController(text: step.label);
    final from = TextEditingController(text: '${step.from}');
    final to = TextEditingController(text: '${step.to ?? step.from}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.sequenceTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: label,
              decoration: InputDecoration(labelText: l10n.sequenceLabel),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: from,
                    keyboardType: TextInputType.number,
                    decoration:
                        InputDecoration(labelText: l10n.sequenceBarsFrom),
                  ),
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: TextField(
                    controller: to,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: l10n.sequenceBarsTo),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.songSave),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final max = lastBar ?? 9999;
    final a = (int.tryParse(from.text) ?? step.from!).clamp(1, max);
    final b = (int.tryParse(to.text) ?? a).clamp(a, max);
    onChanged(step.copyWith(label: label.text.trim(), from: a, to: b));
  }
}
