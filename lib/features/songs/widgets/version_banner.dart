import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/info_pill.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/song_versions_tab.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Which version is shown, with its feel, order and notes. Nothing for the
/// original.
class VersionBanner extends StatelessWidget {
  const VersionBanner({super.key, required this.view});

  final SongVersionView view;

  @override
  Widget build(BuildContext context) {
    final version = view.version;
    if (version == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final muted = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: context.palette.muted);
    return Padding(
      padding: const EdgeInsets.only(top: AppTokens.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space4,
            children: [
              InfoPill(
                label: version.inSet
                    ? l10n.songShowsSet(version.name)
                    : l10n.songShowsVersion(version.name),
                icon: version.inSet
                    ? LucideIcons.listMusic
                    : LucideIcons.gitBranch,
                color: Theme.of(context).colorScheme.primary,
              ),
              if ((version.timeSignature ?? '').isNotEmpty)
                InfoPill(label: version.timeSignature!),
              if ((version.style ?? '').isNotEmpty)
                InfoPill(label: version.style!),
            ],
          ),
          if (view.sequenceOutdated)
            Padding(
              padding: const EdgeInsets.only(top: AppTokens.space4),
              child: Text(
                l10n.sequenceOutdated,
                style: muted?.copyWith(color: context.palette.warning),
              ),
            )
          else if (view.sequence != null)
            Padding(
              padding: const EdgeInsets.only(top: AppTokens.space4),
              child: Text(
                '${l10n.sequenceTitle}: '
                '${describeSequence(context, view.sequence!)}',
                style: muted,
              ),
            ),
          if ((version.notes ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppTokens.space4),
              child: Text(version.notes!, style: muted),
            ),
        ],
      ),
    );
  }
}

/// The order of the parts as buttons above the notes: tapping one jumps to its
/// first bar.
class SequenceBar extends ConsumerWidget {
  const SequenceBar({super.key, required this.request, required this.onStep});

  final SongRequest request;
  final ValueChanged<SequenceStep> onStep;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view =
        ref.watch(songVersionViewProvider(request)).value;
    final steps = view?.sequence?.where((s) => s.hasBars).toList() ?? const [];
    if (view == null || steps.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    if (view.sequenceOutdated) {
      return Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space12, vertical: AppTokens.space8),
        child: Text(
          l10n.sequenceOutdated,
          style: TextStyle(color: context.palette.warning),
        ),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space12, vertical: AppTokens.space4),
      child: Row(
        children: [
          for (final s in steps)
            Padding(
              padding: const EdgeInsets.only(right: AppTokens.space8),
              child: ActionChip(
                label: Text([
                  if (s.repeat > 1) l10n.sequenceRepeat(s.repeat),
                  if (s.label.isNotEmpty) s.label,
                  l10n.sequenceBars(s.from!, s.to ?? s.from!),
                ].join(' · ')),
                onPressed: () => onStep(s),
              ),
            ),
        ],
      ),
    );
  }
}
