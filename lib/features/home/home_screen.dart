import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/accessibility/semantic_labels.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/board.dart';
import 'package:songsetcentral/features/groups/data/groups_area.dart';
import 'package:songsetcentral/features/setlists/data/current_setlist.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/features/songs/data/recent_songs.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/songs/follow_screen.dart';
import 'package:songsetcentral/features/songs/open_song.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The start page: the current set, the ways into the areas and the songs
/// opened last. The only page with the name of the app and bold shapes.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final recent = ref.watch(recentSongsProvider);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            const BrandMark(size: 34),
            const SizedBox(width: AppTokens.space8),
            Flexible(
              child: Text(
                l10n.homeBrand,
                semanticsLabel: l10n.appTitle,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.settingsTitle,
            icon: const Icon(LucideIcons.settings),
            onPressed: () => context.push('/home/settings'),
          ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: ListView(
            padding: const EdgeInsets.all(AppTokens.space12),
            children: [
              const _News(),
              const _CurrentSet(),
              const SizedBox(height: AppTokens.space8),
              const _Areas(),
              SectionTitle(
                l10n.homeRecent,
                trailing: TextButton.icon(
                  onPressed: () => context.go('/songs'),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(LucideIcons.chevronRight, size: 16),
                  label: Text(l10n.homeAllSongs),
                ),
              ),
              if (recent.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppTokens.space12),
                  child: Text(
                    l10n.homeRecentEmpty,
                    style: TextStyle(color: context.palette.muted),
                  ),
                ),
              for (final song in recent.take(5)) _RecentSong(song: song),
            ],
          ),
        ),
      ),
    );
  }
}

/// Groups with something new on their board.
class _News extends ConsumerWidget {
  const _News();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(groupsProvider).value ?? const <Workspace>[];
    return Column(
      children: [
        for (final g in groups)
          if (g.myRole != null) LiveBanner(groupId: g.id, group: g.name),
        for (final g in groups)
          if (g.myRole != null)
            if (ref.watch(unreadPostsProvider(g.id)) case final n when n > 0)
              StudioRow(
                icon: LucideIcons.megaphone,
                title: g.name,
                subtitle: context.l10n.boardUnread(n),
                chevron: true,
                onTap: () =>
                    context.push('/collaborate/group/${g.id}?tab=board'),
              ),
      ],
    );
  }
}

class _RecentSong extends ConsumerWidget {
  const _RecentSong({required this.song});

  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) => StudioRow(
        icon: LucideIcons.music,
        title: song.title,
        subtitle: song.artist,
        onTap: () => openSong(context, ref, song.id),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(spelled(song.songKey ?? '')),
            const SizedBox(width: AppTokens.space8),
            PlayButton(
              tooltip: context.l10n.stageMode,
              onPressed: () => context.push('/songs/${song.id}/stage'),
              size: 40,
            ),
          ],
        ),
      );
}

/// The current set on a slanted red area, with the start button.
class _CurrentSet extends ConsumerWidget {
  const _CurrentSet();

  Widget _fact(IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: AppTokens.space4),
          Flexible(child: Text(text)),
        ],
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final set = ref.watch(currentSetlistProvider);
    final songs = set == null
        ? 0
        : (ref.watch(setlistItemsProvider(set.id)).value ?? const [])
            .where((i) => i.songId != null)
            .length;
    final date = set?.gigDate;
    final day = date == null
        ? null
        : DateFormat.yMMMd(Localizations.localeOf(context).toString())
            .format(date);
    final info = set == null
        ? l10n.homeNoSet
        : [
            l10n.setlistSongCount(songs),
            ?day,
          ].join(' · ');
    final title = set?.name ?? l10n.setlistsEmptyTitle;
    return ClipPath(
      clipper: const _Slant(),
      child: Material(
        color: AppColors.primaryDark,
        child: InkWell(
          onTap: () => set == null
              ? context.go('/setlists')
              : context.push('/setlists/${set.id}'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppTokens.space16,
                AppTokens.space24, AppTokens.space16, AppTokens.space24),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    button: true,
                    label: joinSemantics([l10n.homeCurrentSet, title, info]),
                    excludeSemantics: true,
                    child: DefaultTextStyle.merge(
                      style: const TextStyle(color: Colors.white),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.homeCurrentSet),
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 26,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          const SizedBox(height: AppTokens.space4),
                          if (set == null)
                            Text(info)
                          else
                            Wrap(
                              spacing: AppTokens.space16,
                              children: [
                                _fact(LucideIcons.music,
                                    l10n.setlistSongCount(songs)),
                                if (day != null)
                                  _fact(LucideIcons.calendar, day),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (songs > 0)
                  PlayButton(
                    tooltip: l10n.setlistRun,
                    size: 56,
                    onPressed: () => context.push('/setlists/${set!.id}/run'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Slightly slanted at the top and the bottom, with rounded corners.
class _Slant extends CustomClipper<Path> {
  const _Slant();

  @override
  Path getClip(Size size) {
    const slant = 12.0;
    const r = 10.0;
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(0, slant + r)
      ..quadraticBezierTo(0, slant, r, slant)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, h - slant - r)
      ..quadraticBezierTo(w, h - slant, w - r, h - slant)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();
  }

  @override
  bool shouldReclip(_Slant oldClipper) => false;
}

class _Areas extends ConsumerWidget {
  const _Areas();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final ivory = context.palette.surfaceAlt;
    final onIvory = Theme.of(context).colorScheme.onSurface;
    final tiles = [
      _Tile(LucideIcons.music, l10n.libraryTitle, l10n.homeLibraryHint,
          '/songs', AppColors.gold, AppColors.ink),
      _Tile(LucideIcons.listMusic, l10n.setlistsTitle, l10n.homeSetsHint,
          '/setlists', ivory, onIvory),
      _Tile(LucideIcons.target, l10n.practiceTitle, l10n.homePracticeHint,
          '/practice', ivory, onIvory),
      if (ref.watch(groupsAreaProvider))
        _Tile(LucideIcons.users, l10n.navGroups, l10n.homeGroupsHint,
            '/collaborate', AppColors.primary, Colors.white)
      else
        _Tile(LucideIcons.calendarDays, l10n.groupsPlanning,
            l10n.homePlanningHint, '/collaborate', ivory, onIvory),
    ];
    return LayoutBuilder(builder: (context, box) {
      final columns = box.maxWidth >= 640 ? 4 : (largeText(context) ? 1 : 2);
      return Column(
        children: [
          for (var i = 0; i < tiles.length; i += columns)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final tile in tiles.skip(i).take(columns))
                    Expanded(child: tile),
                ],
              ),
            ),
        ],
      );
    });
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.title, this.hint, this.path, this.background,
      this.foreground);

  final IconData icon;
  final String title;
  final String hint;
  final String path;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(AppTokens.space4),
        child: Semantics(
          container: true,
          button: true,
          child: Material(
            color: background,
            borderRadius: BorderRadius.circular(AppTokens.radiusL),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.go(path),
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.space12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(icon, color: foreground),
                          const SizedBox(height: AppTokens.space8),
                          Text(
                            title,
                            style: TextStyle(
                              color: foreground,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            hint,
                            style: TextStyle(color: foreground, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Icon(LucideIcons.chevronRight,
                        color: foreground, size: 18),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
