import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/audio/voice_sound.dart';
import 'package:songsetcentral/core/music/music_settings.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/profile/profile_settings.dart';
import 'package:songsetcentral/core/profile/profile_settings_provider.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/app_button.dart';
import 'package:songsetcentral/core/widgets/motion.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/settings/music_card.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// First-run welcome flow (Phase 8). A few intro slides then an optional name
/// step; finishing flips `onboardingComplete`, which `app.dart` watches to drop
/// into the app. Rendered over the app-wide gradient background, so its Scaffold
/// is transparent.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  final _name = TextEditingController();
  int _page = 0;

  /// What the person chose, or what fits the language.
  NoteNames? _names;
  VoiceSound? _voice;

  MusicSettings _music(BuildContext context) {
    final now = ref.read(musicSettingsProvider);
    return (
      names: _names ??
          (ref.read(musicSettingsProvider.notifier).hasNames
              ? now.names
              // Where people say Do Re Mi, chords mostly are letters, too.
              : Localizations.localeOf(context).languageCode == 'de'
                  ? NoteNames.german
                  : NoteNames.international),
      voice: _voice ?? now.voice,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    // Also when the tour is skipped: then what fits the language.
    final music = _music(context);
    final notifier = ref.read(musicSettingsProvider.notifier);
    await notifier.setNames(music.names);
    await notifier.setVoice(music.voice);
    if (!mounted) return;
    await ref
        .read(profileSettingsProvider.notifier)
        .completeOnboarding(displayName: _name.text);
  }

  void _next(int lastIndex) {
    if (_page >= lastIndex) {
      _finish();
      return;
    }
    final target = _page + 1;
    if (motionEnabled(context)) {
      _controller.animateToPage(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _controller.jumpToPage(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    final slides = <_Slide>[
      _Slide(
        icon: LucideIcons.music,
        title: l10n.onboardingSlide1Title,
        body: l10n.onboardingSlide1Body,
      ),
      _Slide(
        icon: LucideIcons.activity,
        title: l10n.onboardingSlide2Title,
        body: l10n.onboardingSlide2Body,
      ),
      _Slide(
        icon: LucideIcons.calendarDays,
        title: l10n.onboardingSlide3Title,
        body: l10n.onboardingSlide3Body,
      ),
    ];
    // Then notes and sound, and the name.
    final lastIndex = slides.length + 1;
    final onLast = _page == lastIndex;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _finish,
                child: Text(l10n.onboardingSkip),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  for (final s in slides) _SlideView(slide: s),
                  _MusicStep(
                    now: _music(context),
                    onNames: (v) => setState(() => _names = v),
                    onVoice: (v) => setState(() => _voice = v),
                  ),
                  _NameStep(controller: _name),
                ],
              ),
            ),
            _Dots(count: lastIndex + 1, active: _page),
            Padding(
              padding: const EdgeInsets.all(AppTokens.space24),
              child: SizedBox(
                width: double.infinity,
                child: AppButton(
                  label: onLast ? l10n.onboardingStart : l10n.onboardingNext,
                  onPressed: () => _next(lastIndex),
                  icon: onLast ? LucideIcons.check : LucideIcons.arrowRight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slide {
  const _Slide({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});
  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.space32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppTokens.space24),
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(slide.icon, size: 56, color: Colors.white),
          ).popIn(context),
          const SizedBox(height: AppTokens.space32),
          Text(
            slide.title,
            style: theme.textTheme.headlineSmall
                ?.copyWith(
                    fontWeight: FontWeight.w800, color: theme.colorScheme.primary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTokens.space12),
          Text(
            slide.body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge
                ?.copyWith(color: context.palette.muted),
          ),
        ],
      ),
    );
  }
}

class _MusicStep extends StatelessWidget {
  const _MusicStep({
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
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.space24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.onboardingMusicTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.primary),
              ),
              const SizedBox(height: AppTokens.space8),
              Text(
                l10n.onboardingMusicBody,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: context.palette.muted),
              ),
              const SizedBox(height: AppTokens.space24),
              Material(
                type: MaterialType.transparency,
                child: MusicChoices(
                    now: now, onNames: onNames, onVoice: onVoice),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NameStep extends StatelessWidget {
  const _NameStep({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.space32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const BrandTile(size: 120),
          const SizedBox(height: AppTokens.space32),
          Text(
            l10n.onboardingNameTitle,
            style: theme.textTheme.headlineSmall
                ?.copyWith(
                    fontWeight: FontWeight.w800, color: theme.colorScheme.primary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTokens.space12),
          Text(
            l10n.onboardingNameBody,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: context.palette.muted),
          ),
          const SizedBox(height: AppTokens.space24),
          TextField(
            controller: controller,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            maxLength: kDisplayNameMaxLength,
            decoration: InputDecoration(
              labelText: l10n.onboardingNameLabel,
              prefixIcon: const Icon(LucideIcons.userCircle, size: 18),
              border: const OutlineInputBorder(),
              counterText: '',
            ),
          ),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.active});
  final int count;
  final int active;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == active ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == active ? Theme.of(context).colorScheme.primary : context.palette.border,
              borderRadius: BorderRadius.circular(AppTokens.radiusPill),
            ),
          ),
      ],
    );
  }
}
