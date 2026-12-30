import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/song_score.dart';
import 'package:songsetcentral/core/music/voice_match.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/songs/data/my_voice.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Asks which part is the person's own when several fit. Until it is answered,
/// all parts are shown.
class MyPartBar extends StatelessWidget {
  const MyPartBar({
    super.key,
    required this.part,
    required this.score,
    required this.onChoose,
  });

  final MyPart part;
  final SongScore score;
  final ValueChanged<Set<String>> onChoose;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space12, vertical: AppTokens.space4),
        child: Wrap(
          spacing: AppTokens.space8,
          runSpacing: AppTokens.space4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Icon(LucideIcons.mic, size: 16, color: context.palette.muted),
            Text(context.l10n.myVoiceAsk(part.wish)),
            for (final i in part.match.parts)
              ActionChip(
                label: Text(score.parts[i].name),
                onPressed: () => onChoose({score.parts[i].id}),
              ),
          ],
        ),
      );
}

/// The person's own part, or all of them; among the key and the parts.
class MyPartChoice extends StatelessWidget {
  const MyPartChoice({
    super.key,
    required this.part,
    required this.score,
    required this.visible,
    required this.onChoose,
  });

  final MyPart part;
  final SongScore score;
  final Set<String> visible;
  final ValueChanged<Set<String>> onChoose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final match = part.match;
    final own = {for (final i in match.parts) score.parts[i].id};
    final all = {for (final p in score.parts) p.id};
    final names = [for (final i in match.parts) score.parts[i].name].join(', ');
    bool shows(Set<String> ids) =>
        visible.length == ids.length && visible.containsAll(ids);
    final hint = switch (match.status) {
      VoiceStatus.exact => null,
      VoiceStatus.shared => l10n.myVoiceShared(names),
      VoiceStatus.near => l10n.myVoiceNear(part.wish, names),
      VoiceStatus.ambiguous => l10n.myVoiceAsk(part.wish),
      VoiceStatus.none => l10n.myVoiceNone(part.wish),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.myVoiceTitle,
              style: Theme.of(context).textTheme.titleSmall),
        ),
        if (hint != null)
          Text(hint,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: context.palette.muted)),
        Wrap(
          spacing: AppTokens.space8,
          runSpacing: AppTokens.space4,
          children: [
            for (final ids in match.isClear
                ? [own]
                : [for (final id in own) {id}])
              ChoiceChip(
                label: Text([
                  for (final p in score.parts)
                    if (ids.contains(p.id)) p.name,
                ].join(', ')),
                selected: shows(ids),
                onSelected: (_) => onChoose(ids),
              ),
            ChoiceChip(
              label: Text(l10n.notationAllParts),
              selected: shows(all),
              onSelected: (_) => onChoose(all),
            ),
          ],
        ),
      ],
    );
  }
}
