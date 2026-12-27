import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/songs/data/library_merge.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/song_attachments_tab.dart'
    show fileSize;
import 'package:songsetcentral/l10n/l10n.dart';

/// What each server says about the person's private library; null = it does not
/// know them, or cannot be asked now.
final _libraryProvider =
    FutureProvider.autoDispose.family<PrivateLibrary?, String>((ref, id) async {
  try {
    return await ref
        .read(syncControllerProvider.notifier)
        .online(id, thenSync: false, (api) => api.privateLibrary());
  } on ServerException {
    return null;
  }
});

/// The private library: on which server, turning it on and off.
class LibraryCard extends ConsumerWidget {
  const LibraryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servers = ref.watch(serversProvider).value ?? const <Server>[];
    if (servers.isEmpty) {
      return GlassCard(child: Text(context.l10n.libraryNoServer));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in servers) ...[
          _ServerCard(server: s, servers: servers),
          const SizedBox(height: AppTokens.space12),
        ],
      ],
    );
  }
}

class _ServerCard extends ConsumerStatefulWidget {
  const _ServerCard({required this.server, required this.servers});

  final Server server;
  final List<Server> servers;

  @override
  ConsumerState<_ServerCard> createState() => _ServerCardState();
}

class _ServerCardState extends ConsumerState<_ServerCard> {
  bool _busy = false;

  Server get _server => widget.server;

  Future<void> _run(Future<void> Function() work) async {
    setState(() => _busy = true);
    try {
      await tryOnline(context, work);
    } finally {
      if (mounted) {
        ref.invalidate(_libraryProvider(_server.id));
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _start() => _run(() async {
        final sync = ref.read(syncControllerProvider.notifier);
        final db = ref.read(appDatabaseProvider);
        // Read first: it goes on when the page is left meanwhile.
        final songs = ref.read(songRepositoryProvider);
        final repo = ref.read(serverRepositoryProvider);
        await sync.online(_server.id, (api) => api.startPrivateLibrary());
        // What is in it is here now: ask once about songs both have.
        final twice = await songsInBoth(db, _server.id);
        if (twice.isNotEmpty) {
          if (!mounted) return;
          final join = await _askSame(context, twice);
          if (join == null) return;
          if (join) {
            if (!mounted) return;
            final name = context.l10n.librarySameVersion;
            for (final (here, there) in twice) {
              await mergeIntoLibrary(db, songs,
                  here: here, there: there, versionName: name);
            }
          }
        }
        await repo.useLibrary(_server.id, on: true);
        await sync.sync(_server.id);
      });

  Future<void> _stop() async {
    final l10n = context.l10n;
    final delete = await showDialog<bool>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.libraryOffTitle),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Text(l10n.libraryOffText),
          ),
          for (final (value, title, hint) in [
            (false, l10n.libraryOffKeep, l10n.libraryOffKeepHint),
            (true, l10n.libraryOffDelete, l10n.libraryOffDeleteHint),
          ])
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(title),
              subtitle: Text(hint),
              onTap: () => Navigator.pop(context, value),
            ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            title: Text(l10n.songCancel),
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
    if (delete == null || !mounted) return;
    await _run(() async {
      final sync = ref.read(syncControllerProvider.notifier);
      final repo = ref.read(serverRepositoryProvider);
      if (delete) {
        // First everything there comes here, then it goes there.
        final report = await sync.sync(_server.id);
        if (report == null || !report.ok) {
          throw ServerException(report?.problem ?? SyncProblem.offline);
        }
        await sync.online(_server.id, (api) => api.deletePrivateLibrary());
      } else {
        await repo.useLibrary(_server.id, on: false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final asked = ref.watch(_libraryProvider(_server.id));
    final library = asked.value;
    final other = widget.servers
        .where((s) => s.libraryHere && s.id != _server.id)
        .firstOrNull;
    final muted = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: context.palette.muted);
    final onlyHere = (ref.watch(songsStreamProvider).value ?? const <Song>[])
        .where((s) => s.serverId == null && !s.inLibrary)
        .length;
    final until = library?.until;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_server.name, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppTokens.space8),
          if (asked.isLoading && library == null)
            const LinearProgressIndicator()
          else if (library == null)
            Text(asked.isLoading ? '' : l10n.needsOnline)
          else if (until != null)
            Text(l10n.libraryUntil(DateFormat.yMMMd(
                    Localizations.localeOf(context).toString())
                .format(until)))
          else if (!library.active && !library.allowed)
            Text(l10n.libraryNotAllowed(_server.name))
          else if (other != null)
            Text(l10n.libraryElsewhere(other.name))
          else ...[
            if (_server.libraryHere)
              Text(l10n.libraryOn)
            else if (library.active)
              Text(l10n.libraryThere(onlyHere))
            else ...[
              Text(l10n.libraryWhat(_server.name)),
              const SizedBox(height: AppTokens.space8),
              Text(l10n.libraryWho),
            ],
            if (library.active)
              Text(
                  l10n.libraryUsed(
                      fileSize(library.usedBytes), fileSize(library.limitBytes)),
                  style: muted),
            const SizedBox(height: AppTokens.space12),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: [
                if (!_server.libraryHere)
                  FilledButton(
                    onPressed: _busy ? null : _start,
                    child: Text(
                        library.active ? l10n.libraryJoin : l10n.libraryStart),
                  ),
                if (library.active)
                  OutlinedButton(
                    onPressed: _busy ? null : _stop,
                    child: Text(l10n.libraryOff),
                  ),
              ],
            ),
          ],
          if (_busy) ...[
            const SizedBox(height: AppTokens.space12),
            const LinearProgressIndicator(),
          ],
        ],
      ),
    );
  }
}

/// True = merge them, false = keep both, null = cancelled.
Future<bool?> _askSame(BuildContext context, List<(Song, Song)> twice) {
  final l10n = context.l10n;
  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.librarySameTitle),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.librarySameText),
              const SizedBox(height: AppTokens.space8),
              for (final (here, _) in twice) Text('• ${here.title}'),
              const SizedBox(height: AppTokens.space12),
              Text(l10n.librarySameHint(l10n.librarySameVersion)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.songCancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.librarySameBoth),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.librarySameJoin),
        ),
      ],
    ),
  );
}
