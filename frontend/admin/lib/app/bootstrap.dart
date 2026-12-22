import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/theme/admin_theme_settings.dart';
import '../config/theme/shared_preferences_admin_theme_settings_store.dart';
import '../core/di/admin_providers.dart';
import 'admin/admin_app.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final themeSettings = await AdminThemeSettingsController.load(
    store: SharedPreferencesAdminThemeSettingsStore(preferences),
  );
  final providers = AdminProviders.create(
    apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
    accessToken: const String.fromEnvironment('API_ACCESS_TOKEN'),
  );
  final storedToken = await providers.sessionStore.readToken();
  if (storedToken != null) {
    providers.apiConsumer.setAccessToken(storedToken);
  }
  runApp(AdminApp(providers: providers, themeSettings: themeSettings));
}
