import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/legal/legal_text.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The server that delivered the web app; it belongs to that one alone.
/// Null in the installed apps.
String? get webServerUrl => kIsWeb ? Uri.base.origin : null;

String legalTitle(BuildContext context, LegalKind kind) => switch (kind) {
      LegalKind.imprint => context.l10n.legalImprint,
      LegalKind.privacy => context.l10n.legalPrivacy,
      LegalKind.terms => context.l10n.legalTerms,
    };

/// What the operator of the server says; from an older one only addresses.
Future<ServerLegal> legalOf(ServerApi api, [ServerInfo? info]) async =>
    await api.legal() ?? ServerLegal.addresses(info ?? await api.info());

/// Everywhere above and below an operator's words: that they are theirs.
class OperatorNotice extends StatelessWidget {
  const OperatorNotice({super.key, required this.server});

  /// The address of the server.
  final String server;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(AppTokens.space12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(AppTokens.radiusL),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(LucideIcons.server,
                size: 18,
                color: Theme.of(context).colorScheme.onSecondaryContainer),
            const SizedBox(width: AppTokens.space8),
            Expanded(
              child: Text(
                context.l10n.legalOperatorNotice(Uri.parse(server).authority),
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSecondaryContainer),
              ),
            ),
          ],
        ),
      );
}

/// One text of the operator, loaded from their server.
class ServerLegalScreen extends StatelessWidget {
  const ServerLegalScreen({
    super.key,
    required this.server,
    required this.document,
    this.onAccept,
  });

  final String server;
  final LegalDocument document;

  /// Agrees to the text; true when it worked and the page may close.
  final Future<bool> Function()? onAccept;

  static Future<void> open(
    BuildContext context, {
    required String server,
    required LegalDocument document,
    Future<bool> Function()? onAccept,
  }) =>
      Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
        builder: (_) => ServerLegalScreen(
            server: server, document: document, onAccept: onAccept),
      ));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final text = document.text(locale.languageCode);
    return Scaffold(
      appBar: AppBar(title: Text(legalTitle(context, document.kind))),
      body: ListView(
        padding: AppTokens.pagePadding,
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OperatorNotice(server: server),
                  const SizedBox(height: AppTokens.space16),
                  if (text != null) ...[
                    SelectionArea(child: LegalText(text)),
                    if (document.updated case final day?)
                      Text(
                        l10n.legalUpdated(
                            DateFormat.yMMMd(locale.toString())
                                .format(day.toLocal())),
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: context.palette.muted),
                      ),
                  ] else if (document.url case final url?) ...[
                    Text(l10n.legalOutside('$url')),
                    const SizedBox(height: AppTokens.space12),
                    OutlinedButton.icon(
                      onPressed: () =>
                          launchUrl(url, mode: LaunchMode.externalApplication),
                      icon: const Icon(LucideIcons.externalLink, size: 18),
                      label: Text(l10n.legalOpenOutside),
                    ),
                  ],
                  if (onAccept case final accept?) ...[
                    const SizedBox(height: AppTokens.space24),
                    FilledButton(
                      onPressed: () async {
                        final navigator = Navigator.of(context);
                        if (await accept()) navigator.pop();
                      },
                      child: Text(l10n.termsAccept),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The ways to what the operator says, under a notice whose words they are.
class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key, required this.server, required this.legal});

  final String server;
  final ServerLegal legal;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OperatorNotice(server: server),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (final d in legal.documents)
                TextButton(
                  onPressed: () => ServerLegalScreen.open(context,
                      server: server, document: d),
                  child: Text(legalTitle(context, d.kind)),
                ),
            ],
          ),
          if (legal[LegalKind.terms] == null)
            Padding(
              padding: const EdgeInsets.all(AppTokens.space8),
              child: Text(
                context.l10n.legalNoTerms,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: context.palette.muted),
              ),
            ),
        ],
      );
}

/// What the operators of this device's servers say, by address. A server that
/// does not answer is left out.
final serverLegalProvider =
    FutureProvider.autoDispose<Map<String, ServerLegal>>((ref) async {
  final own = webServerUrl;
  final urls = own != null
      ? [own]
      : [for (final s in await ref.watch(serversProvider.future)) s.url];
  final open = ref.watch(apiFactoryProvider);
  final all = await Future.wait([
    for (final url in urls)
      () async {
        final api = await open(url);
        try {
          return await legalOf(api);
        } on ServerException {
          return null;
        } finally {
          api.close();
        }
      }(),
  ]);
  return {
    for (final (i, legal) in all.indexed)
      urls[i]: ?legal,
  };
});

/// The same in the settings, apart from what the app itself says.
class LegalLinksCard extends ConsumerWidget {
  const LegalLinksCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(serverLegalProvider).value ?? const {};
    if (all.isEmpty) return const SizedBox.shrink();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              context.l10n.legalOperator,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          for (final MapEntry(:key, :value) in all.entries) ...[
            const SizedBox(height: AppTokens.space12),
            LegalLinks(server: key, legal: value),
          ],
        ],
      ),
    );
  }
}

/// The terms of a server the person has not agreed to yet; null when there is
/// nothing to do or the server does not answer. Asked again every hour the
/// app syncs, and when the person syncs by hand.
final openTermsProvider = FutureProvider.autoDispose
    .family<LegalDocument?, String>((ref, serverId) async {
  ref.watch(serversProvider.select((servers) {
    final at = (servers.value ?? const <Server>[])
        .where((s) => s.id == serverId)
        .firstOrNull
        ?.lastSyncAt;
    return at == null ? null : (at.day, at.hour);
  }));
  final sync = ref.read(syncControllerProvider.notifier);
  try {
    return await sync.online(serverId, (api) async {
      final state = await api.termsState();
      if (state == null || state.accepted || state.version.isEmpty) return null;
      return (await api.legal())?[LegalKind.terms];
    }, thenSync: false);
  } on ServerException {
    return null;
  }
});

/// Asks to read the terms; nothing is held back until then.
class TermsRow extends ConsumerWidget {
  const TermsRow({super.key, required this.server});

  final Server server;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terms = ref.watch(openTermsProvider(server.id)).value;
    if (terms == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    void read() => ServerLegalScreen.open(
          context,
          server: server.url,
          document: terms,
          onAccept: () async {
            final ok = await tryOnline(
              context,
              () => ref.read(syncControllerProvider.notifier).online(
                    server.id,
                    (api) => api.acceptTerms(terms.version),
                    thenSync: false,
                  ),
            );
            // Also when there is a newer wording: that one is shown then.
            ref.invalidate(openTermsProvider(server.id));
            return ok;
          },
        );
    return StudioRow(
      icon: LucideIcons.scrollText,
      title: l10n.legalTerms,
      subtitle: l10n.termsNew,
      onTap: read,
      trailing: OutlinedButton(onPressed: read, child: Text(l10n.termsRead)),
    );
  }
}
