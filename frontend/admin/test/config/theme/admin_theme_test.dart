import 'package:admin/config/theme/admin_theme.dart';
import 'package:admin/config/theme/admin_color_palette.dart';
import 'package:admin/config/theme/admin_tokens.dart';
import 'package:admin/shared/widgets/admin/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrastRatio(Color first, Color second) {
  final firstLuminance = first.computeLuminance();
  final secondLuminance = second.computeLuminance();
  final lighter = firstLuminance > secondLuminance
      ? firstLuminance
      : secondLuminance;
  final darker = firstLuminance > secondLuminance
      ? secondLuminance
      : firstLuminance;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('light and dark themes share accessible Material 3 control styling', () {
    final themes = [
      for (final palette in AdminColorPalette.values)
        for (final brightness in Brightness.values)
          AdminTheme.forPalette(brightness, palette),
    ];
    for (final theme in themes) {
      expect(theme.useMaterial3, isTrue);
      expect(theme.cardTheme.shape, isA<RoundedRectangleBorder>());
      expect(theme.inputDecorationTheme.filled, isTrue);
      expect(
        _contrastRatio(theme.colorScheme.primary, theme.colorScheme.onPrimary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(
          theme.colorScheme.primaryContainer,
          theme.colorScheme.onPrimaryContainer,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(
          theme.colorScheme.secondary,
          theme.colorScheme.onSecondary,
        ),
        greaterThanOrEqualTo(4.5),
      );
    }

    expect(AdminTheme.light.colorScheme.primary, AdminTokens.primary);
    expect(AdminTheme.dark.colorScheme.primary, AdminTokens.primaryOnDark);
    expect(AdminTheme.light.brightness, Brightness.light);
    expect(AdminTheme.dark.brightness, Brightness.dark);
    expect(
      AdminTheme.forPalette(
        Brightness.light,
        AdminColorPalette.ocean,
      ).colorScheme.primary,
      isNot(AdminTheme.light.colorScheme.primary),
    );
  });

  testWidgets('status badges show both an icon and status text', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AdminTheme.light,
        home: const Scaffold(
          body: AdminStatusBadge(
            label: 'Published',
            icon: Icons.check_circle_outline,
            tone: AdminStatusTone.success,
          ),
        ),
      ),
    );

    expect(find.text('Published'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
  });
}
