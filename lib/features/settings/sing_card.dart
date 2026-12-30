import 'package:flutter/material.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/features/practice/sing_screen.dart';
import 'package:songsetcentral/features/practice/widgets/sound_sync_sheet.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Singing along: what is the same for every song.
class SingCard extends StatelessWidget {
  const SingCard({super.key});

  @override
  Widget build(BuildContext context) => GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.singTitle,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppTokens.space12),
            const SingWords(),
            const SizedBox(height: AppTokens.space8),
            const SoundSyncButton(),
          ],
        ),
      );
}
