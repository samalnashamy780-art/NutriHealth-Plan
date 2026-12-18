import 'package:flutter/widgets.dart';

import '../core/di/admin_providers.dart';
import 'admin/admin_app.dart';

void bootstrap() {
  WidgetsFlutterBinding.ensureInitialized();
  final providers = AdminProviders.create();
  runApp(AdminApp(providers: providers));
}
