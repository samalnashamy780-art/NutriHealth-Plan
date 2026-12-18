import 'package:go_router/go_router.dart';

import '../../core/di/admin_providers.dart';
import 'admin_navigation_shell.dart';

class AdminRouter {
  AdminRouter({required this.providers});

  final AdminProviders providers;

  late final GoRouter router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const AdminNavigationShell(),
      ),
    ],
  );
}
