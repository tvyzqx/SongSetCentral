import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:songsetcentral/core/calendar/ics.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/record_mapping.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/events/data/event_calendar_export.dart';
import 'package:songsetcentral/features/events/data/events_repository.dart';
import 'package:songsetcentral/features/events/event_detail_screen.dart'
    show buildEventDescription;
import 'package:songsetcentral/features/groups/group_screen.dart'
    show confirmDialog;
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/rehearsals/data/rehearsal_repository.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Dates and rehearsals in the person's own calendar: as a secret address it
/// subscribes to, or once as a file.
class CalendarLinkScreen extends ConsumerWidget {
  const CalendarLinkScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final servers = [
      for (final s in ref.watch(serversProvider).value ?? const <Server>[])
        if (!signedOut(s)) s,
    ];
    final events = ref.watch(eventsStreamProvider).value ?? const <Event>[];
    final rehearsals = [
      for (final r
          in ref.watch(rehearsalsStreamProvider).value ?? const <Rehearsal>[])
        if (r.startsAt != null) r,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.calendarSubscribe)),
      body: ListView(
        padding: AppTokens.pagePadding,
        children: [
          Text(l10n.calendarSubscribeBody),
          const SizedBox(height: AppTokens.space8),
          Text(
            l10n.calendarSecret,
            style: TextStyle(color: context.palette.muted),
          ),
          const SizedBox(height: AppTokens.space16),
          if (servers.isEmpty) Text(l10n.calendarNoServer),
          for (final s in servers)
            Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.space16),
              child: _LinkCard(server: s),
            ),
          if (events.isNotEmpty || rehearsals.isNotEmpty) ...[
            Text(l10n.calendarExportHint),
            const SizedBox(height: AppTokens.space8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: () => shareIcsCalendar(
                  [
                    for (final e in events)
                      eventToIcsEvent(e,
                          description: buildEventDescription(l10n, e)),
                    for (final r in rehearsals)
                      IcsEvent(
                        uid: '${r.id}@songsetcentral',
                        summary: r.title,
                        start: r.startsAt!,
                        end: r.startsAt!.add(const Duration(hours: 2)),
                        description: joinDescriptionLines([
                          (l10n.rehearsalAgendaLabel, r.agenda),
                          (l10n.rehearsalGoalsLabel, r.goals),
                        ]),
                      ),
                  ],
                  filename: 'songsetcentral-calendar',
                  subject: l10n.eventsTitle,
                ),
                icon: const Icon(LucideIcons.fileDown, size: 18),
                label: Text(l10n.eventsExportAll),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LinkCard extends ConsumerStatefulWidget {
  const _LinkCard({required this.server});

  final Server server;

  @override
  ConsumerState<_LinkCard> createState() => _LinkCardState();
}

class _LinkCardState extends ConsumerState<_LinkCard> {
  static const _path = '/api/ssc/calendar-link';
  Record? _state;
  Object? _error;
  String? _url;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _call('GET'));
  }

  Future<Record?> _call(String method, [Record? body]) async {
    if (!mounted) return null;
    setState(() => _busy = true);
    try {
      final sync = ref.read(syncControllerProvider.notifier);
      final r = await sync.online(widget.server.id,
          (api) => api.call(method, _path, body), thenSync: false);
      if (mounted) {
        setState(() {
          _error = null;
          _state = method == 'POST' ? {'active': true, 'created': ''} : r;
        });
      }
      return r;
    } catch (e) {
      if (mounted) setState(() => _error = e);
      return null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() async {
    final r = await _call(
        'POST', {'lang': Localizations.localeOf(context).languageCode});
    if (r?['url'] case final String url when mounted) {
      setState(() => _url = url);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final active = _state?['active'] == true;
    final since = parseServerDate(_state?['created']);
    final url = _url;
    final old = _error is ServerException &&
        (_error! as ServerException).problem == SyncProblem.notFound;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.server.name,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: AppTokens.space8),
          if (_error != null)
            Text(old ? l10n.groupNeedsUpdate : problemText(context, _error!))
          else if (_state == null)
            const LinearProgressIndicator()
          else if (url != null) ...[
            Text(l10n.calendarLinkOnce),
            const SizedBox(height: AppTokens.space8),
            SelectableText(url),
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: [
                FilledButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: url));
                    messenger.showSnackBar(
                        SnackBar(content: Text(l10n.groupInviteCopied)));
                  },
                  icon: const Icon(LucideIcons.copy, size: 18),
                  label: Text(l10n.copyLink),
                ),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(
                    Uri.parse(url).replace(scheme: 'webcal'),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(LucideIcons.calendarPlus, size: 18),
                  label: Text(l10n.calendarLinkOpen),
                ),
              ],
            ),
          ] else
            Text(!active
                ? l10n.calendarLinkNone
                : l10n.calendarLinkActive(since == null
                    ? '–'
                    : DateFormat.yMMMd(
                            Localizations.localeOf(context).toString())
                        .format(since))),
          if (_state != null && _error == null)
            Wrap(
              spacing: AppTokens.space8,
              children: [
                TextButton(
                  onPressed: _busy ? null : _create,
                  child: Text(active
                      ? l10n.calendarLinkReplace
                      : l10n.calendarLinkCreate),
                ),
                if (active)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () async {
                            if (!await confirmDialog(context,
                                title: l10n.calendarLinkRevoke, body: '')) {
                              return;
                            }
                            if (await _call('DELETE') == null) return;
                            setState(() => _url = null);
                            messenger.showSnackBar(SnackBar(
                                content: Text(l10n.calendarLinkRevoked)));
                          },
                    child: Text(l10n.calendarLinkRevoke),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
