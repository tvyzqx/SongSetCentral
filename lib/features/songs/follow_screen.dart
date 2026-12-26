import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/stage_session.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/songs/data/live_stage.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Says that someone leads a group, with the way to follow; nothing otherwise.
class LiveBanner extends ConsumerWidget {
  const LiveBanner({super.key, required this.groupId, this.group});

  final String groupId;

  /// Its name, where that is not clear from the page.
  final String? group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final live = ref.watch(liveStageProvider(groupId));
    if (live == null) return const SizedBox.shrink();
    void follow() => context.push('/collaborate/group/$groupId/follow');
    return StudioRow(
      icon: LucideIcons.radio,
      selected: true,
      title: l10n.liveNow(live.name.isEmpty ? l10n.liveSomeone : live.name,
          live.song?.title ?? '…'),
      subtitle: group,
      onTap: follow,
      trailing: FilledButton(
        style: goldButtonStyle,
        onPressed: follow,
        child: Text(l10n.liveFollow),
      ),
    );
  }
}

/// The stage as the leader of a group shows it: song and place follow. Whoever
/// turns a page themselves is on their own until they follow again; a lost
/// connection changes nothing on the page.
class FollowScreen extends ConsumerStatefulWidget {
  const FollowScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<FollowScreen> createState() => _FollowScreenState();
}

class _FollowScreenState extends ConsumerState<FollowScreen> {
  /// What was on the page when the person left; null = following.
  StageSession? _held;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = ref.watch(stageSessionProvider(widget.groupId));
    final live = ref.watch(liveStageProvider(widget.groupId));
    final session = _held ?? now;
    if (session == null) return _message(l10n.liveNobody);
    final song =
        ref.watch(songOfServerProvider((session.serverId, session.song)));
    if (song.isLoading && !song.hasValue) return _message('…');
    final here = song.value;
    if (here == null) return _message(l10n.liveSongMissing);
    final item = session.set.isEmpty
        ? null
        : ref
            .watch(setlistItemOfServerProvider(
                (session.serverId, session.set, session.item)))
            .value;
    return StageScreen(
      key: ValueKey((here.id, session.item)),
      songId: here.id,
      versionId: item?.versionId,
      keyOverride: item?.keyOverride,
      follow: StageFollow(
        place: session.place,
        step: session.step,
        name: live == null || live.name.isEmpty ? l10n.liveSomeone : live.name,
        ended: live == null,
        following: _held == null,
        onLeave: () {
          if (_held == null && mounted) setState(() => _held = session);
        },
        onReturn: () => setState(() => _held = null),
      ),
    );
  }

  Widget _message(String text) => Theme(
        data: ThemeData.dark(useMaterial3: true)
            .copyWith(scaffoldBackgroundColor: AppColorsStage.background),
        child: Scaffold(
          backgroundColor: AppColorsStage.background,
          body: SafeArea(
            child: Stack(
              children: [
                Center(
                  child: Padding(
                    padding: AppTokens.pagePadding,
                    child: Text(text,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: AppColorsStage.textStrong, fontSize: 18)),
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.a11yClose,
                  icon: const Icon(LucideIcons.x,
                      color: AppColorsStage.textStrong),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ),
      );
}
