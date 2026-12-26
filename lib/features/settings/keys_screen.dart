import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/features/songs/data/stage_keys.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

String stageActionName(AppLocalizations l10n, StagePedalAction a) =>
    switch (a) {
      StagePedalAction.forward => l10n.keysForward,
      StagePedalAction.back => l10n.keysBack,
      StagePedalAction.togglePlay => l10n.keysToggle,
      StagePedalAction.nextSong => l10n.keysNextSong,
      StagePedalAction.prevSong => l10n.keysPrevSong,
      StagePedalAction.note => l10n.keysNote,
      StagePedalAction.none => l10n.keysTestNothing,
    };

/// Which key of a pedal or keyboard does what on the stage, and a place to try
/// them.
class KeysScreen extends ConsumerStatefulWidget {
  const KeysScreen({super.key});

  @override
  ConsumerState<KeysScreen> createState() => _KeysScreenState();
}

class _KeysScreenState extends ConsumerState<KeysScreen> {
  final _focus = FocusNode();

  /// The action that gets the next key; null = trying.
  StagePedalAction? _waiting;
  int? _last;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_key);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    _focus.dispose();
    super.dispose();
  }

  /// Every key, before anything on the page takes it for itself.
  bool _key(KeyEvent e) {
    if (e is! KeyDownEvent || StageKeys.reserved(e.logicalKey)) return false;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return false;
    final waiting = _waiting;
    // Enter and space also press buttons: only while waiting or when they do
    // not have one in front of them.
    setState(() => _last = e.logicalKey.keyId);
    if (waiting == null) return false;
    final keys = ref.read(stageKeysProvider).value ?? StageKeys.usual;
    ref
        .read(stageKeysProvider.notifier)
        .save(keys.assign(e.logicalKey, waiting));
    setState(() => _waiting = null);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(context.l10n.keysTaken(stageKeyName(context.l10n, e.logicalKey.keyId),
          stageActionName(context.l10n, waiting))),
    ));
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final keys = ref.watch(stageKeysProvider).value ?? StageKeys.usual;
    final notifier = ref.read(stageKeysProvider.notifier);
    final muted =
        theme.textTheme.bodySmall?.copyWith(color: context.palette.muted);
    final last = _last;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.keysTitle),
        actions: [
          IconButton(
            tooltip: l10n.keysReset,
            icon: const Icon(LucideIcons.rotateCcw),
            onPressed: notifier.reset,
          ),
        ],
      ),
      body: ListView(
        padding: AppTokens.pagePadding,
        children: [
          Text(l10n.keysHint),
          Text(l10n.keysNoEscape, style: muted),
          const SizedBox(height: AppTokens.space12),
          for (final a in StagePedalAction.values)
            if (a != StagePedalAction.none)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space12),
                child: GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(stageActionName(l10n, a),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: AppTokens.space4),
                      Wrap(
                        spacing: AppTokens.space8,
                        runSpacing: AppTokens.space4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final k in keys.keysOf(a))
                            InputChip(
                              label: Text(stageKeyName(context.l10n, k)),
                              deleteButtonTooltipMessage:
                                  l10n.keysRemove(stageKeyName(context.l10n, k)),
                              onDeleted: () => notifier.save(keys.remove(k)),
                            ),
                          TextButton.icon(
                            onPressed: () => setState(() =>
                                _waiting = _waiting == a ? null : a),
                            icon: Icon(
                                _waiting == a
                                    ? LucideIcons.x
                                    : LucideIcons.plus,
                                size: 16),
                            label: Text(_waiting == a
                                ? l10n.keysWaiting
                                : l10n.keysAdd),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          GlassCard(
            child: Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.keysTest,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: AppTokens.space4),
                  Text(
                    last == null
                        ? l10n.keysTestHint
                        : l10n.keysTestGot(
                            stageKeyName(context.l10n, last),
                            stageActionName(l10n,
                                keys.actions[last] ?? StagePedalAction.none)),
                    style: last == null
                        ? muted
                        : theme.textTheme.titleLarge,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
