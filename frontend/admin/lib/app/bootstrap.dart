import 'package:flutter/widgets.dart';

import '../core/di/admin_providers.dart';
import 'admin/admin_app.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final providers = AdminProviders.create(
    apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
    accessToken: const String.fromEnvironment('API_ACCESS_TOKEN'),
  );
  final storedToken = await providers.sessionStore.readToken();
  if (storedToken != null) {
    providers.apiConsumer.setAccessToken(storedToken);
  }
  runApp(AdminApp(providers: providers));
}
