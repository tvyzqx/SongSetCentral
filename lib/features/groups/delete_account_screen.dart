import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/group_screen.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Deletes the person's account on one server: what that means, what happens
/// to the data on this device, and the password as confirmation.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key, required this.serverId});

  final String serverId;

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _password = TextEditingController();
  bool _keep = true;
  bool _busy = false;
  String? _error;
  List<String> _unsent = const [];

  /// Organizations without another admin; the server refuses until they have
  /// one or are closed.
  List<({String id, int others})> _onlyAdmin = const [];

  @override
  void initState() {
    super.initState();
    ref.read(serverRepositoryProvider).unsent(widget.serverId).then((names) {
      if (mounted) setState(() => _unsent = names);
    });
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Organization? _organization(String remoteId) => ref
      .read(organizationsProvider)
      .value
      ?.where((o) => o.serverId == widget.serverId && o.remoteId == remoteId)
      .firstOrNull;

  Future<void> _delete({bool closing = false}) async {
    final l10n = context.l10n;
    if (_password.text.isEmpty) {
      setState(() => _error = l10n.accountDeleteNeedsPassword);
      return;
    }
    if (!await confirmDialog(
      context,
      title: closing ? l10n.accountDeleteAndClose : l10n.accountDelete,
      body: closing
          ? l10n.accountDeleteCloseBody(_names)
          : l10n.accountDeleteConfirm,
    )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final sync = ref.read(syncControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await sync.deleteAccount(
        widget.serverId,
        _password.text,
        keepData: _keep,
        closeOrganizations: closing ? [for (final o in _onlyAdmin) o.id] : const [],
      );
      messenger.showSnackBar(SnackBar(content: Text(l10n.accountDeleted)));
      if (mounted) context.go('/collaborate');
    } on ServerException catch (e) {
      var blocked = const <({String id, int others})>[];
      if (e.has('last_admin')) {
        try {
          blocked = await sync.onlyAdminOf(widget.serverId);
        } on ServerException {
          // The text says what to do without the names too.
        }
      }
      if (!mounted) return;
      setState(() {
        _onlyAdmin = blocked;
        _error = e.has('last_admin')
            ? l10n.accountDeleteOnlyAdmin
            : problemText(context, e);
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String get _names => [
        for (final o in _onlyAdmin) _organization(o.id)?.name ?? '',
      ].join(', ');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final servers = ref.watch(serversProvider);
    ref.watch(organizationsProvider);
    final server =
        servers.value?.where((s) => s.id == widget.serverId).firstOrNull;
    Widget body;
    if (server == null) {
      body = servers.hasValue ? const SizedBox.shrink() : const LoadingState();
    } else if (signedOut(server)) {
      body = Padding(
        padding: AppTokens.pagePadding,
        child: Text(serverStatusText(context, server,
            running: false, waiting: 0)),
      );
    } else {
      body = Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: AppTokens.pagePadding,
            children: [
              Text(
                l10n.accountOn(Uri.parse(server.url).authority),
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              if ((server.userEmail ?? '').isNotEmpty)
                Text(server.userEmail!,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: context.palette.muted)),
              const SizedBox(height: AppTokens.space16),
              for (final (icon, text) in [
                (LucideIcons.alertTriangle, l10n.accountDeleteGone),
                (LucideIcons.users, l10n.accountDeleteStays),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.space12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, size: 20, color: context.palette.warning),
                      const SizedBox(width: AppTokens.space12),
                      Expanded(child: Text(text)),
                    ],
                  ),
                ),
              if (_unsent.isNotEmpty) ...[
                Text(l10n.accountDeleteUnsent,
                    style: TextStyle(color: theme.colorScheme.error)),
                for (final name in _unsent) Text('• $name'),
                const SizedBox(height: AppTokens.space12),
              ],
              GlassCard(
                padding: EdgeInsets.zero,
                child: SwitchListTile(
                  value: _keep,
                  onChanged: _busy ? null : (v) => setState(() => _keep = v),
                  title: Text(l10n.accountDeleteKeep),
                  subtitle: Text(_keep
                      ? l10n.accountDeleteKeepOn
                      : l10n.accountDeleteKeepOff),
                ),
              ),
              const SizedBox(height: AppTokens.space16),
              TextField(
                controller: _password,
                obscureText: true,
                enabled: !_busy,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: l10n.accountPassword,
                  helperText: l10n.accountDeletePasswordHint,
                  helperMaxLines: 4,
                ),
                // The choice below was offered for the password before.
                onChanged: (_) => setState(() {
                  _onlyAdmin = const [];
                  _error = null;
                }),
                onSubmitted: (_) => _delete(),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppTokens.space16),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(_error!,
                        style: TextStyle(color: theme.colorScheme.error)),
                  ),
                ),
              if (_onlyAdmin.isNotEmpty) ..._choices(context),
              const SizedBox(height: AppTokens.space16),
              if (_busy)
                const Center(child: CircularProgressIndicator())
              else
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                    foregroundColor: theme.colorScheme.onError,
                  ),
                  onPressed: () => _delete(closing: _onlyAdmin.isNotEmpty),
                  child: Text(_onlyAdmin.isEmpty
                      ? l10n.accountDelete
                      : l10n.accountDeleteAndClose),
                ),
              const SizedBox(height: AppTokens.space8),
              TextButton(
                onPressed: _busy ? null : () => context.pop(),
                child: Text(l10n.songCancel),
              ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountDelete)),
      body: body,
    );
  }

  /// For every organization: name somebody else, or close it with the account.
  List<Widget> _choices(BuildContext context) {
    final l10n = context.l10n;
    return [
      for (final o in _onlyAdmin)
        if (_organization(o.id) case final org?)
          Padding(
            padding: const EdgeInsets.only(top: AppTokens.space12),
            child: GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(org.name,
                      style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: AppTokens.space4),
                  Text(o.others == 0
                      ? l10n.accountDeleteAlone
                      : l10n.accountDeleteOthers(o.others)),
                  if (o.others > 0)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => context
                              .push('/collaborate/organization/${org.id}'),
                      child: Text(l10n.accountDeleteNameAdmin),
                    ),
                ],
              ),
            ),
          ),
    ];
  }
}
