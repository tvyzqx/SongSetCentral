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

/// Manages a song's choir voices (SATB and beyond): add (presets or custom),
/// rename, reorder and delete. Per-voice file assignment lives in the Files tab.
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
          // Count files per voice from the (unfiltered) attachment list.
          final counts = <String, int>{};
          for (final a in attachments) {
            final vid = a.voiceId;
            if (vid != null) counts[vid] = (counts[vid] ?? 0) + 1;
          }
          return ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(
                AppTokens.space16, AppTokens.space12, AppTokens.space16, 96),
            itemCount: voices.length,
            onReorder: (oldIndex, newIndex) {
              final ids = reorderIds(
                voices.map((v) => v.id).toList(),
                oldIndex,
                newIndex,
              );
              ref.read(songRepositoryProvider).setVoicePositions(ids);
            },
            itemBuilder: (context, i) {
              final v = voices[i];
              final count = counts[v.id] ?? 0;
              return Padding(
                key: ValueKey(v.id),
                padding: const EdgeInsets.only(bottom: AppTokens.space12),
                child: _VoiceCard(
                  songId: songId,
                  voice: v,
                  fileCount: count,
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
                leading: const Icon(LucideIcons.user),
                title: Text(voicePresetLabel(l10n, preset)),
                subtitle: Text(l10n.voiceDivisiHint),
                onTap: () {
                  Navigator.pop(context);
                  _addVoice(ref, voicePresetLabel(l10n, preset));
                },
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var part = 1; part <= kDivisiParts; part++)
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: ActionChip(
                          tooltip: divisiVoiceName(
                              voicePresetLabel(l10n, preset), part),
                          label: Text('$part'),
                          onPressed: () {
                            Navigator.pop(context);
                            _addVoice(
                              ref,
                              divisiVoiceName(
                                  voicePresetLabel(l10n, preset), part),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(LucideIcons.plus),
              title: Text(l10n.voiceAddCustom),
              onTap: () async {
                Navigator.pop(context);
                final name = await _promptName(context);
                if (name != null) _addVoice(ref, name);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addVoice(WidgetRef ref, String rawName) async {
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

class _VoiceCard extends ConsumerWidget {
  const _VoiceCard({
    required this.songId,
    required this.voice,
    required this.fileCount,
    required this.reorderIndex,
  });

  final String songId;
  final SongVoice voice;
  final int fileCount;
  final int reorderIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return GlassCard(
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: reorderIndex,
            child: Icon(LucideIcons.gripVertical,
                size: 18, color: context.palette.muted),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Semantics(
              label: joinSemantics([voice.name, l10n.voiceFileCount(fileCount)]),
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(voice.name,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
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
            icon: const Icon(LucideIcons.pencil, size: 18),
            onPressed: () async {
              final name = await _promptName(context, initial: voice.name);
              if (name == null) return;
              final normalized = normalizeVoiceName(name);
              if (normalized != null) {
                await ref
                    .read(songRepositoryProvider)
                    .renameVoice(voice.id, normalized);
              }
            },
          ),
          IconButton(
            tooltip: l10n.voiceDelete,
            icon: const Icon(LucideIcons.trash2, size: 18),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(l10n.voiceDelete),
                  content: Text(l10n.voiceDeleteConfirm),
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
                await ref.read(songRepositoryProvider).deleteVoice(voice.id);
              }
            },
          ),
        ],
      ),
    );
  }
}

/// Shared name prompt for adding a custom voice or renaming one.
Future<String?> _promptName(BuildContext context, {String? initial}) async {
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
