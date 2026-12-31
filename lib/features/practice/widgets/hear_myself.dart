import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/audio/voice_monitor.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/features/practice/sing_screen.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Hearing the own voice in the headphones, and by how much louder. Says why
/// when it is not possible; nothing where the device cannot do it at all.
class HearMyself extends ConsumerStatefulWidget {
  const HearMyself({super.key});

  @override
  ConsumerState<HearMyself> createState() => _HearMyselfState();
}

class _HearMyselfState extends ConsumerState<HearMyself> {
  static const _warnedKey = 'hear_myself_warned';

  late final VoiceMonitor _monitor = ref.read(voiceMonitorProvider);

  @override
  void initState() {
    super.initState();
    _monitor.refresh();
  }

  /// Before the first time: turn it down. True when the person goes on.
  Future<bool> _warned() async {
    final prefs = ref.read(sharedPreferencesInstanceProvider);
    if (prefs.getBool(_warnedKey) ?? false) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.hearMyself),
        content: Text(context.l10n.hearMyselfWarn),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.hearMyselfOn),
          ),
        ],
      ),
    );
    if (ok != true) return false;
    await prefs.setBool(_warnedKey, true);
    return mounted;
  }

  @override
  Widget build(BuildContext context) {
    if (!_monitor.supported) return const SizedBox.shrink();
    final l10n = context.l10n;
    final look = ref.watch(singLookProvider);
    void set(SingLook next) => ref.read(singLookProvider.notifier).set(next);
    return ValueListenableBuilder(
      valueListenable: _monitor.headphones,
      builder: (context, headphones, _) {
        final can = headphones == Headphones.wired;
        final decibels =
            '${look.boost > 0 ? '+' : ''}${look.boost.round()} dB';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.hearMyself),
              subtitle: Text(switch (headphones) {
                Headphones.wired => l10n.hearMyselfHint,
                Headphones.wireless => l10n.hearMyselfWireless,
                Headphones.none => l10n.hearMyselfNone,
              }),
              value: can && look.hear,
              onChanged: !can
                  ? null
                  : (v) async {
                      if (v && !await _warned()) return;
                      set(ref.read(singLookProvider).copyWith(hear: v));
                      // Begins with singing; off is off at once.
                      if (!v) _monitor.stop();
                    },
            ),
            if (can && look.hear) ...[
              Text('${l10n.hearMyselfBoost}: $decibels',
                  style: Theme.of(context).textTheme.titleSmall),
              Slider(
                key: const ValueKey('boost'),
                value: look.boost,
                min: SingLook.boosts.$1,
                max: SingLook.boosts.$2,
                divisions: 9,
                label: decibels,
                semanticFormatterCallback: (v) => '${v.round()} dB',
                onChanged: (v) {
                  set(look.copyWith(boost: v));
                  _monitor.setGain(v);
                },
              ),
              Text(l10n.hearMyselfCare,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: context.palette.muted)),
            ],
          ],
        );
      },
    );
  }
}
