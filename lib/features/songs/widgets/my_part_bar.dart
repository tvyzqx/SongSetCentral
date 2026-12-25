import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/voice_match.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/songs/data/my_voice.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Says which part was opened as "my voice" and how sure that is, or asks when
/// several fit. Nothing is ever narrowed down without this line.
class MyPartBar extends StatelessWidget {
  const MyPartBar({
    super.key,
    required this.part,
    required this.score,
    required this.active,
    required this.onChoose,
    required this.onShowAll,
  });

  final MyPart part;
  final SongScore score;

  /// Whether the view shows the own part (the person has not chosen others).
  final bool active;
  final ValueChanged<Set<String>> onChoose;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final match = part.match;
    final names = [for (final i in match.parts) score.parts[i].name].join(', ');
    final text = switch (match.status) {
      VoiceStatus.exact => l10n.myVoiceShown(names),
      VoiceStatus.shared => l10n.myVoiceShared(names),
      VoiceStatus.near => l10n.myVoiceNear(part.wish, names),
      VoiceStatus.ambiguous => l10n.myVoiceAsk(part.wish),
      VoiceStatus.none => l10n.myVoiceNone(part.wish),
    };
    // A clear part the person left on purpose needs no reminder.
    if (!active && match.status != VoiceStatus.ambiguous) {
      if (!match.isClear) return const SizedBox.shrink();
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: () =>
              onChoose({for (final i in match.parts) score.parts[i].id}),
          icon: const Icon(LucideIcons.mic, size: 16),
          label: Text(l10n.myVoiceTitle),
        ),
      );
    }
    if (!active) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space12, vertical: AppTokens.space4),
      child: Wrap(
        spacing: AppTokens.space8,
        runSpacing: AppTokens.space4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(LucideIcons.mic, size: 16, color: context.palette.muted),
          Text(text),
          if (match.status == VoiceStatus.ambiguous)
            for (final i in match.parts)
              ActionChip(
                label: Text(score.parts[i].name),
                onPressed: () => onChoose({score.parts[i].id}),
              ),
          if (match.isClear)
            TextButton(
                onPressed: onShowAll, child: Text(l10n.notationAllParts)),
        ],
      ),
    );
  }
}
