import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/legal_links.dart'
    show webServerUrl;
import 'package:songsetcentral/features/groups/data/group_rules.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/songs/data/version_rights.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Asks for one line of text; null when cancelled or empty.
Future<String?> textDialog(
  BuildContext context, {
  required String title,
  String? label,
  String? initial,
  String? hint,
}) async {
  final controller = TextEditingController(text: initial);
  final result = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(labelText: label ?? title),
            onSubmitted: (v) => Navigator.pop(context, v),
          ),
          if (hint != null) ...[
            const SizedBox(height: AppTokens.space12),
            Text(hint, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.songCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: Text(context.l10n.songSave),
        ),
      ],
    ),
  );
  final text = result?.trim() ?? '';
  return text.isEmpty ? null : text;
}

/// Opens the page for whoever runs [server] in the browser; it asks for its
/// own sign-in.
Future<void> openOperatorPage(Server server) => launchUrl(
    Uri.parse('${(webServerUrl ?? server.url).replaceFirst(RegExp(r'/+$'), '')}'
        '/operator'),
    mode: LaunchMode.externalApplication);

/// Opens the account page of [server] in the browser: own data as a file,
/// signing out everywhere, invitations and the log.
Future<void> openAccountPage(
    BuildContext context, WidgetRef ref, Server server) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  // The web app comes from the same version, and a browser only opens a page
  // right after the tap.
  if (webServerUrl case final own?) {
    await launchUrl(Uri.parse('$own/account'));
    return;
  }
  Uri? page;
  final ok = await tryOnline(context, () async {
    page = await ref.read(syncControllerProvider.notifier).online(
          server.id,
          (api) async => (await api.info()).atLeast(accountPageVersion)
              ? Uri.parse('${api.url.replaceFirst(RegExp(r'/+$'), '')}/account')
              : null,
          thenSync: false,
        );
  });
  if (!ok) return;
  if (page == null) {
    messenger.showSnackBar(SnackBar(
        content: Text(l10n.zentraleTooOld(accountPageVersion))));
    return;
  }
  await launchUrl(page!, mode: LaunchMode.externalApplication);
}

Future<void> createOrganizationDialog(
    BuildContext context, WidgetRef ref, Server server) async {
  final l10n = context.l10n;
  final name = await textDialog(
    context,
    title: l10n.organizationCreate,
    label: l10n.organizationName,
    hint: l10n.organizationRights,
  );
  if (name == null || !context.mounted) return;
  await tryOnline(
    context,
    () => ref.read(syncControllerProvider.notifier).online(
          server.id,
          (api) => api.create('organizations', {'name': name}),
        ),
  );
}

/// Name, kind and the edit policy of new versions, suggested by the kind.
Future<void> createGroupDialog(
  BuildContext context,
  WidgetRef ref,
  Organization organization, {
  Workspace? group,
}) async {
  final l10n = context.l10n;
  final name = TextEditingController(text: group?.name);
  var kind = group?.kind ?? 'band';
  String? policy = group?.versionPolicy;
  // An older server knows neither of the two and would forget the choice.
  final rules = organization.privateLibraries != null;
  var copies = group?.leaveCopies ?? '';
  var notice = group?.shareNotice ?? '';
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final effective =
            policy ?? (kind == 'band' ? policyAll : policyLeaders);
        return AlertDialog(
          title: Text(group == null ? l10n.groupCreate : l10n.groupSettings),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: name,
                  autofocus: group == null,
                  decoration: InputDecoration(labelText: l10n.groupName),
                ),
                const SizedBox(height: AppTokens.space16),
                DropdownButtonFormField<String>(
                  initialValue: kind,
                  decoration: InputDecoration(labelText: l10n.groupKind),
                  items: [
                    for (final k in groupKinds)
                      DropdownMenuItem(
                          value: k, child: Text(groupKindName(context, k))),
                  ],
                  onChanged: (k) => setState(() => kind = k!),
                ),
                const SizedBox(height: AppTokens.space16),
                Text(l10n.groupVersionPolicy),
                const SizedBox(height: AppTokens.space8),
                WrappingChoice<String>(
                  segments: [
                    ButtonSegment(
                        value: policyLeaders,
                        label: Text(l10n.versionPolicyLeaders)),
                    ButtonSegment(
                        value: policyAll, label: Text(l10n.versionPolicyAll)),
                  ],
                  selected: {effective},
                  onSelectionChanged: (s) => setState(() => policy = s.first),
                ),
                if (rules) ...[
                  _RuleChoice(
                    title: l10n.groupLeaveCopies,
                    hint: switch (copiesRule(organization)) {
                      true => l10n.copiesRuleYes,
                      false => l10n.copiesRuleNo,
                      _ => l10n.groupLeaveCopiesHint,
                    },
                    enabled: copiesRule(organization) == null,
                    value: copies,
                    usual: kind == 'band',
                    onChanged: (v) => setState(() => copies = v),
                  ),
                  _RuleChoice(
                    title: l10n.groupShareNotice,
                    hint: l10n.groupShareNoticeHint,
                    value: notice,
                    usual: true,
                    onChanged: (v) => setState(() => notice = v),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.songCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.songSave),
            ),
          ],
        );
      },
    ),
  );
  final text = name.text.trim();
  if (ok != true || text.isEmpty || !context.mounted) return;
  final body = {
    'name': text,
    'kind': kind,
    'version_policy':
        policy ?? (kind == 'band' ? policyAll : policyLeaders),
    if (rules) ...{'leave_copies': copies, 'share_notice': notice},
  };
  await tryOnline(
    context,
    () => ref.read(syncControllerProvider.notifier).online(
          organization.serverId!,
          (api) => group == null
              ? api.create('bands',
                  {...body, 'organization': organization.remoteId})
              : api.update('bands', group.remoteId!, body),
        ),
  );
}

/// Yes, no, or what is usual for this kind of group ('').
class _RuleChoice extends StatelessWidget {
  const _RuleChoice({
    required this.title,
    required this.hint,
    required this.value,
    required this.usual,
    required this.onChanged,
    this.enabled = true,
  });

  final bool enabled;
  final String title;
  final String hint;
  final String value;
  final bool usual;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppTokens.space16),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: title,
            helperText: hint,
            helperMaxLines: 6,
          ),
          items: [
            DropdownMenuItem(
              value: '',
              child: Text(l10n.ruleByKind(usual ? l10n.ruleYes : l10n.ruleNo)),
            ),
            DropdownMenuItem(value: 'yes', child: Text(l10n.ruleYes)),
            DropdownMenuItem(value: 'no', child: Text(l10n.ruleNo)),
          ],
          onChanged: enabled ? (v) => onChanged(v!) : null,
        ),
      ],
    );
  }
}

/// How long an invitation is valid and for how many people; null = cancelled.
Future<({int days, int? maxUses})?> _inviteLimits(BuildContext context) {
  final uses = TextEditingController();
  var days = 7;
  String? wrong;
  return showDialog<({int days, int? maxUses})>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final l10n = context.l10n;
        void create() {
          final text = uses.text.trim();
          final n = int.tryParse(text);
          if (text.isNotEmpty && (n == null || n < 1 || n > 1000)) {
            setState(() => wrong = l10n.inviteUsesInvalid);
            return;
          }
          Navigator.pop(context, (days: days, maxUses: n));
        }

        return AlertDialog(
          title: Text(l10n.groupInvite),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.inviteDays),
                const SizedBox(height: AppTokens.space8),
                Wrap(
                  spacing: AppTokens.space8,
                  runSpacing: AppTokens.space4,
                  children: [
                    for (final d in const [1, 7, 30, 90])
                      ChoiceChip(
                        label: Text(l10n.inviteDaysCount(d)),
                        selected: days == d,
                        onSelected: (_) => setState(() => days = d),
                      ),
                  ],
                ),
                const SizedBox(height: AppTokens.space16),
                TextField(
                  controller: uses,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.inviteUses,
                    helperText: l10n.inviteUsesHint,
                    helperMaxLines: 3,
                    errorText: wrong,
                    errorMaxLines: 3,
                  ),
                  onSubmitted: (_) => create(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.songCancel),
            ),
            FilledButton(onPressed: create, child: Text(l10n.inviteCreate)),
          ],
        );
      },
    ),
  );
}

/// Creates an invitation into [group] and shows it as QR code and link.
/// Servers before [accountPageVersion] do not know limits, so nobody is asked.
Future<void> inviteDialog(
  BuildContext context,
  WidgetRef ref,
  Organization organization,
  Workspace? group,
) async {
  final sync = ref.read(syncControllerProvider.notifier);
  var limited = false;
  if (!await tryOnline(context, () async {
        limited = await sync.online(
          organization.serverId!,
          (api) async => (await api.info()).atLeast(accountPageVersion),
          thenSync: false,
        );
      }) ||
      !context.mounted) {
    return;
  }
  final limits = limited ? await _inviteLimits(context) : null;
  if (limited && limits == null || !context.mounted) return;
  CreatedInvite? invite;
  final ok = await tryOnline(context, () async {
    invite = await sync.online(
          organization.serverId!,
          (api) => api.createInvite(
            organization: organization.remoteId!,
            group: group?.remoteId,
            days: limits?.days,
            maxUses: limits?.maxUses,
          ),
          thenSync: false,
        );
  });
  if (!ok || !context.mounted) return;
  await showInvite(
    context,
    name: group?.name ?? organization.name,
    url: invite!.url,
    until: invite!.expires,
    maxUses: limits?.maxUses,
  );
}

/// The link of an invitation, as text and as a QR code.
Future<void> showInvite(
  BuildContext context, {
  required String name,
  required String url,
  DateTime? until,
  int? maxUses,
}) async {
  final l10n = context.l10n;
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.groupInvite),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.groupInviteBody(name)),
              if (until != null)
                Text(
                  [
                    l10n.inviteUntil(MaterialLocalizations.of(context)
                        .formatMediumDate(until.toLocal())),
                    if (maxUses case final n?) l10n.inviteForPeople(n),
                  ].join(' · '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              const SizedBox(height: AppTokens.space16),
              Semantics(
                image: true,
                label: l10n.zentraleScan,
                child: Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(AppTokens.space12),
                  child: SizedBox.square(
                    dimension: 220,
                    child: QrImageView(data: url),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.space12),
              SelectableText(url, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.close),
        ),
        TextButton.icon(
          icon: const Icon(LucideIcons.copy, size: 18),
          label: Text(l10n.copyLink),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: url));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.groupInviteCopied)));
            }
          },
        ),
        FilledButton.icon(
          icon: const Icon(LucideIcons.share2, size: 18),
          label: Text(l10n.attachmentShare),
          onPressed: () =>
              SharePlus.instance.share(ShareParams(uri: Uri.parse(url))),
        ),
      ],
    ),
  );
}
