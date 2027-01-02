import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/music/merge_parts.dart';
import 'package:songsetcentral/core/music/part_edit.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/voice_match.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/group_screen.dart'
    show confirmDialog;
import 'package:songsetcentral/features/groups/my_voice_card.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart'
    show noteName;
import 'package:songsetcentral/features/practice/core/sing_along.dart'
    show partSpan;
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/features/songs/data/my_voice.dart';
import 'package:songsetcentral/features/songs/data/reading_profile.dart';
import 'package:songsetcentral/features/songs/data/score_import.dart';
import 'package:songsetcentral/features/songs/data/score_save.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/song_voices.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/key_capo.dart'
    show signedSteps;
import 'package:songsetcentral/features/songs/widgets/song_attachments_tab.dart'
    show AttachmentCard;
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

/// The voices of a song. They are the parts in its notes: who sings or plays
/// which, copies to change, parts from other files, and the recordings and
/// PDFs of each. Voices from before there were notes stay below, with their
/// files, until they are assigned.
class SongVoicesTab extends ConsumerStatefulWidget {
  const SongVoicesTab({super.key, required this.songId, this.version});

  final String songId;
  final String? version;

  @override
  ConsumerState<SongVoicesTab> createState() => _SongVoicesTabState();
}

class _SongVoicesTabState extends ConsumerState<SongVoicesTab> {
  SongScore? _score;
  SongVersionView? _view;
  bool _hasOriginal = false;
  bool _loading = true;
  bool _busy = false;

  /// The version that is shown; saving may have made one.
  late String? _version = widget.version;

  SongRequest get _request => songRequest(widget.songId, version: _version);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = _request;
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
    final linked = _links()
        .entries
        .where((e) => _score!.parts[e.value].id == part.id)
        .map((e) => e.key)
        .toList();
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
      await _follow(linked, part.id);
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
    await _follow(linked, part.id);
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

  List<SongVoice> get _voices =>
      ref.read(songVoicesProvider(widget.songId)).value ?? const [];

  /// Which part each voice with files belongs to.
  Map<String, int> _links() => _score == null
      ? const {}
      : linkVoices(
          {for (final v in _voices) v.id: v.name},
          [for (final p in _score!.parts) PartLabel.of(p)],
        );

  /// The files of a part stay with it when it gets another name.
  Future<void> _follow(List<String> voices, String part) async {
    final now = _score?.partById(part);
    if (now == null) return;
    final links = _links();
    for (final id in voices) {
      final at = links[id];
      if (at == null || _score!.parts[at].id != part) {
        await ref.read(songRepositoryProvider).renameVoice(id, now.name);
      }
    }
  }

  /// Gives files to [part], or takes them away.
  Future<void> _chooseFiles(Part part) async {
    final l10n = context.l10n;
    final files =
        ref.read(songAttachmentsProvider(widget.songId)).value ?? const [];
    if (files.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.voicesNoFiles)));
      return;
    }
    final own = {
      for (final e in _links().entries)
        if (_score!.parts[e.value].id == part.id) e.key,
    };
    final chosen = {
      for (final f in files)
        if (own.contains(f.voiceId)) f.id,
    };
    final before = {...chosen};
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, set) => AlertDialog(
          title: Text(l10n.voicesFilesTitle(part.name)),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final f in files)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(f.title ?? f.remoteUrl ?? f.kind),
                  value: chosen.contains(f.id),
                  onChanged: (on) => set(
                      () => on! ? chosen.add(f.id) : chosen.remove(f.id)),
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
      ),
    );
    if (ok != true) return;
    final repo = ref.read(songRepositoryProvider);
    final more = chosen.difference(before);
    if (more.isNotEmpty) {
      final voice = own.firstOrNull ??
          await repo.addVoice(
            songId: widget.songId,
            name: part.name,
            position: nextVoicePosition(_voices.map((v) => v.position)),
          );
      for (final id in more) {
        await repo.setAttachmentVoice(id, voice);
      }
    }
    for (final id in before.difference(chosen)) {
      await repo.setAttachmentVoice(id, null);
    }
  }

  /// Says which part a voice without notes is. Its files go there; nothing is
  /// lost.
  Future<void> _match(SongVoice voice) async {
    final l10n = context.l10n;
    final parts = _score!.parts;
    final part = await showDialog<Part>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.voicesMatchTitle(voice.name)),
        children: [
          for (final p in parts)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, p),
              child: Text(p.name.isEmpty ? '–' : p.name),
            ),
        ],
      ),
    );
    if (part == null) return;
    final repo = ref.read(songRepositoryProvider);
    final there = _links()
        .entries
        .where((e) => parts[e.value].id == part.id)
        .firstOrNull
        ?.key;
    if (there == null) return repo.renameVoice(voice.id, part.name);
    for (final f
        in ref.read(songAttachmentsProvider(widget.songId)).value ??
            const <SongAttachment>[]) {
      if (f.voiceId == voice.id) await repo.setAttachmentVoice(f.id, there);
    }
    // Voices below it would go with it.
    if (!_voices.any((v) => v.parentId == voice.id)) {
      await repo.deleteVoice(voice.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Another version was chosen, or the notes were changed elsewhere.
    ref.listen(
        songVersionViewProvider(_request)
            .select((v) => (v.value?.version?.id, v.value?.scoreDoc)),
        (before, now) {
      if (before != null && before != now && !_busy && !_loading) _load();
    });
    final score = _score;
    final voices = ref.watch(songVoicesProvider(widget.songId)).value;
    final files =
        ref.watch(songAttachmentsProvider(widget.songId)).value ?? const [];
    return Scaffold(
      floatingActionButton: score == null
          ? null
          : FloatingActionButton.extended(
              heroTag: 'voiceFab',
              onPressed: _busy ? null : _fromFile,
              icon: const Icon(LucideIcons.filePlus),
              label: Text(l10n.partsFromFile),
            ),
      body: _loading || voices == null
          ? const LoadingState()
          : score == null && voices.isEmpty
              ? EmptyState(
                  icon: LucideIcons.users,
                  title: l10n.voicesEmpty,
                  message: l10n.voicesEmptyHint,
                )
              : _list(score, voices, files),
    );
  }

  Widget _list(
      SongScore? score, List<SongVoice> voices, List<SongAttachment> files) {
    final l10n = context.l10n;
    final muted = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: context.palette.muted);
    final links = _links();
    final group = ref.watch(songOpenGroupProvider(widget.songId));
    final mine = ref.watch(myPartProvider(_request))?.match;
    final version =
        score != null && savesAsVersion(ref, _view, hasOriginal: _hasOriginal);
    List<Widget> cards(bool Function(String? voice) test) => [
          for (final f in files)
            if (test(f.voiceId))
              Padding(
                padding: const EdgeInsets.fromLTRB(AppTokens.space24, 0,
                    AppTokens.space12, AppTokens.space8),
                child: AttachmentCard(
                    songId: widget.songId, attachment: f, voices: voices),
              ),
        ];
    final others = [
      for (final v in voices)
        if (!links.containsKey(v.id)) v,
    ];
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        if (score != null) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(AppTokens.space12,
                AppTokens.space12, AppTokens.space12, 0),
            child: MyVoiceCard(groupId: group),
          ),
          Padding(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: Text(
                version
                    ? '${l10n.partsHint} ${l10n.notationEditCreatesVersion}'
                    : l10n.partsHint,
                style: muted),
          ),
          for (final (i, part) in score.parts.indexed) ...[
            _partRow(score, i, part,
                mine: (mine?.isClear ?? false) && mine!.parts.contains(i)),
            ...cards((v) => v != null && links[v] == i),
          ],
        ],
        if (others.isNotEmpty) ...[
          if (score != null) ...[
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppTokens.space12),
              child: SectionTitle(l10n.voicesWithoutNotes),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppTokens.space12, 0,
                  AppTokens.space12, AppTokens.space8),
              child: Text(l10n.voicesWithoutNotesHint, style: muted),
            ),
          ],
          for (final v in others) ...[
            StudioRow(
              icon: LucideIcons.users,
              title: v.name,
              subtitle: [
                if (score == null) l10n.voicesWithoutNotes,
                l10n.voiceFileCount(
                    files.where((f) => f.voiceId == v.id).length),
              ].join(' · '),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (score != null)
                    TextButton(
                      onPressed: () => _match(v),
                      child: Text(l10n.voicesMatch),
                    ),
                  _voiceMenu(v),
                ],
              ),
            ),
            ...cards((id) => id == v.id),
          ],
        ],
      ],
    );
  }

  Widget _voiceMenu(SongVoice voice) {
    final l10n = context.l10n;
    final repo = ref.read(songRepositoryProvider);
    return PopupMenuButton<VoidCallback>(
      tooltip: l10n.menuMore,
      onSelected: (run) => run(),
      itemBuilder: (context) => [
        menuItem(() async {
          final name = normalizeVoiceName(
              await promptVoiceName(this.context, initial: voice.name) ?? '');
          if (name != null) await repo.renameVoice(voice.id, name);
        }, LucideIcons.pencil, l10n.voiceRename),
        menuItem(() async {
          if (await confirmDialog(this.context,
              title: l10n.voiceDelete,
              body: _voices.any((v) => v.parentId == voice.id)
                  ? l10n.voiceDeleteSectionConfirm
                  : l10n.voiceDeleteConfirm)) {
            await repo.deleteVoice(voice.id);
          }
        }, LucideIcons.trash2, l10n.voiceDelete),
      ],
    );
  }

  Future<void> _merge(SongScore score, Part part) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final chosen = await showDialog<({String other, String name})>(
      context: context,
      builder: (_) =>
          _MergeDialog(
        part: part,
        partners: mergePartners(score, part),
        order: [for (final p in score.parts) p.id],
      ),
    );
    if (chosen == null || !mounted) return;
    final before = {for (final p in score.parts) p.id};
    await _change((s) => mergeParts(s, part.id, chosen.other, chosen.name));
    final made =
        _score?.parts.where((p) => !before.contains(p.id)).firstOrNull;
    if (made == null || !mounted) return;
    final view = ref.read(songViewProvider(widget.songId).notifier);
    final tabs = DefaultTabController.maybeOf(context);
    messenger.showSnackBar(SnackBar(
      persist: false,
      content: Text(l10n.partsMerged(made.name)),
      action: SnackBarAction(
        label: l10n.partsShowOnly,
        onPressed: () {
          view.setVisible({made.id});
          // The notes are the second tab; the song may be closed by now.
          if (mounted) tabs?.animateTo(1);
        },
      ),
    ));
  }

  Widget _partRow(SongScore score, int i, Part part, {required bool mine}) {
    final l10n = context.l10n;
    return StudioRow(
      icon: part.kind == PartKind.voice
          ? LucideIcons.mic
          : LucideIcons.music,
      title: part.name.isEmpty ? '–' : part.name,
      subtitle: [
            if (mine) l10n.voicesMine,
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
          menuItem(() => _chooseFiles(part), LucideIcons.paperclip,
                    l10n.voicesFiles),
          menuItem(
              () => _edit(part), LucideIcons.pencil, l10n.notationEdit),
          menuItem(() => _change((s) => duplicatePart(s, part.id)),
              LucideIcons.copy, l10n.partsDuplicate),
          if (mergePartners(score, part).isNotEmpty)
            menuItem(() => _merge(score, part), LucideIcons.combine,
                l10n.partsMerge),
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
    );
  }
}

/// Which part another one is put together with, and what the new one is called.
class _MergeDialog extends StatefulWidget {
  const _MergeDialog(
      {required this.part, required this.partners, required this.order});

  final Part part;
  final List<Part> partners;

  /// The parts as they stand on the page.
  final List<String> order;

  @override
  State<_MergeDialog> createState() => _MergeDialogState();
}

class _MergeDialogState extends State<_MergeDialog> {
  int _at(Part p) => widget.order.indexOf(p.id);

  /// The one below, as a rule.
  late Part _other = widget.partners.firstWhere(
      (p) => _at(p) > _at(widget.part),
      orElse: () => widget.partners.last);
  late final _name = TextEditingController(text: _proposal);

  /// The upper one first, as on the page.
  String get _proposal {
    final both = [widget.part, _other]
      ..sort((a, b) => _at(a).compareTo(_at(b)));
    return [
      for (final p in both)
        if (p.name.isNotEmpty) p.name,
    ].join(' + ');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.partsMergeTitle),
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.partsMergeHint(widget.part.name)),
          const SizedBox(height: AppTokens.space8),
          for (final p in widget.partners)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(p.id == _other.id
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked),
              selected: p.id == _other.id,
              title: Text(p.name.isEmpty ? '–' : p.name),
              onTap: () => setState(() {
                final own = _name.text != _proposal;
                _other = p;
                if (!own) _name.text = _proposal;
              }),
            ),
          const SizedBox(height: AppTokens.space8),
          TextField(
            controller: _name,
            decoration: InputDecoration(labelText: l10n.partsMergeName),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.songCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, (
            other: _other.id,
            name: _name.text.trim().isEmpty ? _proposal : _name.text.trim(),
          )),
          child: Text(l10n.partsMergeTitle),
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
            Text(l10n.partsOtherKey(
                spelled(fit.otherKey!), spelled(fit.key!))),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.partsFitKey(
                  spelled(fit.key!), signedSteps(fit.move))),
              value: _fitKey,
              onChanged: (v) => setState(() => _fitKey = v),
            ),
          ] else if (fit.key != null && fit.key == fit.otherKey)
            Text(l10n.partsSameKey(spelled(fit.key!))),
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

/// Localised label for a voice preset.
String voicePresetLabel(AppLocalizations l10n, VoicePreset preset) =>
    switch (preset) {
      VoicePreset.soprano => l10n.voicePresetSoprano,
      VoicePreset.mezzoSoprano => l10n.voicePresetMezzoSoprano,
      VoicePreset.alto => l10n.voicePresetAlto,
      VoicePreset.tenor => l10n.voicePresetTenor,
      VoicePreset.baritone => l10n.voicePresetBaritone,
      VoicePreset.bass => l10n.voicePresetBass,
    };

/// Asks for the name of a part.
Future<String?> promptVoiceName(BuildContext context, {String? initial}) async {
  final l10n = context.l10n;
  final ctrl = TextEditingController(text: initial);
  final result = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.voiceRename),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(labelText: l10n.voiceName),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.songCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, ctrl.text),
          child: Text(l10n.songSave),
        ),
      ],
    ),
  );
  return result;
}
