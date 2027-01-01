import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/voice_sound.dart';
import 'package:songsetcentral/core/music/music_settings.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/features/songs/data/song_view_provider.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

String voiceSoundLabel(AppLocalizations l10n, VoiceSound sound) =>
    switch (sound) {
      VoiceSound.piano => l10n.musicVoicePiano,
      VoiceSound.organ => l10n.musicVoiceOrgan,
      VoiceSound.flute => l10n.musicVoiceFlute,
      VoiceSound.strings => l10n.musicVoiceStrings,
      VoiceSound.choir => l10n.musicVoiceChoir,
      VoiceSound.file => l10n.musicVoiceFile,
    };

/// How notes are named and what voices sound like; in the settings and when
/// the app is used for the first time.
class MusicChoices extends StatelessWidget {
  const MusicChoices({
    super.key,
    required this.now,
    required this.onNames,
    required this.onVoice,
  });

  final MusicSettings now;
  final ValueChanged<NoteNames> onNames;
  final ValueChanged<VoiceSound> onVoice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final title = text.titleMedium?.copyWith(fontWeight: FontWeight.w700);
    final hint = text.bodySmall?.copyWith(color: context.palette.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.musicNamesTitle, style: title),
        const SizedBox(height: AppTokens.space12),
        WrappingChoice<NoteNames>(
          segments: [
            ButtonSegment(
                value: NoteNames.german, label: Text(l10n.musicNamesGerman)),
            ButtonSegment(
                value: NoteNames.international,
                label: Text(l10n.musicNamesInternational)),
            ButtonSegment(
                value: NoteNames.solfege, label: Text(l10n.musicNamesSolfege)),
          ],
          selected: {now.names},
          onSelectionChanged: (s) => onNames(s.first),
        ),
        const SizedBox(height: AppTokens.space8),
        Text(
          l10n.musicNamesExample([
            for (final c in const ['Bm7', 'Bb', 'F#m', 'G/B'])
              spelled(c, names: now.names),
          ].join('   ')),
          style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppTokens.space4),
        Text(l10n.musicNamesHint, style: hint),
        const SizedBox(height: AppTokens.space20),
        Text(l10n.musicVoiceTitle, style: title),
        const SizedBox(height: AppTokens.space4),
        DropdownButton<VoiceSound>(
          key: const ValueKey('voiceSound'),
          value: now.voice,
          isExpanded: true,
          items: [
            for (final s in VoiceSound.values)
              DropdownMenuItem(
                  value: s, child: Text(voiceSoundLabel(l10n, s))),
          ],
          onChanged: (s) => onVoice(s!),
        ),
        Text(l10n.musicVoiceHint, style: hint),
      ],
    );
  }
}

class MusicCard extends ConsumerWidget {
  const MusicCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(musicSettingsProvider.notifier);
    return GlassCard(
      child: Column(
        children: [
          MusicChoices(
            now: ref.watch(musicSettingsProvider),
            onNames: notifier.setNames,
            onVoice: notifier.setVoice,
          ),
          const SizedBox(height: AppTokens.space12),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(context.l10n.writtenOutAlways),
            subtitle: Text(context.l10n.writtenOutAlwaysHint),
            value: ref.watch(alwaysWrittenOutProvider),
            onChanged: ref.read(alwaysWrittenOutProvider.notifier).choose,
          ),
        ],
      ),
    );
  }
}

/// Where chords and keys are written: which names apply, for people who read
/// other ones.
class EditingNames extends ConsumerWidget {
  const EditingNames({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = ref.watch(musicSettingsProvider.select((m) => m.names));
    if (names == NoteNames.international) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.info, size: 16, color: context.palette.muted),
          const SizedBox(width: AppTokens.space8),
          Expanded(
            child: Text(
                names == NoteNames.german
                    ? context.l10n.musicNamesEditing
                    : context.l10n.musicNamesEditingSolfege([
                        for (final l in const ['C', 'D', 'E', 'F', 'G', 'A', 'B'])
                          '$l = ${syllableOf(l)}',
                      ].join(', ')),
                style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
