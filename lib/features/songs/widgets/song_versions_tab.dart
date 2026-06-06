import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/info_pill.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Lists alternate arrangements of a song and lets the user create / activate
/// / delete them. Creating a version snapshots the song's current body.
class SongVersionsTab extends ConsumerWidget {
  const SongVersionsTab({super.key, required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final versionsAsync = ref.watch(songVersionsProvider(songId));

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'versionFab',
        onPressed: () => _createVersion(context, ref),
        icon: const Icon(LucideIcons.plus),
        label: Text(l10n.versionNew),
      ),
      body: versionsAsync.when(
        loading: () => const LoadingState(),
        error: (_, _) => const ErrorState(),
        data: (versions) {
          if (versions.isEmpty) {
            return EmptyState(
              icon: LucideIcons.gitBranch,
              title: l10n.versionsEmpty,
              message: l10n.versionExamples,
              actionLabel: l10n.versionNew,
              onAction: () => _createVersion(context, ref),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
                AppTokens.space16, AppTokens.space12, AppTokens.space16, 96),
            itemCount: versions.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppTokens.space12),
            itemBuilder: (context, i) {
              final v = versions[i];
              return GlassCard(
                child: Row(
                  children: [
                    Icon(
                      v.isActive ? LucideIcons.checkCircle2 : LucideIcons.gitBranch,
                      color: v.isActive
                          ? context.palette.success
                          : context.palette.muted,
                    ),
                    const SizedBox(width: AppTokens.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(v.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          if (v.songKey != null || v.bpm != null) ...[
                            const SizedBox(height: 6),
                            Wrap(spacing: 6, children: [
                              if (v.songKey != null && v.songKey!.isNotEmpty)
                                InfoPill(label: v.songKey!),
                              if (v.bpm != null)
                                InfoPill(label: '${v.bpm} BPM'),
                            ]),
                          ],
                        ],
                      ),
                    ),
                    if (v.isActive)
                      InfoPill(
                        label: l10n.versionActive,
                        color: context.palette.success,
                      )
                    else
                      TextButton(
                        onPressed: () => ref
                            .read(songRepositoryProvider)
                            .activateVersion(songId, v.id),
                        child: Text(l10n.versionMakeActive),
                      ),
                    IconButton(
                      tooltip: context.l10n.a11yDelete,
                      icon: const Icon(LucideIcons.trash2, size: 18),
                      onPressed: () =>
                          ref.read(songRepositoryProvider).deleteVersion(v.id),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _createVersion(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final l10n = context.l10n;
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.versionNew),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: l10n.versionName,
            hintText: l10n.versionExamples,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(l10n.songSave),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    final song = await ref.read(songRepositoryProvider).getSong(songId);
    await ref.read(songRepositoryProvider).createVersion(
          songId: songId,
          name: name,
          songKey: song?.songKey,
          bpm: song?.bpm,
          bodyChordPro: song?.bodyChordPro ?? '',
        );
  }
}
