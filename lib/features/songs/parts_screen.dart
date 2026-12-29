import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/music/part_edit.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/groups/group_screen.dart'
    show confirmDialog;
import 'package:songsetcentral/features/practice/core/pitch_range.dart'
    show noteName;
import 'package:songsetcentral/features/practice/core/sing_along.dart'
    show partSpan;
import 'package:songsetcentral/features/songs/data/score_import.dart';
import 'package:songsetcentral/features/songs/data/score_save.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/song_voices.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/key_capo.dart'
    show signedSteps;
import 'package:songsetcentral/features/songs/widgets/song_voices_tab.dart'
    show promptVoiceName, voicePresetLabel;
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The chooser of one file with notes, replaced in tests.
final partFileChooserProvider = Provider<Future<PickedFile?> Function()>(
    (ref) => () => pickFile(extensions: kScoreImportExtensions));

/// Instruments to choose from, with their General MIDI number.
List<(String, int)> partInstruments(AppLocalizations l10n) => [
      (l10n.instrumentPiano, 0),
      (l10n.instrumentOrgan, 19),
      (l10n.instrumentGuitar, 25),
      (l10n.instrumentElectricGuitar, 27),
      (l10n.instrumentBassGuitar, 33),
      (l10n.instrumentViolin, 40),
      (l10n.instrumentViola, 41),
      (l10n.instrumentCello, 42),
      (l10n.instrumentDoubleBass, 43),
      (l10n.instrumentFlute, 73),
      (l10n.instrumentOboe, 68),
      (l10n.instrumentClarinet, 71),
      (l10n.instrumentSaxophone, 65),
      (l10n.instrumentTrumpet, 56),
      (l10n.instrumentHorn, 60),
      (l10n.instrumentTrombone, 57),
    ];

/// The parts in the notes of a song: who sings or plays which, copies to
/// change, and parts from other files.
class PartsScreen extends ConsumerStatefulWidget {
  const PartsScreen({super.key, required this.songId, this.version});

  final String songId;
  final String? version;

  @override
  ConsumerState<PartsScreen> createState() => _PartsScreenState();
}

class _PartsScreenState extends ConsumerState<PartsScreen> {
  SongScore? _score;
  SongVersionView? _view;
  bool _hasOriginal = false;
  bool _loading = true;
  bool _busy = false;

  /// The version that is shown; saving may have made one.
  late String? _version = widget.version;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = songRequest(widget.songId, version: _version);
    final view = await firstValue(ref, songVersionViewProvider(request));
    final score = await firstValue(ref, songRequestScoreProvider(request));
    final original =
        await ref.read(songRepositoryProvider).originalScore(widget.songId);
    if (!mounted) return;
    setState(() {
      _view = view;
      _version = view?.version?.id ?? _version;
      _score = score;
      _hasOriginal = original != null;
      _loading = false;
    });
  }

  /// Changes the parts and keeps them at once. The original notes and those of
  /// others are never changed: then it becomes a version.
  Future<void> _change(SongScore Function(SongScore) op) async {
    if (_busy || _score == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final next = op(_score!);
    setState(() => _busy = true);
    try {
      final view = await saveEditedScore(
        ref,
        widget.songId,
        _view,
        next,
        hasOriginal: _hasOriginal,
        versionName: l10n.notationEditedVersionName,
      );
      if (!mounted) return;
      setState(() {
        _view = view;
        _version = view?.version?.id ?? _version;
        _score = next;
      });
    } catch (e, st) {
      talker.handle(e, st, 'Changing parts');
      messenger.showSnackBar(SnackBar(content: Text(l10n.songImportFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _assign(Part part) async {
    final l10n = context.l10n;
    final chosen = await showModalBottomSheet<_Role>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: BoxConstraints(
          maxWidth: 640, maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      builder: (_) => const _RoleSheet(),
    );
    if (chosen == null || !mounted) return;
    var name = chosen.name;
    if (name == null) {
      name = normalizeVoiceName(
          await promptVoiceName(context, initial: part.name) ?? '');
      if (name == null) return;
      await _change((s) => renamePart(s, part.id, name!));
      return;
    }
    final others = _score!.copyWith(parts: [
      for (final p in _score!.parts)
        if (p.id != part.id) p,
    ]);
    await _change((s) => assignPart(s, part.id,
        name: freePartName(others, name!),
        kind: chosen.kind,
        program: chosen.program));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.partsAssigned(part.name, name))));
  }

  Future<void> _edit(Part part) async {
    await context.push(Uri(
      path: '/songs/${widget.songId}/notation-edit',
      queryParameters: {'version': ?_version, 'part': part.id},
    ).toString());
    if (mounted) await _load();
  }

  Future<void> _fromFile() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final file = await ref.read(partFileChooserProvider)();
    if (file == null || !mounted) return;
    final other = parseMusicScoreFile(file.bytes, file.name);
    if (other == null || other.parts.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.songImportFailed)));
      return;
    }
    final add = await showDialog<({Set<String> parts, int move})>(
      context: context,
      builder: (_) => _AddPartsDialog(
          file: file.name, other: other, fit: comparePart(_score!, other)),
    );
    if (add == null || add.parts.isEmpty) return;
    await _change((s) => addParts(s, other, add.parts, move: add.move));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final score = _score;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.partsTitle)),
      floatingActionButton: score == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _busy ? null : _fromFile,
              icon: const Icon(LucideIcons.filePlus),
              label: Text(l10n.partsFromFile),
            ),
      body: SafeArea(
        child: _loading
            ? const LoadingState()
            : score == null
                ? EmptyState(
                    icon: LucideIcons.music, title: l10n.singNothing)
                : _list(score),
      ),
    );
  }

  Widget _list(SongScore score) {
    final l10n = context.l10n;
    final muted = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: context.palette.muted);
    final version = savesAsVersion(ref, _view, hasOriginal: _hasOriginal);
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        Padding(
          padding: const EdgeInsets.all(AppTokens.space12),
          child: Text(
              version
                  ? '${l10n.partsHint} ${l10n.notationEditCreatesVersion}'
                  : l10n.partsHint,
              style: muted),
        ),
        for (final (i, part) in score.parts.indexed)
          StudioRow(
            icon: part.kind == PartKind.voice
                ? LucideIcons.mic
                : LucideIcons.music,
            title: part.name.isEmpty ? '–' : part.name,
            subtitle: [
              if (partSpan(score, part.id) case final span?)
                '${noteName(span.low)} – ${noteName(span.high)}',
              // Files often only count them.
              if (part.instrument?.name case final name
                  when name != part.name &&
                      !RegExp(r'^Instrument \d+$').hasMatch(name ?? ''))
                name ?? '',
            ].where((t) => t.isNotEmpty).join(' · '),
            onTap: _busy ? null : () => _assign(part),
            trailing: PopupMenuButton<VoidCallback>(
              tooltip: l10n.menuMore,
              enabled: !_busy,
              onSelected: (run) => run(),
              itemBuilder: (context) => [
                menuItem(() => _assign(part), LucideIcons.userCheck,
                    l10n.partsAssign),
                menuItem(
                    () => _edit(part), LucideIcons.pencil, l10n.notationEdit),
                menuItem(() => _change((s) => duplicatePart(s, part.id)),
                    LucideIcons.copy, l10n.partsDuplicate),
                if (i > 0)
                  menuItem(() => _change((s) => movePart(s, i, i - 1)),
                      LucideIcons.arrowUp, l10n.partsUp),
                if (i < score.parts.length - 1)
                  menuItem(() => _change((s) => movePart(s, i, i + 1)),
                      LucideIcons.arrowDown, l10n.partsDown),
                if (score.parts.length > 1)
                  menuItem(() async {
                    if (await confirmDialog(context,
                        title: l10n.partsRemove,
                        body: l10n.partsRemoveBody(part.name))) {
                      await _change((s) => removePart(s, part.id));
                    }
                  }, LucideIcons.trash2, l10n.partsRemove),
              ],
            ),
          ),
      ],
    );
  }
}

/// [name] null = one's own words.
typedef _Role = ({String? name, PartKind kind, int? program});

class _RoleSheet extends StatelessWidget {
  const _RoleSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget choice(String label, _Role role) => ActionChip(
          label: Text(label),
          onPressed: () => Navigator.pop(context, role),
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            AppTokens.space16, 0, AppTokens.space16, AppTokens.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(l10n.partsVoice),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space4,
              children: [
                for (final p in VoicePreset.values)
                  if (voicePresetLabel(l10n, p) case final name)
                    choice(name,
                        (name: name, kind: PartKind.voice, program: null)),
              ],
            ),
            SectionTitle(l10n.partsInstrument),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space4,
              children: [
                for (final (name, program) in partInstruments(l10n))
                  choice(name, (
                    name: name,
                    kind: PartKind.instrument,
                    program: program,
                  )),
              ],
            ),
            const SizedBox(height: AppTokens.space12),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context,
                  (name: null, kind: PartKind.instrument, program: null)),
              icon: const Icon(LucideIcons.pencil, size: 18),
              label: Text(l10n.partsOwnName),
            ),
          ],
        ),
      ),
    );
  }
}

/// Which parts of a file are added, and in which key.
class _AddPartsDialog extends StatefulWidget {
  const _AddPartsDialog(
      {required this.file, required this.other, required this.fit});

  final String file;
  final SongScore other;
  final PartFit fit;

  @override
  State<_AddPartsDialog> createState() => _AddPartsDialogState();
}

class _AddPartsDialogState extends State<_AddPartsDialog> {
  late final _chosen = {
    if (widget.other.parts.length == 1) widget.other.parts.single.id,
  };
  bool _fitKey = true;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fit = widget.fit;
    return AlertDialog(
      title: Text(l10n.partsFromFile),
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.file),
          for (final p in widget.other.parts)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(p.name.isEmpty ? '–' : p.name),
              value: _chosen.contains(p.id),
              onChanged: (on) => setState(
                  () => on! ? _chosen.add(p.id) : _chosen.remove(p.id)),
            ),
          if (fit.move != 0) ...[
            const SizedBox(height: AppTokens.space8),
            Text(l10n.partsOtherKey(fit.otherKey!, fit.key!)),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.partsFitKey(fit.key!, signedSteps(fit.move))),
              value: _fitKey,
              onChanged: (v) => setState(() => _fitKey = v),
            ),
          ] else if (fit.key != null && fit.key == fit.otherKey)
            Text(l10n.partsSameKey(fit.key!)),
          if (fit.bars != fit.otherBars) ...[
            const SizedBox(height: AppTokens.space8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(LucideIcons.alertTriangle,
                    size: 18, color: context.palette.warning),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                    child: Text(l10n.partsOtherBars(fit.otherBars, fit.bars))),
              ],
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.songCancel),
        ),
        FilledButton(
          onPressed: _chosen.isEmpty
              ? null
              : () => Navigator.pop(
                  context, (parts: _chosen, move: _fitKey ? fit.move : 0)),
          child: Text(l10n.partsAdd),
        ),
      ],
    );
  }
}
