import 'package:flutter/material.dart';

import '../../config/theme/admin_theme.dart';
import '../../core/di/admin_providers.dart';
import 'admin_router.dart';

class AdminApp extends StatelessWidget {
  const AdminApp({required this.providers, super.key});

  final AdminProviders providers;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Nutrition Platform Administration',
      theme: AdminTheme.light,
      darkTheme: AdminTheme.dark,
      routerConfig: AdminRouter(providers: providers).router,
    );
  }
}
