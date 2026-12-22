import 'package:flutter/material.dart';

import 'admin_color_palette.dart';
import 'admin_tokens.dart';

abstract final class AdminTheme {
  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  static ThemeData forPalette(
    Brightness brightness,
    AdminColorPalette palette,
  ) {
    return _build(brightness, palette);
  }

  static ThemeData _build(
    Brightness brightness, [
    AdminColorPalette palette = AdminColorPalette.forest,
  ]) {
    final isDark = brightness == Brightness.dark;
    final isForest = palette == AdminColorPalette.forest;
    final generated = ColorScheme.fromSeed(
      seedColor: isForest
          ? (isDark ? AdminTokens.primaryOnDark : AdminTokens.primary)
          : palette.seedColor,
      brightness: brightness,
    );
    final primary = isForest
        ? (isDark ? AdminTokens.primaryOnDark : AdminTokens.primary)
        : generated.primary;
    final surface = isDark ? AdminTokens.surfaceDark : AdminTokens.surface;
    final background = isDark
        ? AdminTokens.backgroundDark
        : AdminTokens.backgroundLight;
    final border = isDark ? AdminTokens.borderDark : AdminTokens.borderLight;
    final foreground = isDark
        ? AdminTokens.textOnDark
        : AdminTokens.textPrimary;
    final colorScheme = generated.copyWith(
      primary: primary,
      onPrimary: isForest
          ? (isDark ? AdminTokens.onPrimaryDark : Colors.white)
          : generated.onPrimary,
      primaryContainer: isForest
          ? (isDark
                ? AdminTokens.primaryContainerDark
                : AdminTokens.primaryContainerLight)
          : generated.primaryContainer,
      onPrimaryContainer: isForest
          ? (isDark
                ? AdminTokens.primaryContainerTextDark
                : AdminTokens.primaryDark)
          : generated.onPrimaryContainer,
      secondary: isForest
          ? (isDark ? AdminTokens.accentOnDark : AdminTokens.accent)
          : generated.secondary,
      onSecondary: isForest
          ? (isDark ? AdminTokens.onAccentDark : Colors.white)
          : generated.onSecondary,
      surface: surface,
      onSurface: foreground,
      onSurfaceVariant: isDark
          ? AdminTokens.textMutedDark
          : AdminTokens.textSecondary,
      outline: isDark ? AdminTokens.borderStrongDark : AdminTokens.borderStrong,
      outlineVariant: border,
      error: isDark ? AdminTokens.errorOnDark : AdminTokens.error,
      onError: isDark ? AdminTokens.onErrorDark : Colors.white,
    );
    final primaryContainer = colorScheme.primaryContainer;
    final textTheme = _textTheme(foreground);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      brightness: brightness,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: foreground,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminTokens.radiusCard),
          side: BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AdminTokens.spacingMd,
          vertical: AdminTokens.spacingSm,
        ),
        border: _inputBorder(border),
        enabledBorder: _inputBorder(border),
        focusedBorder: _inputBorder(primary, width: 1.5),
        errorBorder: _inputBorder(colorScheme.error),
        focusedErrorBorder: _inputBorder(colorScheme.error, width: 1.5),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: _buttonStyle(
          textTheme: textTheme,
          backgroundColor: primary,
          foregroundColor: colorScheme.onPrimary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: _buttonStyle(
          textTheme: textTheme,
          backgroundColor: primary,
          foregroundColor: colorScheme.onPrimary,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _buttonStyle(
          textTheme: textTheme,
          foregroundColor: primary,
          side: BorderSide(color: primary.withValues(alpha: 0.62)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: _buttonStyle(textTheme: textTheme, foregroundColor: primary),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark
            ? AdminTokens.surfaceRaisedDark
            : AdminTokens.surfaceSubtle,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminTokens.radiusDialog),
          side: BorderSide(
            color:
                (isDark
                        ? AdminTokens.borderStrongDark
                        : AdminTokens.borderStrong)
                    .withValues(alpha: 0.7),
          ),
        ),
        titleTextStyle: textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: textTheme.bodyMedium,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AdminTokens.spacingLg,
          vertical: AdminTokens.spacingLg,
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surface,
        indicatorColor: primaryContainer,
        selectedIconTheme: IconThemeData(color: colorScheme.onPrimaryContainer),
        selectedLabelTextStyle: textTheme.labelLarge?.copyWith(
          color: colorScheme.onSurface,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: isDark
              ? AdminTokens.surfaceRaisedDark
              : AdminTokens.textPrimary,
          borderRadius: BorderRadius.circular(AdminTokens.radiusInput),
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: Colors.white),
      ),
    );
  }

  static TextTheme _textTheme(Color foreground) {
    return const TextTheme(
      displayLarge: TextStyle(
        fontSize: 32,
        height: 1.2,
        fontWeight: FontWeight.w700,
      ),
      displayMedium: TextStyle(
        fontSize: 28,
        height: 1.2,
        fontWeight: FontWeight.w700,
      ),
      headlineLarge: TextStyle(
        fontSize: 24,
        height: 1.25,
        fontWeight: FontWeight.w700,
      ),
      headlineMedium: TextStyle(
        fontSize: 20,
        height: 1.3,
        fontWeight: FontWeight.w600,
      ),
      headlineSmall: TextStyle(
        fontSize: 18,
        height: 1.3,
        fontWeight: FontWeight.w600,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        height: 1.35,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 1.4,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 1.5),
      bodyMedium: TextStyle(fontSize: 14, height: 1.45),
      bodySmall: TextStyle(fontSize: 12, height: 1.4),
      labelLarge: TextStyle(
        fontSize: 14,
        height: 1.3,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        height: 1.3,
        fontWeight: FontWeight.w600,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        height: 1.3,
        fontWeight: FontWeight.w600,
      ),
    ).apply(bodyColor: foreground, displayColor: foreground);
  }

  static ButtonStyle _buttonStyle({
    required TextTheme textTheme,
    Color? backgroundColor,
    Color? foregroundColor,
    BorderSide? side,
    double? elevation,
  }) {
    return ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AdminTokens.spacingLg),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminTokens.radiusInput),
        ),
      ),
      textStyle: WidgetStatePropertyAll(
        textTheme.labelLarge?.copyWith(inherit: false),
      ),
      backgroundColor: backgroundColor == null
          ? null
          : WidgetStatePropertyAll(backgroundColor),
      foregroundColor: foregroundColor == null
          ? null
          : WidgetStatePropertyAll(foregroundColor),
      side: side == null ? null : WidgetStatePropertyAll(side),
      elevation: elevation == null ? null : WidgetStatePropertyAll(elevation),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AdminTokens.radiusInput),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
