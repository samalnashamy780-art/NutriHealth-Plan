import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../../config/localization/admin_locale_settings.dart';
import '../../config/theme/admin_theme_settings.dart';
import '../../config/theme/admin_theme.dart';
import '../../core/di/admin_providers.dart';
import 'admin_router.dart';

class AdminApp extends StatefulWidget {
  const AdminApp({
    required this.providers,
    required this.themeSettings,
    this.localeSettings,
    this.locale,
    super.key,
  });

  final AdminProviders providers;
  final AdminThemeSettingsController themeSettings;
  final AdminLocaleSettingsController? localeSettings;
  final Locale? locale;

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  AdminLocaleSettingsController? _ownedLocaleSettings;

  AdminLocaleSettingsController get _localeSettings =>
      widget.localeSettings ??
      (_ownedLocaleSettings ??= AdminLocaleSettingsController(
        store: InMemoryAdminLocaleSettingsStore(switch (widget
            .locale
            ?.languageCode) {
          'ar' => AdminLanguageMode.ar,
          'en' => AdminLanguageMode.en,
          _ => AdminLanguageMode.system,
        }),
        mode: switch (widget.locale?.languageCode) {
          'ar' => AdminLanguageMode.ar,
          'en' => AdminLanguageMode.en,
          _ => AdminLanguageMode.system,
        },
      ));

  late final AdminRouter _adminRouter = AdminRouter(
    providers: widget.providers,
    themeSettings: widget.themeSettings,
    localeSettings: _localeSettings,
  );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.themeSettings, _localeSettings]),
      builder: (context, _) => MaterialApp.router(
        title: 'Nutrition Platform Administration',
        locale: _localeSettings.flutterLocale ?? widget.locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AdminTheme.forPalette(
          Brightness.light,
          widget.themeSettings.palette,
        ),
        darkTheme: AdminTheme.forPalette(
          Brightness.dark,
          widget.themeSettings.palette,
        ),
        themeMode: switch (widget.themeSettings.mode) {
          AdminThemeMode.system => ThemeMode.system,
          AdminThemeMode.light => ThemeMode.light,
          AdminThemeMode.dark => ThemeMode.dark,
        },
        routerConfig: _adminRouter.router,
      ),
    );
  }

  @override
  void dispose() {
    _adminRouter.router.dispose();
    _ownedLocaleSettings?.dispose();
    super.dispose();
  }
}
