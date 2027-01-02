import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show Intl;

import 'package:songsetcentral/core/accessibility/accessibility_settings.dart';
import 'package:songsetcentral/core/accessibility/accessibility_settings_provider.dart';
import 'package:songsetcentral/core/keys/app_shortcuts.dart';
import 'package:songsetcentral/core/locale/locale_settings.dart';
import 'package:songsetcentral/core/music/music_settings.dart';
import 'package:songsetcentral/core/notifications/notification_service.dart';
import 'package:songsetcentral/core/notifications/reminder_scheduler.dart';
import 'package:songsetcentral/core/profile/profile_settings_provider.dart';
import 'package:songsetcentral/core/routing/app_router.dart';
import 'package:songsetcentral/core/routing/opened_with.dart';
import 'package:songsetcentral/core/security/app_lock_gate.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/theme/theme_settings.dart';
import 'package:songsetcentral/features/groups/connect_screen.dart';
import 'package:songsetcentral/features/groups/legal_links.dart';
import 'package:songsetcentral/features/onboarding/onboarding_screen.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/features/trash/own_trash.dart';
import 'package:songsetcentral/l10n/l10n.dart';

class SongvelopeApp extends ConsumerWidget {
  const SongvelopeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeSettingsProvider).value ?? ThemeMode.light;
    final locale = ref.watch(localeSettingsProvider).value;
    final a11y = ref.watch(accessibilityProvider).value ??
        const AccessibilitySettings();
    final profile = ref.watch(profileSettingsProvider).value;
    // Sets the names of notes before anything is shown.
    ref.watch(musicSettingsProvider);
    // Keeps the sync running as long as the app is open.
    ref.listen(syncControllerProvider, (_, _) {});
    // The same with what the device reminds of.
    ref.listen(reminderSchedulerProvider, (before, _) {
      if (before?.value != null) return;
      ref.read(notificationServiceProvider)
        ..onOpen = router.go
        ..openedWith().ignore();
    });
    // The web app is the server's: without an account there is nothing to see
    // yet, so it starts with signing in.
    ref.listen(serversProvider, (before, now) {
      if (webServerUrl == null || before?.value != null) return;
      if (now.value?.isNotEmpty ?? true) return;
      // An invitation link leads there by itself.
      if (webOpenedWith.startsWith('/join/')) return;
      router.go('/collaborate/connect');
    });
    ref.listen(openedWithProvider, (_, _) {});
    ref.listen(trashCleaningProvider, (_, _) {});

    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(
        readableFont: a11y.readableFont,
        highContrast: a11y.highContrast,
      ),
      darkTheme: AppTheme.dark(
        readableFont: a11y.readableFont,
        highContrast: a11y.highContrast,
      ),
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (context, child) {
        // Dates in the language of the app, also where no locale is given.
        Intl.defaultLocale = Localizations.localeOf(context).toString();
        final mq = MediaQuery.of(context);
        // First-run gate: until prefs load show nothing but the background (acts
        // as a brief splash); then either the onboarding flow or the app.
        final Widget content;
        if (profile == null) {
          content = const SizedBox.shrink();
        } else if (!profile.onboardingComplete) {
          content = const OnboardingScreen();
        } else {
          content = AppLockGate(
            child: AppShortcuts(
              router: router,
              child: child ?? const SizedBox.shrink(),
            ),
          );
        }
        return MediaQuery(
          // The in-app controls work even where the platform has none.
          data: mq.copyWith(
            // The app's own size comes on top of the system's. Pages are made
            // for twice the size; beyond that they would break.
            textScaler: TextScaler.linear(
                (mq.textScaler.scale(1) * a11y.textScale).clamp(0.8, 2.0)),
            disableAnimations: mq.disableAnimations || a11y.reduceMotion,
          ),
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            // For the pages without the red header.
            value: Theme.of(context).brightness == Brightness.dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: content,
            ),
          ),
        );
      },
    );
  }
}
