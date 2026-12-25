import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The server that delivered the web app; it belongs to that one alone.
/// Null in the installed apps.
String? get webServerUrl => kIsWeb ? Uri.base.origin : null;

/// Legal notice and privacy policy of the server's operator; nothing when the
/// server names none.
class LegalLinks extends StatelessWidget {
  const LegalLinks(this.info, {super.key});

  final ServerInfo info;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final links = [
      (l10n.legalImprint, info.imprint),
      (l10n.legalPrivacy, info.privacy),
    ];
    if (links.every((l) => l.$2 == null)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppTokens.space8),
      child: Wrap(
        alignment: WrapAlignment.center,
        children: [
          for (final (label, uri) in links)
            if (uri != null)
              Semantics(
                link: true,
                child: TextButton(
                  onPressed: () =>
                      launchUrl(uri, mode: LaunchMode.externalApplication),
                  child: Text(label),
                ),
              ),
        ],
      ),
    );
  }
}

/// The servers of this device that name such pages, by address. A server that
/// does not answer is left out.
final legalInfoProvider =
    FutureProvider.autoDispose<Map<String, ServerInfo>>((ref) async {
  final own = webServerUrl;
  final urls = own != null
      ? [own]
      : [for (final s in await ref.watch(serversProvider.future)) s.url];
  final open = ref.watch(apiFactoryProvider);
  final infos = await Future.wait([
    for (final url in urls)
      () async {
        final api = await open(url);
        try {
          return await api.info();
        } on ServerException {
          return null;
        } finally {
          api.close();
        }
      }(),
  ]);
  return {
    for (final (i, info) in infos.indexed)
      if (info != null && (info.imprint != null || info.privacy != null))
        urls[i]: info,
  };
});

/// The same links in the settings, for every connected server.
class LegalLinksCard extends ConsumerWidget {
  const LegalLinksCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final infos = ref.watch(legalInfoProvider).value ?? const {};
    if (infos.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppTokens.space16),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final MapEntry(:key, :value) in infos.entries) ...[
              Text(
                Uri.parse(key).authority,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: context.palette.muted),
              ),
              LegalLinks(value),
            ],
          ],
        ),
      ),
    );
  }
}
