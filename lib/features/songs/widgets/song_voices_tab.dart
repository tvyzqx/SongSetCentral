import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/accessibility/semantic_labels.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/song_voices.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Manages a song's choir voices: sections (SATB and beyond) and their divisi
/// parts (Bass 1 / Bass 2 — equal members of a section, distinguished by range,
/// not rank). A section holds the material shared by all its parts; each part
/// adds the notes it is responsible for. Per-voice file assignment is in the
/// Files tab.
class SongVoicesTab extends ConsumerWidget {
  const SongVoicesTab({super.key, required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final voicesAsync = ref.watch(songVoicesProvider(songId));
    final attachments =
        ref.watch(songAttachmentsProvider(songId)).value ?? const [];

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'voiceFab',
        onPressed: () => _showAddSheet(context, ref),
        icon: const Icon(LucideIcons.userPlus),
        label: Text(l10n.voiceAdd),
      ),
      body: voicesAsync.when(
        loading: () => const LoadingState(),
        error: (_, _) => const ErrorState(),
        data: (voices) {
          if (voices.isEmpty) {
            return EmptyState(
              icon: LucideIcons.users,
              title: l10n.voicesEmpty,
              message: l10n.voicesEmptyHint,
              actionLabel: l10n.voiceAdd,
              onAction: () => _showAddSheet(context, ref),
            );
          }
          // Direct (per-voice) file counts.
          final counts = <String, int>{};
          for (final a in attachments) {
            final vid = a.voiceId;
            if (vid != null) counts[vid] = (counts[vid] ?? 0) + 1;
          }
          final groups = buildVoiceGroups<SongVoice>(
            voices: voices,
            id: (v) => v.id,
            parentId: (v) => v.parentId,
          );
          return ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(
                AppTokens.space16, AppTokens.space12, AppTokens.space16, 96),
            itemCount: groups.length,
            onReorder: (oldIndex, newIndex) {
              final ids = reorderIds(
                groups.map((g) => g.section.id).toList(),
                oldIndex,
                newIndex,
              );
              ref.read(songRepositoryProvider).setVoicePositions(ids);
            },
            itemBuilder: (context, i) {
              final group = groups[i];
              return Padding(
                key: ValueKey(group.section.id),
                padding: const EdgeInsets.only(bottom: AppTokens.space12),
                child: _SectionCard(
                  songId: songId,
                  group: group,
                  counts: counts,
                  reorderIndex: i,
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showAddSheet(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final preset in VoicePreset.values)
              ListTile(
                leading: const Icon(LucideIcons.users),
                title: Text(voicePresetLabel(l10n, preset)),
                onTap: () {
                  Navigator.pop(context);
                  _addSection(ref, voicePresetLabel(l10n, preset));
                },
              ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(LucideIcons.plus),
              title: Text(l10n.voiceAddCustom),
              onTap: () async {
                Navigator.pop(context);
                final name = await promptVoiceName(context);
                if (name != null) _addSection(ref, name);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addSection(WidgetRef ref, String rawName) async {
    final name = normalizeVoiceName(rawName);
    if (name == null) return;
    final repo = ref.read(songRepositoryProvider);
    final existing = ref.read(songVoicesProvider(songId)).value ?? const [];
    await repo.addVoice(
      songId: songId,
      name: name,
      position: nextVoicePosition(existing.map((v) => v.position)),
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

/// One section (e.g. "Bass") with its divisi parts listed underneath.
class _SectionCard extends ConsumerWidget {
  const _SectionCard({
    required this.songId,
    required this.group,
    required this.counts,
    required this.reorderIndex,
  });

  final String songId;
  final VoiceGroup<SongVoice> group;
  final Map<String, int> counts;
  final int reorderIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final section = group.section;
    final sectionCount = counts[section.id] ?? 0;
    final sharedLabel = group.isDivided
        ? l10n.voiceSharedFiles(sectionCount)
        : l10n.voiceFileCount(sectionCount);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ReorderableDragStartListener(
                index: reorderIndex,
                child: Icon(LucideIcons.gripVertical,
                    size: 18, color: context.palette.muted),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Semantics(
                  label: joinSemantics([section.name, sharedLabel]),
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(section.name,
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800)),
                        Text(sharedLabel,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: context.palette.muted)),
                      ],
                    ),
                  ),
                ),
              ),
              _SectionMenu(songId: songId, group: group),
            ],
          ),
          if (group.isDivided) ...[
            const SizedBox(height: AppTokens.space8),
            for (final part in group.parts)
              _PartRow(
                part: part,
                fileCount: counts[part.id] ?? 0,
              ),
          ],
        ],
      ),
    );
  }
}

/// A divisi part row (indented under its section) with rename / delete.
class _PartRow extends ConsumerWidget {
  const _PartRow({required this.part, required this.fileCount});

  final SongVoice part;
  final int fileCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: AppTokens.space24, top: 2),
      child: Row(
        children: [
          Icon(LucideIcons.cornerDownRight,
              size: 14, color: context.palette.muted),
          const SizedBox(width: AppTokens.space8),
          Expanded(
            child: Semantics(
              label: joinSemantics([part.name, l10n.voiceFileCount(fileCount)]),
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(part.name,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: AppTokens.space8),
                    Text(l10n.voiceFileCount(fileCount),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: context.palette.muted)),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.voiceRename,
            visualDensity: VisualDensity.compact,
            icon: const Icon(LucideIcons.pencil, size: 16),
            onPressed: () => _rename(context, ref, part),
          ),
          IconButton(
            tooltip: l10n.voiceDelete,
            visualDensity: VisualDensity.compact,
            icon: const Icon(LucideIcons.x, size: 16),
            onPressed: () =>
                ref.read(songRepositoryProvider).deleteVoice(part.id),
          ),
        ],
      ),
    );
  }
}

/// Overflow menu for a section: split / add part / rename / delete.
class _SectionMenu extends ConsumerWidget {
  const _SectionMenu({required this.songId, required this.group});

  final String songId;
  final VoiceGroup<SongVoice> group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final section = group.section;
    return PopupMenuButton<String>(
      icon: const Icon(LucideIcons.moreVertical, size: 18),
      onSelected: (value) async {
        switch (value) {
          case 'split':
            await _addParts(ref, [1, 2]);
          case 'addPart':
            await _addParts(ref, [group.parts.length + 1]);
          case 'rename':
            final name = await promptVoiceName(context, initial: section.name);
            if (name == null) return;
            final normalized = normalizeVoiceName(name);
            if (normalized != null) {
              await ref
                  .read(songRepositoryProvider)
                  .renameVoice(section.id, normalized);
            }
          case 'delete':
            if (context.mounted) await _confirmDelete(context, ref);
        }
      },
      itemBuilder: (context) => [
        if (!group.isDivided)
          PopupMenuItem(
            value: 'split',
            child: _menuRow(LucideIcons.split, l10n.voiceSplitInTwo),
          ),
        PopupMenuItem(
          value: 'addPart',
          child: _menuRow(LucideIcons.plus, l10n.voiceAddPart),
        ),
        PopupMenuItem(
          value: 'rename',
          child: _menuRow(LucideIcons.pencil, l10n.voiceRename),
        ),
        PopupMenuItem(
          value: 'delete',
          child: _menuRow(LucideIcons.trash2, l10n.voiceDelete),
        ),
      ],
    );
  }

  Widget _menuRow(IconData icon, String label) => Row(
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Text(label),
        ],
      );

  /// Adds divisi parts for [partNumbers] (e.g. `[1, 2]` to split, or `[3]` to
  /// add one more), each named like `Bass 1` (section name + part number).
  Future<void> _addParts(WidgetRef ref, List<int> partNumbers) async {
    final repo = ref.read(songRepositoryProvider);
    final all = ref.read(songVoicesProvider(songId)).value ?? const [];
    var pos = nextVoicePosition(all.map((v) => v.position));
    for (final n in partNumbers) {
      await repo.addVoice(
        songId: songId,
        name: divisiVoiceName(group.section.name, n),
        position: pos++,
        parentId: group.section.id,
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.voiceDelete),
        content: Text(
          group.isDivided ? l10n.voiceDeleteSectionConfirm : l10n.voiceDeleteConfirm,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.voiceDelete),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(songRepositoryProvider).deleteVoice(group.section.id);
    }
  }
}

Future<void> _rename(
    BuildContext context, WidgetRef ref, SongVoice voice) async {
  final name = await promptVoiceName(context, initial: voice.name);
  if (name == null) return;
  final normalized = normalizeVoiceName(name);
  if (normalized != null) {
    await ref.read(songRepositoryProvider).renameVoice(voice.id, normalized);
  }
}

/// Shared name prompt for adding a custom section or renaming a voice/part.
Future<String?> promptVoiceName(BuildContext context, {String? initial}) async {
  final l10n = context.l10n;
  final ctrl = TextEditingController(text: initial);
  final result = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(initial == null ? l10n.voiceAddCustom : l10n.voiceRename),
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
