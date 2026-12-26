import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/full_backup.dart';
import 'package:songsetcentral/features/groups/group_screen.dart'
    show confirmDialog;
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// What is in a backup and what of it is missing here; then adds that, or
/// replaces everything when the person wants it.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key, required this.file});

  final PickedFile file;

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  OpenBackup? _backup;
  BackupResult? _preview;
  String? _problem;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _read());
  }

  Future<void> _read() async {
    final l10n = context.l10n;
    final service = ref.read(fullBackupProvider);
    // The page first; reading a large file takes a moment.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    try {
      final backup = service.open(widget.file.bytes);
      if (!service.isCompatible(backup)) {
        if (mounted) setState(() => _problem = l10n.backupNewer);
        return;
      }
      final preview = await service.preview(backup);
      if (mounted) {
        setState(() {
          _backup = backup;
          _preview = preview;
        });
      }
    } catch (e, st) {
      talker.handle(e, st, 'Reading a backup');
      if (mounted) setState(() => _problem = l10n.backupInvalid);
    }
  }

  Future<void> _run(
      Future<BackupResult> Function(FullBackup service) what) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final done = await what(ref.read(fullBackupProvider));
      messenger.showSnackBar(
          SnackBar(content: Text(l10n.backupDone(done.total))));
      if (mounted) Navigator.of(context).pop();
    } catch (e, st) {
      talker.handle(e, st, 'Restoring a backup');
      messenger.showSnackBar(SnackBar(content: Text(l10n.backupInvalid)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String? _name(AppLocalizations l10n, String table) => switch (table) {
        'songs' => l10n.navSongs,
        'song_versions' => l10n.backupVersions,
        'song_attachments' => l10n.backupFiles,
        'setlists' => l10n.setlistsTitle,
        'events' => l10n.eventsTitle,
        'rehearsals' => l10n.rehearsalsTitle,
        'availability_polls' => l10n.pollsTitle,
        'ink_layers' => l10n.backupMarks,
        'practice_sessions' => l10n.backupPractice,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final backup = _backup;
    final preview = _preview;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.backupTitle)),
      body: _problem != null
          ? EmptyState(icon: LucideIcons.fileX, title: _problem!)
          : backup == null || preview == null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: AppTokens.space12),
                      Text(l10n.backupReading),
                    ],
                  ),
                )
              : _page(backup, preview),
    );
  }

  Widget _page(OpenBackup backup, BackupResult preview) {
    final l10n = context.l10n;
    final muted = TextStyle(color: context.palette.muted);
    final tables = backup.data.tables.keys;
    var otherNew = 0, otherThere = 0;
    for (final t in tables) {
      if (_name(l10n, t) != null) continue;
      otherNew += preview.added[t] ?? 0;
      otherThere += preview.there[t] ?? 0;
    }
    final at = backup.at;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppTokens.space24),
      children: [
        if (at != null)
          SectionTitle(l10n.backupFrom(
              DateFormat.yMMMMd(Localizations.localeOf(context).toString())
                  .add_Hm()
                  .format(at))),
        for (final t in const [
          'songs', 'song_versions', 'song_attachments', 'setlists', 'events', //
          'rehearsals', 'availability_polls', 'ink_layers',
          'practice_sessions', //
        ])
          if ((preview.added[t] ?? 0) + (preview.there[t] ?? 0) > 0)
            StudioRow(
              title: _name(l10n, t)!,
              subtitle: l10n.backupLine(
                  preview.added[t] ?? 0, preview.there[t] ?? 0),
            ),
        if (otherNew + otherThere > 0)
          StudioRow(
            title: l10n.backupOther,
            subtitle: l10n.backupLine(otherNew, otherThere),
          ),
        Padding(
          padding: const EdgeInsets.all(AppTokens.space12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_busy) const LinearProgressIndicator(),
              Text(
                  preview.total == 0 && preview.files == 0
                      ? l10n.backupNothingNew
                      : l10n.backupAddHint,
                  style: muted),
              if ((backup.data.tables['servers'] ?? const []).isNotEmpty)
                Text(l10n.backupSignIn, style: muted),
              const SizedBox(height: AppTokens.space12),
              FilledButton.icon(
                onPressed: _busy || preview.total == 0 && preview.files == 0
                    ? null
                    : () => _run((s) => s.add(backup)),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(l10n.backupAdd),
              ),
              const SizedBox(height: AppTokens.space24),
              Text(l10n.backupReplaceHint, style: muted),
              const SizedBox(height: AppTokens.space8),
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () async {
                        if (await confirmDialog(context,
                            title: l10n.backupReplace,
                            body: l10n.settingsFullRestoreConfirmBody)) {
                          await _run((s) => s.replace(backup));
                        }
                      },
                icon: const Icon(LucideIcons.alertTriangle, size: 18),
                label: Text(l10n.backupReplace),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
