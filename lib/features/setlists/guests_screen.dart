import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/setlists/data/guest_release.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Whether the set is on a server or will be with the next sync; one of the
/// private library counts, too.
final setOnServerProvider = Provider.family<bool, String>((ref, id) =>
    ref.watch(_storedSetProvider(id)).value ?? false);

final _storedSetProvider = StreamProvider.family<bool, String>((ref, id) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.setlists)..where((t) => t.id.equals(id)))
      .watchSingleOrNull()
      .map((s) => s?.serverId != null);
});

String _untilText(BuildContext context, DateTime until) {
  final locale = Localizations.localeOf(context).toString();
  final now = DateTime.now();
  final today = DateUtils.isSameDay(until, now);
  return (today ? DateFormat.Hm(locale) : DateFormat.E(locale).add_Hm())
      .format(until);
}

/// On the page of a set: that guests can sing along at the moment.
class GuestsRow extends ConsumerWidget {
  const GuestsRow({super.key, required this.setlistId});

  final String setlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Also makes sure that the menu knows it when it is opened.
    ref.watch(setOnServerProvider(setlistId));
    final release =
        ref.watch(guestReleasesProvider.select((r) => r[setlistId]));
    if (release == null || !release.isOpen(DateTime.now())) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    void open() => context.push('/setlists/$setlistId/guests');
    return StudioRow(
      icon: LucideIcons.radio,
      selected: true,
      title: l10n.guestsOpen,
      subtitle: l10n.guestsUntil(_untilText(context, release.until)),
      onTap: open,
      trailing: OutlinedButton(onPressed: open, child: Text(l10n.guestsCode)),
    );
  }
}

/// Shows a set to guests without the app: what, for how long, and the address.
class GuestsScreen extends ConsumerStatefulWidget {
  const GuestsScreen({super.key, required this.setlistId});

  final String setlistId;

  @override
  ConsumerState<GuestsScreen> createState() => _GuestsScreenState();
}

class _GuestsScreenState extends ConsumerState<GuestsScreen> {
  GuestState? _state;
  Object? _error;
  bool _asked = false;
  bool _busy = false;

  int _hours = usualGuestHours;
  bool _chords = false;
  Set<String> _left = {};

  GuestReleases get _releases => ref.read(guestReleasesProvider.notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
  }

  Future<void> _ask() async {
    try {
      await ref.read(sharedPreferencesProvider.future);
      final mine = ref.read(guestReleasesProvider)[widget.setlistId];
      if (mounted && !_asked && mine != null) {
        setState(() {
          _chords = mine.chords;
          _left = {...mine.left};
        });
      }
      final state = await _releases.ask(widget.setlistId);
      if (mounted) {
        setState(() {
          _state = state;
          _error = null;
          _asked = true;
        });
      }
    } on ServerException catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _asked = true;
        });
      }
    }
  }

  Future<void> _run(Future<void> Function() work) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await work();
    } on ServerException catch (e) {
      if (mounted) {
        final l10n = context.l10n;
        messenger.showSnackBar(SnackBar(
          content: Text(e.has('unknown_song') || e.has('unknown_set')
              ? l10n.guestsNotSynced
              : e.has('guests_not_allowed')
                  ? l10n.guestsNotAllowed
                  : problemText(context, e)),
        ));
      }
    }
    await _ask();
    if (mounted) setState(() => _busy = false);
  }

  /// Before every release: that the person may show these songs.
  Future<bool> _mayShow() async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.guestsTitle),
          content: Text(context.l10n.guestsRights),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.songCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.guestsConfirm),
            ),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mine = ref.watch(
        guestReleasesProvider.select((r) => r[widget.setlistId]));
    final open = mine != null && mine.isOpen(DateTime.now());
    final state = _state;
    // What is shown already stays here without a connection.
    final Widget body;
    if (open) {
      body = _list([
        ..._address(mine),
        if (_error != null) _note(LucideIcons.wifiOff, l10n.guestsOffline),
        ..._choices(mine),
      ]);
    } else if (!_asked) {
      body = const LoadingState();
    } else if (_error != null) {
      body = EmptyState(
        icon: LucideIcons.wifiOff,
        title: problemText(context, _error!),
      );
    } else if (state == null || !state.known || !state.allowed) {
      body = EmptyState(
        icon: LucideIcons.lock,
        title: l10n.guestsNotAllowed,
        message: state == null
            ? l10n.guestsNoServer
            : !state.known
                ? l10n.guestsOldServer
                : state.mode == 'organizations'
                    ? l10n.guestsAskAdmin
                    : l10n.guestsAskOperator,
      );
    } else {
      body = _list([
        if (state.release case final id?) ...[
          _note(LucideIcons.radio,
              l10n.guestsElsewhere(_untilText(context, state.until!))),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton(
              onPressed: _busy
                  ? null
                  : () => _run(() => _releases.end(widget.setlistId, id)),
              child: Text(l10n.guestsEnd),
            ),
          ),
          const SizedBox(height: AppTokens.space16),
        ],
        Text(l10n.guestsIntro),
        ..._choices(null),
      ]);
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.guestsTitle)),
      body: body,
    );
  }

  Widget _list(List<Widget> children) => ListView(
        padding: AppTokens.pagePadding,
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ],
      );

  Widget _note(IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTokens.space12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: AppTokens.space8),
            Expanded(child: Text(text)),
          ],
        ),
      );

  /// The code to scan, the link, and the way to the stage.
  List<Widget> _address(GuestRelease release) {
    final l10n = context.l10n;
    return [
      Text(l10n.guestsScan, textAlign: TextAlign.center),
      const SizedBox(height: AppTokens.space12),
      Center(
        child: Semantics(
          image: true,
          label: l10n.zentraleScan,
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.all(AppTokens.space12),
            child: SizedBox.square(
              dimension: 260,
              child: QrImageView(data: release.url),
            ),
          ),
        ),
      ),
      const SizedBox(height: AppTokens.space12),
      Text(
        l10n.guestsUntil(_untilText(context, release.until)),
        textAlign: TextAlign.center,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: AppTokens.space12),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: AppTokens.space8,
        runSpacing: AppTokens.space8,
        children: [
          FilledButton.icon(
            style: goldButtonStyle,
            icon: const Icon(Icons.play_arrow, size: 22),
            label: Text(l10n.setlistRun),
            onPressed: () =>
                context.push('/setlists/${widget.setlistId}/run'),
          ),
          OutlinedButton.icon(
            icon: const Icon(LucideIcons.copy, size: 18),
            label: Text(l10n.copyLink),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await Clipboard.setData(ClipboardData(text: release.url));
              messenger.showSnackBar(
                  SnackBar(content: Text(l10n.groupInviteCopied)));
            },
          ),
          OutlinedButton.icon(
            icon: const Icon(LucideIcons.share2, size: 18),
            label: Text(l10n.attachmentShare),
            onPressed: () => SharePlus.instance
                .share(ShareParams(uri: Uri.parse(release.url))),
          ),
          OutlinedButton.icon(
            icon: const Icon(LucideIcons.x, size: 18),
            label: Text(l10n.guestsEnd),
            onPressed: _busy
                ? null
                : () =>
                    _run(() => _releases.end(widget.setlistId, release.id)),
          ),
        ],
      ),
      const SizedBox(height: AppTokens.space8),
      _note(LucideIcons.info, l10n.guestsHow),
    ];
  }

  /// Songs, chords and time; [release]: what is shown at the moment.
  List<Widget> _choices(GuestRelease? release) {
    final l10n = context.l10n;
    final songs = ref.watch(guestSongsProvider(widget.setlistId)).value;
    final chosen =
        songs?.where((s) => !_left.contains(s.item)).length ?? 0;
    final ready = !_busy && chosen > 0;
    final muted = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: context.palette.muted);
    return [
      SectionTitle(l10n.guestsTime),
      if (release != null) Text(l10n.guestsTimeFromNow, style: muted),
      WrappingChoice<int>(
        segments: [
          for (final h in guestHours)
            ButtonSegment(value: h, label: Text(l10n.guestsHours(h))),
        ],
        selected: {if (release == null) _hours},
        emptySelectionAllowed: true,
        onSelectionChanged: _busy
            ? null
            : (h) => release == null
                ? setState(() => _hours = h.single)
                : _run(() =>
                    _releases.change(widget.setlistId, hours: h.single)),
      ),
      const SizedBox(height: AppTokens.space8),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.guestsChords),
        subtitle: Text(l10n.guestsChordsHint),
        value: _chords,
        onChanged: _busy ? null : (on) => setState(() => _chords = on),
      ),
      SectionTitle(l10n.guestsSongs),
      if (songs == null)
        const LoadingState()
      else
        for (final s in songs)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(s.title),
            subtitle: s.hasText ? null : Text(l10n.guestsNoText),
            value: !_left.contains(s.item),
            onChanged: _busy
                ? null
                : (on) => setState(() => _left = on!
                    ? ({..._left}..remove(s.item))
                    : {..._left, s.item}),
          ),
      const SizedBox(height: AppTokens.space12),
      _note(LucideIcons.info, l10n.guestsRights),
      if (release == null)
        FilledButton.icon(
          icon: const Icon(LucideIcons.qrCode, size: 18),
          label: Text(l10n.guestsStart),
          onPressed: ready
              ? () async {
                  if (!await _mayShow() || !mounted) return;
                  await _run(() => _releases.release(widget.setlistId,
                      hours: _hours, chords: _chords, left: _left));
                }
              : null,
        )
      else
        FilledButton(
          onPressed: ready &&
                  (_chords != release.chords ||
                      !setEquals(_left, release.left))
              ? () => _run(() => _releases.change(widget.setlistId,
                  chords: _chords, left: _left))
              : null,
          child: Text(l10n.guestsApply),
        ),
      const SizedBox(height: AppTokens.space24),
    ];
  }
}
