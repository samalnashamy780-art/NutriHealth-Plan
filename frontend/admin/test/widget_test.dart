import 'package:admin/app/admin/admin_app.dart';
import 'package:admin/config/theme/admin_color_palette.dart';
import 'package:admin/config/theme/admin_theme.dart';
import 'package:admin/config/theme/admin_theme_settings.dart';
import 'package:admin/core/di/admin_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryThemeSettingsStore implements AdminThemeSettingsStore {
  @override
  Future<AdminThemeSettings> load() async => AdminThemeSettings.defaults;

  @override
  Future<void> save(AdminThemeSettings settings) async {}
}

void main() {
  testWidgets('foundation shell renders in English', (tester) async {
    final themeSettings = AdminThemeSettingsController(
      store: _MemoryThemeSettingsStore(),
    );
    addTearDown(themeSettings.dispose);
    await tester.pumpWidget(
      AdminApp(
        providers: AdminProviders.create(),
        themeSettings: themeSettings,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nutrition Platform Administration'), findsOneWidget);
    expect(find.text('Administration foundation'), findsWidgets);
  });

  testWidgets('foundation shell renders in Arabic', (tester) async {
    final themeSettings = AdminThemeSettingsController(
      store: _MemoryThemeSettingsStore(),
    );
    addTearDown(themeSettings.dispose);
    await tester.pumpWidget(
      AdminApp(
        providers: AdminProviders.create(),
        themeSettings: themeSettings,
        locale: const Locale('ar'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('إدارة منصة التغذية'), findsOneWidget);
    expect(find.text('أساس تطبيق الإدارة'), findsWidgets);
    await tester.tap(find.byTooltip('المظهر والألوان'));
    await tester.pumpAndSettle();
    expect(find.text('حسب النظام'), findsOneWidget);
    expect(find.text('لوحة الألوان'), findsOneWidget);
    expect(find.text('المحيط'), findsOneWidget);
  });

  testWidgets('appearance controls switch brightness and palette', (
    tester,
  ) async {
    final themeSettings = AdminThemeSettingsController(
      store: _MemoryThemeSettingsStore(),
    );
    addTearDown(themeSettings.dispose);
    await tester.pumpWidget(
      AdminApp(
        providers: AdminProviders.create(),
        themeSettings: themeSettings,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();

    ThemeData currentTheme() =>
        Theme.of(tester.element(find.text('Administration foundation').first));

    expect(currentTheme().brightness, Brightness.light);
    await tester.tap(find.byTooltip('Appearance and colors'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(currentTheme().brightness, Brightness.dark);

    await tester.tap(find.text('Ocean'));
    await tester.pumpAndSettle();
    expect(
      currentTheme().colorScheme.primary,
      AdminTheme.forPalette(
        Brightness.dark,
        AdminColorPalette.ocean,
      ).colorScheme.primary,
    );
  });
}
