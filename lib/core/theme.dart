import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// SongSetCentral "Studio" design system (see docs/DESIGN.md): a red header on
/// warm paper, calm lists, gold for starting. Light by default, with a dark
/// variant; the stage mode stays black.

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

/// Light palette: red header, warm paper, gold for "start" and favorites.
class AppColors {
  static const primary = Color(0xFFB62435); // Header, main actions, active tab.
  static const primaryDark = Color(0xFF901B2A); // The current set on Home.
  static const brand = Color(0xFF8B0E1D); // Behind the logo.
  static const gold = Color(0xFFE8B83D); // Start, continue, favorites.
  static const goldSoft = Color(0xFFF6E3B0); // Selected chips and rows.
  static const goldText = Color(0xFF7A5A00); // Gold that is readable on paper.
  static const ink = Color(0xFF241D14); // Text on paper and on gold.
  static const background = Color(0xFFFAF7EF); // Paper.
  static const surface = Color(0xFFFFFDF9); // Cards, sheets, dialogs, fields.
  static const surfaceAlt = Color(0xFFF0E7D5); // Ivory tiles.
  static const muted = Color(0xFF665E54); // Secondary text and icons.
  static const border = Color(0xFFDED5C8); // Dividers and outlines.
  static const outline = Color(0xFF8A8074); // Outlines of controls.
  static const success = Color(0xFF237145);
  static const warning = Color(0xFF8F5200);
  static const danger = Color(0xFFB3261E);
}

/// Dark palette; the header stays red.
class AppColorsDark {
  static const primary = Color(0xFFFF8894);
  static const goldSoft = Color(0xFF574518);
  static const background = Color(0xFF191817);
  static const surface = Color(0xFF272422);
  static const surfaceAlt = Color(0xFF35302C);
  static const muted = Color(0xFFBDB3A8);
  static const textStrong = Color(0xFFF5EFE6);
  static const border = Color(0xFF48413B);
  static const outline = Color(0xFF8E8379);
  static const success = Color(0xFF6CC48F);
  static const warning = Color(0xFFF0B85B);
  static const danger = Color(0xFFFFA59B);
}

/// True-black OLED palette for the stage / performance mode.
class AppColorsStage {
  static const background = Color(0xFF000000);
  static const surface = Color(0xFF0A0A0A);
  static const textStrong = Color(0xFFFFFFFF);
  static const accent = AppColors.gold;
  static const chord = Color(0xFFFFD166); // High-visibility chord color.
}

/// Builds the app [ThemeData] for both brightnesses.
class AppTheme {
  static ThemeData light({bool readableFont = false, bool highContrast = false}) =>
      _build(
        scheme: const ColorScheme.light(
          primary: AppColors.primary,
          secondary: AppColors.gold,
          tertiary: AppColors.goldText,
          surface: AppColors.surface,
          surfaceContainerHighest: AppColors.surfaceAlt,
          error: AppColors.danger,
          onSecondary: AppColors.ink,
          onTertiary: Colors.white,
          onSurface: AppColors.ink,
          onSurfaceVariant: AppColors.muted,
          secondaryContainer: AppColors.goldSoft,
          onSecondaryContainer: AppColors.ink,
          outline: AppColors.outline,
          outlineVariant: AppColors.border,
        ),
        background: AppColors.background,
        palette: const AppPalette(
          muted: AppColors.muted,
          border: AppColors.border,
          surfaceAlt: AppColors.surfaceAlt,
          success: AppColors.success,
          warning: AppColors.warning,
          danger: AppColors.danger,
        ),
        readableFont: readableFont,
        highContrast: highContrast,
      );

  static ThemeData dark({bool readableFont = false, bool highContrast = false}) =>
      _build(
        scheme: const ColorScheme.dark(
          primary: AppColorsDark.primary,
          secondary: AppColors.gold,
          tertiary: AppColors.gold,
          surface: AppColorsDark.surface,
          surfaceContainerHighest: AppColorsDark.surfaceAlt,
          error: AppColorsDark.danger,
          onPrimary: AppColors.ink,
          onSecondary: AppColors.ink,
          onTertiary: AppColors.ink,
          onSurface: AppColorsDark.textStrong,
          onSurfaceVariant: AppColorsDark.muted,
          secondaryContainer: AppColorsDark.goldSoft,
          onSecondaryContainer: AppColorsDark.textStrong,
          outline: AppColorsDark.outline,
          outlineVariant: AppColorsDark.border,
        ),
        background: AppColorsDark.background,
        palette: const AppPalette(
          muted: AppColorsDark.muted,
          border: AppColorsDark.border,
          surfaceAlt: AppColorsDark.surfaceAlt,
          success: AppColorsDark.success,
          warning: AppColorsDark.warning,
          danger: AppColorsDark.danger,
        ),
        readableFont: readableFont,
        highContrast: highContrast,
      );

  static ThemeData _build({
    required ColorScheme scheme,
    required Color background,
    required AppPalette palette,
    required bool readableFont,
    required bool highContrast,
  }) {
    final dark = scheme.brightness == Brightness.dark;
    // High-contrast overrides: push foregrounds to pure black/white and
    // strengthen muted text and borders for low-vision / bright-stage use.
    if (highContrast) {
      final strong = dark ? Colors.white : Colors.black;
      final muted = dark ? const Color(0xFFE2DAD0) : const Color(0xFF3A332B);
      final border = dark ? const Color(0xFF9A8F84) : const Color(0xFF7A7064);
      palette = palette.copyWith(muted: muted, border: border);
      scheme = scheme.copyWith(
        onSurface: strong,
        onSurfaceVariant: muted,
        onSecondaryContainer: strong,
        outline: muted,
        outlineVariant: border,
      );
    }
    final border = palette.border;

    final base = dark
        ? ThemeData.dark(useMaterial3: true)
        : ThemeData.light(useMaterial3: true);
    final textTheme = _withEmojiFallback(
      base.textTheme.apply(
        fontFamily: readableFont ? 'Lexend' : 'Plus Jakarta Sans',
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(kAppRadius),
    );
    OutlineInputBorder field(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(kAppRadius),
          borderSide: BorderSide(color: color, width: width),
        );
    const buttonSize = Size(48, 48);

    return base.copyWith(
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      textTheme: textTheme,
      dividerColor: border,
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: kAppHeaderHeight,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      // Tabs belong to the red header; in the page use StudioTabBar.
      tabBarTheme: const TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: Color(0xFFF7DADD),
        indicatorColor: AppColors.gold,
        dividerColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        shape: shape.copyWith(side: BorderSide(color: border)),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurface,
        titleTextStyle: textTheme.bodyLarge?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        subtitleTextStyle:
            textTheme.bodySmall?.copyWith(color: palette.muted),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        isDense: true,
        fillColor: scheme.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        border: field(scheme.outline),
        enabledBorder: field(scheme.outline),
        focusedBorder: field(scheme.primary, 1.6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: buttonSize, shape: shape),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          shape: shape,
          side: BorderSide(color: scheme.tertiary),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: buttonSize, shape: shape),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? scheme.primary
                  : scheme.onSurface,
            )),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            color: selected ? scheme.primary : scheme.onSurface,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: background,
        indicatorColor: Colors.transparent,
        selectedIconTheme: IconThemeData(color: scheme.primary),
        unselectedIconTheme: IconThemeData(color: scheme.onSurface),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w800,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.surface,
        contentTextStyle: textTheme.bodyMedium,
        actionTextColor: scheme.primary,
        shape: shape.copyWith(side: BorderSide(color: scheme.outline)),
      ),
      extensions: [palette],
    );
  }
}

/// Corner radius of cards, fields and buttons.
const double kAppRadius = 8;

/// Height of the red header without the status bar.
const double kAppHeaderHeight = 52;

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
