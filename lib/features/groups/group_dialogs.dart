import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/db/app_database.dart';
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

/// Creates an invitation into [group] and shows it as QR code and link.
Future<void> inviteDialog(
  BuildContext context,
  WidgetRef ref,
  Organization organization,
  Workspace group,
) async {
  CreatedInvite? invite;
  final ok = await tryOnline(context, () async {
    invite = await ref.read(syncControllerProvider.notifier).online(
          organization.serverId!,
          (api) => api.createInvite(
            organization: organization.remoteId!,
            group: group.remoteId,
          ),
          thenSync: false,
        );
  });
  if (!ok || !context.mounted) return;
  final l10n = context.l10n;
  final url = invite!.url;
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
              Text(l10n.groupInviteBody(group.name)),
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
