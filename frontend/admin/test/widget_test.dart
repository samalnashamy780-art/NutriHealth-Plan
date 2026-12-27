import 'package:admin/app/admin/admin_app.dart';
import 'package:admin/config/localization/admin_locale_settings.dart';
import 'package:admin/config/theme/admin_color_palette.dart';
import 'package:admin/config/theme/admin_theme.dart';
import 'package:admin/config/theme/admin_theme_settings.dart';
import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/core/di/admin_providers.dart';
import 'package:admin/core/network/connectivity_contract.dart';
import 'package:admin/core/session/session_ports.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryThemeSettingsStore implements AdminThemeSettingsStore {
  @override
  Future<AdminThemeSettings> load() async => AdminThemeSettings.defaults;

  @override
  Future<void> save(AdminThemeSettings settings) async {}
}

Future<AdminProviders> _authenticatedProviders({
  String role = 'administrator',
}) async {
  final sessionStore = InMemorySessionStore();
  await sessionStore.writeToken('test-token');
  await sessionStore.writeRole(role);
  return AdminProviders(
    apiConsumer: const UnconfiguredApiConsumer(),
    connectivity: const UnconfiguredConnectivity(),
    sessionStore: sessionStore,
  );
}

void main() {
  testWidgets('unauthenticated user is redirected to login screen', (
    tester,
  ) async {
    final themeSettings = AdminThemeSettingsController(
      store: _MemoryThemeSettingsStore(),
    );
    addTearDown(themeSettings.dispose);

    await tester.pumpWidget(
      AdminApp(
        providers: AdminProviders(
          apiConsumer: const UnconfiguredApiConsumer(),
          connectivity: const UnconfiguredConnectivity(),
          sessionStore: InMemorySessionStore(),
        ),
        themeSettings: themeSettings,
        locale: const Locale('ar'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('تسجيل الدخول'), findsWidgets);
    expect(find.text('المكتبة · الأساس'), findsNothing);
  });

  testWidgets('foundation shell renders in English', (tester) async {
    final themeSettings = AdminThemeSettingsController(
      store: _MemoryThemeSettingsStore(),
    );
    addTearDown(themeSettings.dispose);
    final providers = await _authenticatedProviders();

    await tester.pumpWidget(
      AdminApp(
        providers: providers,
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
    final providers = await _authenticatedProviders();

    await tester.pumpWidget(
      AdminApp(
        providers: providers,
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
    final providers = await _authenticatedProviders();

    await tester.pumpWidget(
      AdminApp(
        providers: providers,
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

  testWidgets('language menu switches dynamically between Arabic and English', (
    tester,
  ) async {
    final themeSettings = AdminThemeSettingsController(
      store: _MemoryThemeSettingsStore(),
    );
    final localeSettings = AdminLocaleSettingsController(
      store: InMemoryAdminLocaleSettingsStore(AdminLanguageMode.en),
      mode: AdminLanguageMode.en,
    );
    addTearDown(themeSettings.dispose);
    addTearDown(localeSettings.dispose);
    final providers = await _authenticatedProviders();

    await tester.pumpWidget(
      AdminApp(
        providers: providers,
        themeSettings: themeSettings,
        localeSettings: localeSettings,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nutrition Platform Administration'), findsOneWidget);
    expect(find.text('Library · Foundation'), findsOneWidget);

    await tester.tap(find.byTooltip('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    expect(find.text('إدارة منصة التغذية'), findsOneWidget);
    expect(find.text('المكتبة · الأساس'), findsOneWidget);
  });

  testWidgets('sidebar hides audit log for data_editor role', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final providers = await _authenticatedProviders(role: 'data_editor');
    final themeSettings = AdminThemeSettingsController(
      store: _MemoryThemeSettingsStore(),
    );
    addTearDown(themeSettings.dispose);

    await tester.pumpWidget(
      AdminApp(
        providers: providers,
        themeSettings: themeSettings,
        locale: const Locale('ar'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('محرر البيانات'), findsOneWidget);
    expect(find.text('سجل التدقيق'), findsNothing);
    expect(find.text('تسجيل الخروج'), findsOneWidget);
  });
}
