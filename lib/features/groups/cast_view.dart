import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/unsaved_guard.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/cast.dart';
import 'package:songsetcentral/features/groups/group_dialogs.dart';
import 'package:songsetcentral/features/groups/group_screen.dart'
    show groupMembersProvider;
import 'package:songsetcentral/l10n/l10n.dart';

/// Who said no to something, by their id on the server.
final declinedProvider =
    StreamProvider.family<Set<String>, String>((ref, targetId) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.eventRsvps)
        ..where((t) =>
            t.eventId.equals(targetId) &
            t.status.equals('no') &
            t.deleted.equals(false)))
      .watch()
      .map((rows) => {for (final r in rows) r.userId});
});

/// Who plays or sings what, and who is missing: named as away, or named and
/// not coming.
class CastCard extends ConsumerWidget {
  const CastCard({
    super.key,
    required this.workspaceId,
    required this.cast,
    this.eventId,
    this.note,
    this.onSave,
  });

  final String workspaceId;
  final List<CastEntry> cast;

  /// Whose replies count.
  final String? eventId;

  /// Said below the heading, e.g. that it is taken from the date.
  final String? note;

  /// Null = only to look at.
  final Future<void> Function(List<CastEntry> cast)? onSave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final members =
        ref.watch(groupMembersProvider(workspaceId)).value ?? const [];
    final names = {for (final m in members) m.userId: m.displayName ?? ''};
    final declined = eventId == null
        ? const <String>{}
        : ref.watch(declinedProvider(eventId!)).value ?? const <String>{};
    final muted =
        theme.textTheme.bodySmall?.copyWith(color: context.palette.muted);
    String name(CastEntry c) => c.user == null
        ? c.name
        : names[c.user] ?? l10n.castUnknown;
    bool away(CastEntry c) => c.away || declined.contains(c.user);
    final missing = [for (final c in cast) if (away(c)) name(c)];
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(l10n.castTitle,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
              if (onSave != null)
                IconButton(
                  tooltip: l10n.castEdit,
                  icon: const Icon(LucideIcons.pencil, size: 18),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      fullscreenDialog: true,
                      builder: (_) => CastEditScreen(
                        workspaceId: workspaceId,
                        cast: cast,
                        declined: declined,
                        onSave: onSave!,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (note != null) Text(note!, style: muted),
          if (cast.isEmpty)
            Text(l10n.castEmpty, style: muted)
          else ...[
            if (missing.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space4),
                child: Row(
                  children: [
                    Icon(LucideIcons.alertTriangle,
                        size: 16, color: context.palette.warning),
                    const SizedBox(width: AppTokens.space8),
                    Expanded(child: Text(l10n.castMissing(missing.join(', ')))),
                  ],
                ),
              ),
            for (final c in cast)
              if (!away(c))
                Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: AppTokens.space4),
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: name(c),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (c.part.isNotEmpty) TextSpan(text: ' · ${c.part}'),
                  ])),
                ),
          ],
        ],
      ),
    );
  }
}

/// Names who plays what: every member with a line to write in, and guests.
class CastEditScreen extends ConsumerStatefulWidget {
  const CastEditScreen({
    super.key,
    required this.workspaceId,
    required this.cast,
    required this.declined,
    required this.onSave,
  });

  final String workspaceId;
  final List<CastEntry> cast;
  final Set<String> declined;
  final Future<void> Function(List<CastEntry> cast) onSave;

  @override
  ConsumerState<CastEditScreen> createState() => _CastEditScreenState();
}

class _CastEditScreenState extends ConsumerState<CastEditScreen> {
  late List<CastEntry> _cast = [...widget.cast];
  final Map<String, TextEditingController> _parts = {};
  Map<String, String> _usual = const {};
  bool _done = false;

  @override
  void initState() {
    super.initState();
    usualParts(ref.read(appDatabaseProvider), widget.workspaceId)
        .then((u) => mounted ? setState(() => _usual = u) : null);
  }

  @override
  void dispose() {
    for (final c in _parts.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _part(CastEntry c) => _parts.putIfAbsent(
      c.id, () => TextEditingController(text: c.part));

  List<CastEntry> get _result => [
        for (final c in _cast)
          c.copyWith(part: (_parts[c.id]?.text ?? c.part).trim()),
      ];

  bool get _changed =>
      !_done && CastEntry.encode(_result) != CastEntry.encode(widget.cast);

  void _add(String user) => setState(() =>
      _cast = [..._cast, CastEntry.of(user: user, part: _usual[user] ?? '')]);

  Future<void> _save() async {
    await widget.onSave(_result);
    if (!mounted) return;
    setState(() => _done = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final members = ref.watch(groupMembersProvider(widget.workspaceId)).value ??
        const <WorkspaceMember>[];
    final names = {for (final m in members) m.userId: m.displayName ?? ''};
    final named = {for (final c in _cast) c.user};
    final others = [for (final m in members) if (!named.contains(m.userId)) m];
    return UnsavedGuard(
      changed: () => _changed,
      fields: [for (final c in _cast) _part(c)],
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.castTitle),
          actions: [
            TextButton(
              style: headerButtonStyle,
              onPressed: _save,
              child: HeaderLabel(l10n.songSave),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(vertical: AppTokens.space12),
          children: [
            for (final c in _cast)
              _EntryRow(
                key: ValueKey(c.id),
                name: c.user == null
                    ? c.name
                    : names[c.user] ?? l10n.castUnknown,
                declined: widget.declined.contains(c.user),
                controller: _part(c),
                away: c.away,
                onAway: (v) => setState(() => _cast = [
                      for (final x in _cast)
                        x.id == c.id ? x.copyWith(away: v) : x,
                    ]),
                onRemove: () => setState(
                    () => _cast = [for (final x in _cast) if (x.id != c.id) x]),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space12, vertical: AppTokens.space8),
              child: Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space8,
                children: [
                  if (others.length > 1)
                    OutlinedButton.icon(
                      onPressed: () {
                        for (final m in others) {
                          _add(m.userId);
                        }
                      },
                      icon: const Icon(LucideIcons.users, size: 18),
                      label: Text(l10n.castAll),
                    ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final name = await textDialog(context,
                          title: l10n.castAddGuest, label: l10n.castGuestName);
                      if (name != null) {
                        setState(() =>
                            _cast = [..._cast, CastEntry.of(name: name)]);
                      }
                    },
                    icon: const Icon(LucideIcons.userPlus, size: 18),
                    label: Text(l10n.castAddGuest),
                  ),
                ],
              ),
            ),
            if (others.isNotEmpty) SectionTitle(l10n.castNotIn),
            for (final m in others)
              StudioRow(
                icon: LucideIcons.user,
                title: m.displayName ?? '',
                subtitle: [
                  if ((_usual[m.userId] ?? '').isNotEmpty) _usual[m.userId]!,
                  if (widget.declined.contains(m.userId)) l10n.castSaidNo,
                ].join(' · '),
                trailing: IconButton(
                  tooltip: l10n.a11yAdd,
                  icon: const Icon(LucideIcons.plus),
                  onPressed: () => _add(m.userId),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    super.key,
    required this.name,
    required this.declined,
    required this.controller,
    required this.away,
    required this.onAway,
    required this.onRemove,
  });

  final String name;
  final bool declined;
  final TextEditingController controller;
  final bool away;
  final ValueChanged<bool> onAway;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppTokens.space12, 0, AppTokens.space4, AppTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  declined ? '$name (${l10n.castSaidNo})' : name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              FilterChip(
                label: Text(l10n.castAway),
                selected: away,
                onSelected: onAway,
              ),
              IconButton(
                tooltip: l10n.a11yDelete,
                icon: const Icon(LucideIcons.x, size: 18),
                onPressed: onRemove,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppTokens.space8),
            child: TextField(
              controller: controller,
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.castPart,
                counterText: '',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
