import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/group_rules.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// "May you share this?", where a song is given to [groups] and one of them
/// wants to be asked. Nothing to tap away.
class ShareNotice extends StatelessWidget {
  const ShareNotice(this.groups, {super.key});

  final Iterable<Workspace> groups;

  @override
  Widget build(BuildContext context) => groups.any(asksRights)
      ? Padding(
          padding: const EdgeInsets.only(top: AppTokens.space12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(LucideIcons.info, size: 18),
              const SizedBox(width: AppTokens.space8),
              Expanded(child: Text(context.l10n.shareNotice)),
            ],
          ),
        )
      : const SizedBox.shrink();
}
