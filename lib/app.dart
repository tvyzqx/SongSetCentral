import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/locale/locale_settings.dart';
import 'package:songsetcentral/core/routing/app_router.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/theme/theme_settings.dart';
import 'package:songsetcentral/core/widgets/gradient_background.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

class SongSetCentralApp extends ConsumerWidget {
  const SongSetCentralApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeSettingsProvider).value ?? ThemeMode.dark;
    final locale = ref.watch(localeSettingsProvider).value;

    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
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
      builder: (context, child) => GradientBackground(
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
