import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/features/legal/app_links.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Privacy, legal notice, notes on use and help of the app itself; always
/// there, whether a server is connected or not.
class AppLegalCard extends StatelessWidget {
  const AppLegalCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Semantics(
              header: true,
              child: Text(l10n.appLegalTitle,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ),
          ),
          for (final (title, page) in [
            (l10n.appLegalPrivacy, AppPage.privacy),
            (l10n.legalImprint, AppPage.imprint),
            (l10n.appLegalTerms, AppPage.terms),
            (l10n.appLegalSupport, AppPage.support),
          ])
            Semantics(
              link: true,
              child: ListTile(
                title: Text(title),
                trailing: const Icon(LucideIcons.externalLink, size: 18),
                onTap: () => launchUrl(appPage(context, page),
                    mode: LaunchMode.externalApplication),
              ),
            ),
        ],
      ),
    );
  }
}
