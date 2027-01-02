import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/chord_patterns.dart';
import 'package:songsetcentral/core/music/chordpro.dart';
import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/song_score_projection.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/settings/music_card.dart'
    show EditingNames;
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/data/version_rights.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_view.dart'
    show sectionKindLabel;
import 'package:songsetcentral/l10n/l10n.dart';

/// Where the patterns of what is shown are kept: in the version when it has a
/// text of its own, else in the song. Null when the person cannot change that.
({String body, String key, String? version})? patternsHome(
    WidgetRef ref, SongVersionView view) {
  final v = view.version;
  if (v != null && v.bodyChordPro.trim().isNotEmpty) {
    final group = ref
        .read(groupsProvider)
        .value
        ?.where((g) => g.id == v.workspaceId)
        .firstOrNull;
    final rights = VersionRights.of(v,
        group: group,
        organization: ref.read(organizationProvider(group?.organizationId)));
    if (!rights.edit) return null;
    return (
      body: v.bodyChordPro,
      key: keyOfVersion(view.original, v),
      version: v.id,
    );
  }
  if (!ref.read(songEditableProvider(view.original))) return null;
  return (
    body: view.original.bodyChordPro,
    key: view.original.songKey ?? '',
    version: null,
  );
}

/// Writes down the chord patterns of a song: by hand, from its text, or from
/// another song that has the same ones.
Future<void> showPatternsSheet(
        BuildContext context, SongVersionView view) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (context) => ChordPatternsSheet(view: view),
    );

class ChordPatternsSheet extends ConsumerStatefulWidget {
  const ChordPatternsSheet({super.key, required this.view});

  final SongVersionView view;

  @override
  ConsumerState<ChordPatternsSheet> createState() =>
      _ChordPatternsSheetState();
}

class _Row {
  _Row(ChordPattern p)
      : name = TextEditingController(text: p.name),
        chords = TextEditingController(text: p.text);

  final TextEditingController name;
  final TextEditingController chords;

  ChordPattern get pattern => ChordPattern(name.text.trim(),
      [for (final t in patternTokens(chords.text)) withoutOtherNames(t)]);

  void dispose() {
    name.dispose();
    chords.dispose();
  }
}

class _ChordPatternsSheetState extends ConsumerState<ChordPatternsSheet> {
  late final _home = patternsHome(ref, widget.view);
  late final List<_Row> _rows = [
    for (final p in patternsOf(_home?.body ?? '')) _Row(p),
  ];
  List<ChordPattern>? _found;

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  /// What the text has, or the notes of a song without one.
  List<ChordPattern> _suggestions() {
    final body = _home?.body ?? '';
    var doc = ChordProDocument.parse(body);
    if (!hasChordProText(body)) {
      final score = widget.view.original.scoreDoc ?? '';
      if (score.isEmpty) return const [];
      try {
        doc = ChordProDocument.parse(songScoreToChordPro(decodeSongScore(score),
            textFromAnyPart: true));
      } catch (_) {
        return const [];
      }
    }
    return suggestPatterns(doc,
        nameOf: (s) =>
            s.label ??
            sectionKindLabel(context, s.kind) ??
            context.l10n.sectionVerse);
  }

  void _add(ChordPattern p) => setState(() {
        // An empty line is there to be filled.
        final empty = _rows
            .where((r) => r.pattern.tokens.isEmpty && r.name.text.isEmpty)
            .firstOrNull;
        if (empty != null && p.tokens.isNotEmpty) {
          empty.name.text = p.name;
          empty.chords.text = p.text;
        } else {
          _rows.add(_Row(p));
        }
      });

  void _remove(_Row row) {
    setState(() => _rows.remove(row));
    // Its fields let go of it first.
    WidgetsBinding.instance.addPostFrameCallback((_) => row.dispose());
  }

  Future<void> _fromOther() async {
    final p = await showModalBottomSheet<ChordPattern>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (context) => _OtherPatterns(
          songId: widget.view.original.id, songKey: _home?.key ?? ''),
    );
    if (p != null && mounted) _add(p);
  }

  Future<void> _save() async {
    final home = _home!;
    final body = withPatterns(home.body, [for (final r in _rows) r.pattern]);
    if (body != home.body) {
      final repo = ref.read(songRepositoryProvider);
      if (home.version case final id?) {
        await repo.updateVersion(
            id, SongVersionsCompanion(bodyChordPro: Value(body)));
      } else {
        await repo.updateSong(widget.view.original.id,
            SongsCompanion(bodyChordPro: Value(body)));
      }
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final songId = widget.view.original.id;
    final there = {for (final r in _rows) r.pattern.text};
    final found = [
      for (final p in _found ??= _suggestions())
        if (!there.contains(p.text)) p,
    ];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppTokens.space16, 0,
            AppTokens.space16, AppTokens.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.patterns, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppTokens.space4),
            Text(l10n.patternsHint),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.patternsShow),
              value: ref.watch(songViewProvider(songId)).value?.patterns ?? true,
              onChanged: ref.read(songViewProvider(songId).notifier).setPatterns,
            ),
            for (final (i, r) in _rows.indexed)
              Padding(
                key: ObjectKey(r),
                padding: const EdgeInsets.only(bottom: AppTokens.space12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: r.name,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              labelText: l10n.patternName,
                              isDense: true,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: '${l10n.a11yDelete}: '
                              '${r.name.text.isEmpty ? i + 1 : r.name.text}',
                          icon: const Icon(LucideIcons.trash2, size: 18),
                          onPressed: () => _remove(r),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.space8),
                    TextField(
                      controller: r.chords,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: l10n.patternChords,
                        hintText: 'G D Em C',
                        isDense: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ),
              ),
            if (_rows.isNotEmpty) const EditingNames(),
            Wrap(
              spacing: AppTokens.space8,
              children: [
                TextButton.icon(
                  onPressed: () => _add(const ChordPattern('', [])),
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: Text(l10n.patternAdd),
                ),
                TextButton.icon(
                  onPressed: _fromOther,
                  icon: const Icon(LucideIcons.copy, size: 18),
                  label: Text(l10n.patternFromOther),
                ),
              ],
            ),
            if (found.isNotEmpty) ...[
              const SizedBox(height: AppTokens.space8),
              Text(l10n.patternsFound,
                  style: Theme.of(context).textTheme.titleSmall),
              Wrap(
                spacing: AppTokens.space8,
                children: [
                  for (final p in found)
                    ActionChip(
                      avatar: const Icon(LucideIcons.plus, size: 16),
                      label: Text(
                        [
                          if (p.name.isNotEmpty) '${p.name}:',
                          for (final t in p.tokens) spelled(t),
                        ].join(' '),
                        softWrap: true,
                        maxLines: 3,
                      ),
                      onPressed: () => _add(p),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppTokens.space16),
            FilledButton(onPressed: _save, child: Text(l10n.songSave)),
          ],
        ),
      ),
    );
  }
}

/// The patterns of all other songs, each once, in the key of this one.
class _OtherPatterns extends ConsumerWidget {
  const _OtherPatterns({required this.songId, required this.songKey});

  final String songId;
  final String songKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final found = <String, (ChordPattern, Set<String>)>{};
    for (final s in ref.watch(songsStreamProvider).value ?? const <Song>[]) {
      if (s.id == songId) continue;
      for (final p in patternsOf(s.bodyChordPro)) {
        found
            .putIfAbsent(
                patternShape(p, key: s.songKey),
                () =>
                    (patternInKey(p, from: s.songKey, to: songKey), <String>{}))
            .$2
            .add(s.title);
      }
    }
    final list = found.values.toList()
      ..sort((a, b) => b.$2.length.compareTo(a.$2.length));
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: AppTokens.space16),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.space16),
          child: Text(list.isEmpty ? l10n.patternsNoOther : l10n.patternFromOther,
              style: Theme.of(context).textTheme.titleMedium),
        ),
        for (final (p, titles) in list)
          ListTile(
            title: Text([for (final t in p.tokens) spelled(t)].join(' ')),
            subtitle: Text(
              [
                if (p.name.isNotEmpty) p.name,
                titles.take(3).join(', ') + (titles.length > 3 ? ' …' : ''),
              ].join(' · '),
            ),
            onTap: () => Navigator.pop(context, p),
          ),
      ],
    );
  }
}
