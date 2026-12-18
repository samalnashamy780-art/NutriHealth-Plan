import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../../config/theme/admin_theme.dart';
import '../../core/di/admin_providers.dart';
import 'admin_router.dart';

class AdminApp extends StatelessWidget {
  const AdminApp({required this.providers, this.locale, super.key});

  final AdminProviders providers;
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Nutrition Platform Administration',
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AdminTheme.light,
      darkTheme: AdminTheme.dark,
      routerConfig: AdminRouter(providers: providers).router,
    );
  }
}
