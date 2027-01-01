import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/l10n/l10n.dart';

// The shared parts of the "Studio" design; see docs/DESIGN.md.

/// From this width on the areas are at the side instead of at the bottom.
const double kRailBreakpoint = 720;

/// From this width on a reader has room for a panel beside the music.
const double kPanelBreakpoint = 900;

/// Header of one of the main areas. Back leads to Home from all of them.
AppBar areaHeader(
  BuildContext context,
  String title, {
  Widget? titleWidget,
  List<Widget> actions = const [],
}) =>
    AppBar(
      automaticallyImplyLeading: false,
      leading: IconButton(
        tooltip: context.l10n.a11yBackHome,
        icon: const Icon(Icons.arrow_back),
        onPressed: () => context.go('/home'),
      ),
      title: titleWidget ?? Text(title),
      actions: actions,
    );

/// Text buttons on the red header.
final ButtonStyle headerButtonStyle =
    TextButton.styleFrom(foregroundColor: Colors.white);

/// The word of a [headerButtonStyle] button: smaller rather than over the edge,
/// with large letters or in a language with long words.
class HeaderLabel extends StatelessWidget {
  const HeaderLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        // The way back and the padding of the button.
        constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width - 128),
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(text)),
      );
}

/// Scrolls instead of taking more than [part] of the screen's height: for what
/// stands above or below notes that need the room.
class AtMost extends StatelessWidget {
  const AtMost(this.part, {super.key, required this.child});

  final double part;
  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * part),
        child: SingleChildScrollView(child: child),
      );
}

/// Gold: starting and continuing, nothing else.
final ButtonStyle goldButtonStyle = FilledButton.styleFrom(
  backgroundColor: AppColors.gold,
  foregroundColor: AppColors.ink,
);

/// The round gold play button.
class PlayButton extends StatelessWidget {
  const PlayButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    this.icon = Icons.play_arrow,
    this.size = 48,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => IconButton.filled(
        tooltip: tooltip,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.ink,
          fixedSize: Size.square(size),
        ),
        icon: Icon(icon, size: size * 0.6),
        onPressed: onPressed,
      );
}

/// The logo of the app; always on its paper, see [BrandTile].
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SvgPicture.asset(
          'assets/images/brand_mark.svg',
          width: size,
          height: size,
        ),
      );
}

/// The logo on its paper, like the icon of the app: half of it is red and would
/// be lost on the red header.
class BrandTile extends StatelessWidget {
  const BrandTile({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.brand,
          borderRadius: BorderRadius.circular(size * 0.22),
        ),
        child: BrandMark(size: size * 0.9),
      );
}

/// A note on a soft gold tile, for songs in details and in groups.
class SongTile extends StatelessWidget {
  const SongTile({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppTokens.radiusM),
      ),
      child: Icon(LucideIcons.music,
          size: size * 0.5, color: scheme.onSecondaryContainer),
    );
  }
}

/// Whether the text is so large that a row has to break into lines.
bool largeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 13;

/// A line of a list with a fine rule below; it grows with the text.
class StudioRow extends StatelessWidget {
  const StudioRow({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleIcon,
    this.icon,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.chevron = false,
  });

  final String title;
  final String? subtitle;
  final IconData? subtitleIcon;
  final IconData? icon;

  /// Instead of [icon].
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final large = largeText(context);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: large ? 3 : 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyLarge
              ?.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        if (subtitle?.isNotEmpty ?? false)
          Row(
            children: [
              if (subtitleIcon != null) ...[
                Icon(subtitleIcon, size: 13, color: context.palette.muted),
                const SizedBox(width: AppTokens.space4),
              ],
              Expanded(
                child: Text(
                  subtitle!,
                  maxLines: large ? 4 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: context.palette.muted),
                ),
              ),
            ],
          ),
      ],
    );
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space12,
          vertical: AppTokens.space4,
        ),
        // The width of the row, not of the screen: it may stand in a column.
        child: LayoutBuilder(
          builder: (context, box) => Row(children: [
            if (leading != null || icon != null) ...[
              leading ?? Icon(icon, size: 22),
              const SizedBox(width: AppTokens.space12),
            ],
            Expanded(
              child: large && trailing != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [text, trailing!],
                    )
                  : text,
            ),
            if (!large && trailing != null) ...[
              const SizedBox(width: AppTokens.space8),
              // The title keeps some room, however long the words beside it.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth * 0.6),
                child: trailing!,
              ),
            ],
            if (chevron) const Icon(LucideIcons.chevronRight, size: 18),
          ]),
        ),
      ),
    );
    return Material(
      type: selected ? MaterialType.canvas : MaterialType.transparency,
      color: selected ? theme.colorScheme.secondaryContainer : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // One button with the texts inside; buttons in the row keep their
          // own.
          Semantics(
            container: true,
            button: onTap != null,
            selected: selected ? true : null,
            child: InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              onSecondaryTap: onLongPress,
              child: content,
            ),
          ),
          const Divider(height: 1),
        ],
      ),
    );
  }
}

/// A heading within a page.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.icon, this.trailing});

  final String text;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
            AppTokens.space12, AppTokens.space16, 0, AppTokens.space4),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: context.palette.muted),
              const SizedBox(width: AppTokens.space8),
            ],
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  text,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      );
}

/// Tabs within a page; those of the header are styled by the theme.
class StudioTabBar extends StatelessWidget {
  const StudioTabBar({super.key, required this.labels});

  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final scroll = labels.length > 2;
    return TabBar(
      isScrollable: scroll,
      tabAlignment: scroll ? TabAlignment.start : null,
      labelColor: scheme.primary,
      unselectedLabelColor: scheme.onSurface,
      indicatorColor: scheme.primary,
      dividerColor: scheme.outlineVariant,
      labelStyle: Theme.of(context)
          .textTheme
          .titleSmall
          ?.copyWith(fontWeight: FontWeight.w800),
      tabs: [for (final l in labels) Tab(text: l)],
    );
  }
}

/// What a song is available as.
enum SongFormat {
  musicXml('XML', 'MusicXML'),
  chordPro('CP', 'ChordPro'),
  pdf('PDF', 'PDF');

  const SongFormat(this.short, this.label);

  final String short;
  final String label;
}

class FormatChip extends StatelessWidget {
  const FormatChip(this.format, {super.key});

  final SongFormat format;

  @override
  Widget build(BuildContext context) => Semantics(
        label: format.label,
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: context.palette.surfaceAlt,
            borderRadius: BorderRadius.circular(AppTokens.radiusS),
          ),
          child: Text(
            format.short,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(fontWeight: FontWeight.w800, fontSize: 10),
          ),
        ),
      );
}

/// The star of a favorite.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.value,
    required this.onPressed,
    this.tooltip,
  });

  final bool value;
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip ?? context.l10n.a11yToggleFavorite,
        isSelected: value,
        onPressed: onPressed,
        // Filled, not only another colour; gold needs the darker outline on
        // paper.
        icon: const Icon(Icons.star_border),
        selectedIcon: const Icon(Icons.star, color: AppColors.gold),
      );
}

/// An entry of a menu: icon and text.
PopupMenuItem<T> menuItem<T>(T value, IconData icon, String label) =>
    PopupMenuItem(
      value: value,
      child: Row(
        children: [
          // A menu opened from the app bar would take over its white icons.
          Builder(
            builder: (context) => Icon(icon,
                size: 18, color: Theme.of(context).colorScheme.onSurface),
          ),
          const SizedBox(width: AppTokens.space12),
          Flexible(child: Text(label)),
        ],
      ),
    );
