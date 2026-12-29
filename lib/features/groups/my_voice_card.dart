import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/core/music/voice_match.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/my_voice.dart';
import 'package:songsetcentral/features/songs/data/reading_profile.dart';
import 'package:songsetcentral/features/songs/widgets/view_sheet.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// "My voice" in one group: what the person sings and what they play there.
class MyVoiceCard extends ConsumerWidget {
  const MyVoiceCard({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final voices = ref.watch(myVoicesProvider(groupId)).value ?? const [];
    final reading = ref.watch(readingProfileProvider(groupId)).value;
    final inherited = voices.isEmpty
        ? [for (final v in ref.watch(voicesInUseProvider(groupId))) v.wish]
        : const <String>[];
    final text = [
      if (inherited.isNotEmpty) l10n.myVoiceInherited(inherited.join(', ')),
      for (final v in voices) v.wish,
      if (reading != null) readingLabel(l10n, reading),
    ].join(' · ');
    return GlassCard(
      onTap: () => _edit(context, ref, voices),
      child: Row(
        children: [
          const Icon(LucideIcons.mic),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${l10n.myVoiceTitle} · ${l10n.readTitle}',
                    style: Theme.of(context).textTheme.titleSmall),
                Text(
                  text.isEmpty ? l10n.myVoiceHint : text,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: context.palette.muted),
                ),
              ],
            ),
          ),
          const Icon(LucideIcons.chevronRight, size: 18),
        ],
      ),
    );
  }

  Future<void> _edit(
      BuildContext context, WidgetRef ref, List<MyVoice> voices) async {
    final l10n = context.l10n;
    String wish(VoiceKind k) =>
        voices.where((v) => v.kind == k.name).firstOrNull?.wish ?? '';
    final vocal = TextEditingController(text: wish(VoiceKind.vocal));
    final instrument = TextEditingController(text: wish(VoiceKind.instrument));
    var first = voices.any((v) =>
            v.preferred && v.kind == VoiceKind.instrument.name)
        ? VoiceKind.instrument
        : VoiceKind.vocal;
    var reading = ref.read(readingProfileProvider(groupId)).value;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.myVoiceTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: vocal,
                  decoration: InputDecoration(
                    labelText: l10n.myVoiceVocal,
                    helperText: l10n.myVoiceVocalHint,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: AppTokens.space16),
                TextField(
                  controller: instrument,
                  decoration: InputDecoration(
                    labelText: l10n.myVoiceInstrument,
                    helperText: l10n.myVoiceInstrumentHint,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                if (vocal.text.trim().isNotEmpty &&
                    instrument.text.trim().isNotEmpty) ...[
                  const SizedBox(height: AppTokens.space16),
                  Text(l10n.myVoicePreferred),
                  const SizedBox(height: AppTokens.space8),
                  WrappingChoice<VoiceKind>(
                    segments: [
                      ButtonSegment(
                          value: VoiceKind.vocal,
                          label: Text(vocal.text.trim())),
                      ButtonSegment(
                          value: VoiceKind.instrument,
                          label: Text(instrument.text.trim())),
                    ],
                    selected: {first},
                    onSelectionChanged: (s) => setState(() => first = s.first),
                  ),
                ],
                const SizedBox(height: AppTokens.space16),
                Text(l10n.readTitle,
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: AppTokens.space8),
                Wrap(
                  spacing: AppTokens.space8,
                  runSpacing: AppTokens.space4,
                  children: [
                    for (final v in [null, ...ReadingView.values])
                      ChoiceChip(
                        label: Text(
                            v == null ? l10n.readNone : readingLabel(l10n, v)),
                        selected: reading == v,
                        onSelected: (_) => setState(() => reading = v),
                      ),
                  ],
                ),
                const SizedBox(height: AppTokens.space8),
                Text(l10n.readHint,
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: AppTokens.space16),
                Text(l10n.myVoiceHint,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.songCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.songSave),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final repo = ref.read(myVoiceRepositoryProvider);
    await repo.save(groupId, VoiceKind.vocal, vocal.text,
        preferred: first == VoiceKind.vocal);
    await repo.save(groupId, VoiceKind.instrument, instrument.text,
        preferred: first == VoiceKind.instrument);
    await ref.read(readingProfileProvider(groupId).notifier).choose(reading);
  }
}
