import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Tells the operator of the server that something should not be there:
/// [collection] songs|posts, [record] its id on the server.
Future<void> reportContent(
  BuildContext context,
  WidgetRef ref, {
  required String serverId,
  required String collection,
  required String record,
  required String title,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final server = await ref.read(serverRepositoryProvider).server(serverId);
  if (server == null || !context.mounted) return;
  final l10n = context.l10n;
  final report = await showDialog<({String reason, String comment})>(
    context: context,
    builder: (_) =>
        _ReportDialog(title: title, server: Uri.parse(server.url).authority),
  );
  if (report == null || !context.mounted) return;
  var able = true;
  try {
    await ref.read(syncControllerProvider.notifier).online(serverId,
        (api) async {
      able = (await api.info()).atLeast(contentReportsVersion);
      if (!able) return;
      await api.reportContent(
        collection: collection,
        record: record,
        reason: report.reason,
        comment: report.comment,
      );
    }, thenSync: false);
    messenger.showSnackBar(SnackBar(
        content: Text(able
            ? l10n.reportDone
            : l10n.zentraleTooOld(contentReportsVersion))));
  } on ServerException catch (e) {
    if (!context.mounted) return;
    messenger.showSnackBar(SnackBar(
        content: Text(e.problem == SyncProblem.notFound
            ? l10n.reportGone
            : problemText(context, e))));
  }
}

class _ReportDialog extends StatefulWidget {
  const _ReportDialog({required this.title, required this.server});

  final String title;
  final String server;

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  final _comment = TextEditingController();
  String _reason = 'copyright';

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.reportContent),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title,
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AppTokens.space8),
            Text(l10n.reportTo(widget.server)),
            const SizedBox(height: AppTokens.space8),
            RadioGroup<String>(
              groupValue: _reason,
              onChanged: (v) => setState(() => _reason = v!),
              child: Column(
                children: [
                  for (final (value, label) in [
                    ('copyright', l10n.reportCopyright),
                    ('personal', l10n.reportPersonal),
                    ('illegal', l10n.reportIllegal),
                    ('other', l10n.reportOther),
                  ])
                    RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      value: value,
                      title: Text(label),
                    ),
                ],
              ),
            ),
            TextField(
              controller: _comment,
              minLines: 2,
              maxLines: 6,
              maxLength: 2000,
              decoration: InputDecoration(labelText: l10n.reportComment),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.songCancel),
        ),
        FilledButton(
          onPressed: _comment.text.trim().isEmpty
              ? null
              : () => Navigator.pop(
                  context, (reason: _reason, comment: _comment.text.trim())),
          child: Text(l10n.reportSend),
        ),
      ],
    );
  }
}
