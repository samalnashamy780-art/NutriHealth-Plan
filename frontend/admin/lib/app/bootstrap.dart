import 'package:flutter/widgets.dart';

import '../core/di/admin_providers.dart';
import 'admin/admin_app.dart';

void bootstrap() {
  WidgetsFlutterBinding.ensureInitialized();
  final providers = AdminProviders.create(
    apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
    accessToken: const String.fromEnvironment('API_ACCESS_TOKEN'),
  );
  runApp(AdminApp(providers: providers));
}
