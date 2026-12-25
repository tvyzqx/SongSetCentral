import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// SongSetCentral "Spotlight" design system.
///
/// Dark-first (musicians live on stage and in dim rooms) with a polished light
/// mode. Gradient accents evoke stage lighting (violet -> cyan).
// Plus Jakarta Sans has no emoji glyphs. Add system emoji fonts as fallback so
// every Text widget renders emoji correctly.
const _kEmojiFallback = [
  '.AppleColorEmojiUI',
  'Apple Color Emoji',
  'Noto Color Emoji',
];

TextTheme _withEmojiFallback(TextTheme t) {
  TextStyle? f(TextStyle? s) =>
      s?.copyWith(fontFamilyFallback: _kEmojiFallback);
  return t.copyWith(
    displayLarge: f(t.displayLarge),
    displayMedium: f(t.displayMedium),
    displaySmall: f(t.displaySmall),
    headlineLarge: f(t.headlineLarge),
    headlineMedium: f(t.headlineMedium),
    headlineSmall: f(t.headlineSmall),
    titleLarge: f(t.titleLarge),
    titleMedium: f(t.titleMedium),
    titleSmall: f(t.titleSmall),
    bodyLarge: f(t.bodyLarge),
    bodyMedium: f(t.bodyMedium),
    bodySmall: f(t.bodySmall),
    labelLarge: f(t.labelLarge),
    labelMedium: f(t.labelMedium),
    labelSmall: f(t.labelSmall),
  );
}

/// Light theme palette.
class AppColors {
  static const primary = Color(0xFF6C4DFF); // Electric violet.
  static const accent = Color(0xFF12C2D6); // Cyan (stage light).
  static const secondary = Color(0xFF8A5BFF); // Lighter violet for depth.
  static const tertiary = Color(0xFFE0468F); // Magenta energy accent.
  static const background = Color(0xFFF5F4FF); // App background (violet tint).
  static const surface = Color(0xFFFFFFFF); // Cards/sheets/dialogs.
  static const surfaceAlt = Color(0xFFF0EEFB); // Subtle alt surface.
  static const muted = Color(0xFF6B6A85); // Secondary text/icons.
  static const textStrong = Color(0xFF14132B); // Primary text.
  static const border = Color(0xFFE2DEF6); // Dividers/outlines.
  static const success = Color(0xFF2F9E7A);
  static const warning = Color(0xFFE0902F);
  static const danger = Color(0xFFE2596A);
}

/// Dark theme palette ("Spotlight" — the primary experience).
class AppColorsDark {
  static const primary = Color(0xFF8B72FF); // Brighter violet for dark mode.
  static const accent = Color(0xFF33E1ED); // Bright cyan.
  static const secondary = Color(0xFF6C4DFF);
  static const tertiary = Color(0xFFFF5CA8); // Magenta.
  static const background = Color(0xFF0B0B16); // Midnight.
  static const surface = Color(0xFF15151F); // Cards/sheets.
  static const surfaceAlt = Color(0xFF1D1D2B); // Elevated surface.
  static const muted = Color(0xFFA7A6C2); // Muted text.
  static const textStrong = Color(0xFFF3F1FF); // Light text.
  static const border = Color(0xFF2A2A3D); // Dark borders.
  static const success = Color(0xFF3BC39E);
  static const warning = Color(0xFFF0B85B);
  static const danger = Color(0xFFF07B8A);
}

/// True-black OLED palette for the stage / performance mode.
class AppColorsStage {
  static const background = Color(0xFF000000);
  static const surface = Color(0xFF0A0A0A);
  static const textStrong = Color(0xFFFFFFFF);
  static const accent = Color(0xFF33E1ED);
  static const chord = Color(0xFFFFD166); // High-visibility chord color.
}

enum AppButtonVariant { primary, accent, danger, ghost }

class AppGradients {
  static const background = LinearGradient(
    colors: [AppColors.background, AppColors.surface],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const brand = LinearGradient(
    colors: [AppColors.primary, AppColors.accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const buttonPrimary = LinearGradient(
    colors: [AppColors.primary, AppColors.secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const buttonAccent = LinearGradient(
    colors: [AppColors.accent, AppColors.primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const buttonDanger = LinearGradient(
    colors: [AppColors.danger, AppColors.tertiary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const energy = LinearGradient(
    colors: [AppColors.tertiary, AppColors.primary, AppColors.accent],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

class AppGradientsDark {
  static const background = LinearGradient(
    colors: [AppColorsDark.background, Color(0xFF12101F)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const brand = LinearGradient(
    colors: [AppColorsDark.primary, AppColorsDark.accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const energy = LinearGradient(
    colors: [AppColorsDark.tertiary, AppColorsDark.primary, AppColorsDark.accent],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

/// Builds the app [ThemeData] for both brightnesses.
class AppTheme {
  static ThemeData light({bool readableFont = false, bool highContrast = false}) =>
      _build(
        brightness: Brightness.light,
        scheme: const ColorScheme.light(
          primary: AppColors.primary,
          secondary: AppColors.accent,
          tertiary: AppColors.tertiary,
          surface: AppColors.surface,
          error: AppColors.danger,
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: AppColors.textStrong,
        ),
        background: AppColors.background,
        surface: AppColors.surface,
        textStrong: AppColors.textStrong,
        muted: AppColors.muted,
        border: AppColors.border,
        readableFont: readableFont,
        highContrast: highContrast,
      );

  static ThemeData dark({bool readableFont = false, bool highContrast = false}) =>
      _build(
        brightness: Brightness.dark,
        scheme: const ColorScheme.dark(
          primary: AppColorsDark.primary,
          secondary: AppColorsDark.accent,
          tertiary: AppColorsDark.tertiary,
          surface: AppColorsDark.surface,
          error: AppColorsDark.danger,
          onPrimary: Color(0xFF0B0B16),
          onSecondary: Color(0xFF0B0B16),
          onSurface: AppColorsDark.textStrong,
        ),
        background: AppColorsDark.background,
        surface: AppColorsDark.surface,
        textStrong: AppColorsDark.textStrong,
        muted: AppColorsDark.muted,
        border: AppColorsDark.border,
        readableFont: readableFont,
        highContrast: highContrast,
      );

  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme scheme,
    required Color background,
    required Color surface,
    required Color textStrong,
    required Color muted,
    required Color border,
    bool readableFont = false,
    bool highContrast = false,
  }) {
    // High-contrast overrides: push foregrounds to pure black/white and
    // strengthen muted text and borders for low-vision / bright-stage use.
    if (highContrast) {
      if (brightness == Brightness.dark) {
        textStrong = const Color(0xFFFFFFFF);
        muted = const Color(0xFFCFCEE6);
        border = const Color(0xFF50506A);
      } else {
        textStrong = const Color(0xFF000000);
        muted = const Color(0xFF2F2D45);
        border = const Color(0xFFAEA9CF);
      }
      scheme = scheme.copyWith(onSurface: textStrong);
    }

    final base = brightness == Brightness.dark
        ? ThemeData.dark(useMaterial3: true)
        : ThemeData.light(useMaterial3: true);
    final googleTextTheme = readableFont
        ? GoogleFonts.lexendTextTheme(base.textTheme)
        : GoogleFonts.plusJakartaSansTextTheme(base.textTheme);
    final textTheme = _withEmojiFallback(
      googleTextTheme.apply(
        bodyColor: textStrong,
        displayColor: textStrong,
      ),
    );

    return base.copyWith(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: background,
      textTheme: textTheme,
      dividerColor: border,
      // Interactive left-edge swipe-to-go-back on every route that can pop,
      // on all platforms (not just iOS).
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: textStrong,
        systemOverlayStyle: brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: scheme.primary.withValues(alpha: 0.18),
        labelTextStyle: WidgetStatePropertyAll(
          textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: surface,
        contentTextStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border),
        ),
      ),
      extensions: [
        AppPalette(
          muted: muted,
          border: border,
          surfaceAlt: brightness == Brightness.dark
              ? AppColorsDark.surfaceAlt
              : AppColors.surfaceAlt,
          success: brightness == Brightness.dark
              ? AppColorsDark.success
              : AppColors.success,
          warning: brightness == Brightness.dark
              ? AppColorsDark.warning
              : AppColors.warning,
          danger: scheme.error,
        ),
      ],
    );
  }
}

/// Extra semantic colors not covered by [ColorScheme], available via
/// `Theme.of(context).extension<AppPalette>()`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.muted,
    required this.border,
    required this.surfaceAlt,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final Color muted;
  final Color border;
  final Color surfaceAlt;
  final Color success;
  final Color warning;
  final Color danger;

  @override
  AppPalette copyWith({
    Color? muted,
    Color? border,
    Color? surfaceAlt,
    Color? success,
    Color? warning,
    Color? danger,
  }) =>
      AppPalette(
        muted: muted ?? this.muted,
        border: border ?? this.border,
        surfaceAlt: surfaceAlt ?? this.surfaceAlt,
        success: success ?? this.success,
        warning: warning ?? this.warning,
        danger: danger ?? this.danger,
      );

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      muted: Color.lerp(muted, other.muted, t)!,
      border: Color.lerp(border, other.border, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}

extension AppPaletteX on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ??
      const AppPalette(
        muted: AppColors.muted,
        border: AppColors.border,
        surfaceAlt: AppColors.surfaceAlt,
        success: AppColors.success,
        warning: AppColors.warning,
        danger: AppColors.danger,
      );
}
