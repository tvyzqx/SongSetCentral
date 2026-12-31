import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:songsetcentral/core/ai/ai_providers.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/features/legal/app_links.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The wording of the notice; when it changes in substance, count up, and it
/// is shown once more.
const songRightsVersion = 1;

/// Which wording the person has read, and when; only on this device.
const songRightsKey = 'song_rights_read';
const songRightsDateKey = 'song_rights_read_at';

/// Which AI service the person agreed to send photos to.
const aiServiceKey = 'ai_service_agreed';

/// Once, before the first song comes into the app: that songs have rights.
/// False when the person went back without confirming.
Future<bool> confirmSongRights(BuildContext context, WidgetRef ref) async {
  final prefs = await ref.read(sharedPreferencesProvider.future);
  if ((prefs.getInt(songRightsKey) ?? 0) >= songRightsVersion) return true;
  if (!context.mounted) return false;
  final read = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final l10n = context.l10n;
      return AlertDialog(
        title: Text(l10n.songRightsTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.songRightsIntro),
              for (final text in [
                l10n.songRights1,
                l10n.songRights2,
                l10n.songRights3,
              ])
                Padding(
                  padding: const EdgeInsets.only(top: AppTokens.space8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ExcludeSemantics(child: Text('•  ')),
                      Expanded(child: Text(text)),
                    ],
                  ),
                ),
              const SizedBox(height: AppTokens.space12),
              Text(l10n.songRightsYours),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => launchUrl(appPage(context, AppPage.terms),
                mode: LaunchMode.externalApplication),
            child: Text(l10n.rightsMore),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.dismiss),
          ),
        ],
      );
    },
  );
  if (read != true) return false;
  await prefs.setInt(songRightsKey, songRightsVersion);
  await prefs.setString(songRightsDateKey, DateTime.now().toIso8601String());
  return true;
}

/// Once for every AI service: where the photo or PDF goes.
Future<bool> confirmAiService(BuildContext context, WidgetRef ref) async {
  final endpoint = ref.read(aiConfigProvider).endpoint.trim();
  final authority = Uri.tryParse(endpoint)?.authority ?? '';
  final address = authority.isEmpty ? endpoint : authority;
  final prefs = await ref.read(sharedPreferencesProvider.future);
  if (prefs.getString(aiServiceKey) == address) return true;
  if (!context.mounted) return false;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.l10n.aiServiceTitle),
      content: Text(context.l10n.aiServiceBody(address)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.l10n.songCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(context.l10n.aiServiceSend),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  await prefs.setString(aiServiceKey, address);
  return true;
}
