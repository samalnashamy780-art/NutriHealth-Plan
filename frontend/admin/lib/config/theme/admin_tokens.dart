import 'package:flutter/material.dart';

abstract final class AdminTokens {
  static const primary = Color(0xFF2F6B4F);
  static const primaryDark = Color(0xFF1F4A37);
  static const primaryOnDark = Color(0xFF8DC9AA);
  static const onPrimaryDark = Color(0xFF14382A);
  static const primaryContainerLight = Color(0xFFE5F0E9);
  static const primaryContainerDark = Color(0xFF294B3B);
  static const primaryContainerTextDark = Color(0xFFD1EBDD);
  static const accent = Color(0xFF9A5E36);
  static const accentOnDark = Color(0xFFE7B18D);
  static const onAccentDark = Color(0xFF3D2415);

  static const backgroundLight = Color(0xFFF6F8FA);
  static const backgroundDark = Color(0xFF101820);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceDark = Color(0xFF17202A);
  static const surfaceSubtle = Color(0xFFF0F3F5);
  static const surfaceRaisedDark = Color(0xFF202B36);
  static const textPrimary = Color(0xFF1F2328);
  static const textSecondary = Color(0xFF59636E);
  static const textMutedDark = Color(0xFFB8C2CC);
  static const textOnDark = Color(0xFFF4F7FA);
  static const borderLight = Color(0xFFE1E5E9);
  static const borderStrong = Color(0xFFD8DEE4);
  static const borderDark = Color(0xFF2D3945);
  static const borderStrongDark = Color(0xFF40505E);

  static const success = Color(0xFF216B45);
  static const successOnDark = Color(0xFFA8D9B9);
  static const successSurface = Color(0xFFE7F4EB);
  static const warning = Color(0xFF824B08);
  static const warningOnDark = Color(0xFFF1C27D);
  static const warningSurface = Color(0xFFFFF2D8);
  static const error = Color(0xFFB42318);
  static const errorOnDark = Color(0xFFFFB4AB);
  static const onErrorDark = Color(0xFF690005);
  static const errorSurface = Color(0xFFFCE8E6);
  static const info = Color(0xFF24647A);
  static const infoOnDark = Color(0xFF9DD7EC);
  static const infoSurface = Color(0xFFE6F3F8);

  static const spacingXxs = 4.0;
  static const spacingXs = 8.0;
  static const spacingSm = 12.0;
  static const spacingMd = 16.0;
  static const spacingLg = 24.0;
  static const spacingXl = 32.0;
  static const spacingXxl = 48.0;

  static const radiusInput = 4.0;
  static const radiusCard = 8.0;
  static const radiusPanel = 12.0;
  static const radiusDialog = 16.0;
  static const radiusPill = 999.0;

  static const breakpointCompact = 600.0;
  static const breakpointTablet = 900.0;
  static const breakpointDesktop = 1200.0;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < breakpointCompact;

  static bool isTablet(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= breakpointCompact && width < breakpointDesktop;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= breakpointDesktop;
}

extension AdminThemeColors on BuildContext {
  Color get adminSurface => Theme.of(this).colorScheme.surface;
  Color get adminBackground => Theme.of(this).scaffoldBackgroundColor;
  Color get adminPrimary => Theme.of(this).colorScheme.primary;
  Color get adminOnPrimary => Theme.of(this).colorScheme.onPrimary;
  Color get adminBorder => Theme.of(this).colorScheme.outlineVariant;
  Color get adminMutedText => Theme.of(this).colorScheme.onSurfaceVariant;
  Color get adminSelection => Theme.of(this).colorScheme.primaryContainer;
}
