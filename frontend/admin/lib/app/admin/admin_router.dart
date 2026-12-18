import 'package:go_router/go_router.dart';

import '../../core/di/admin_providers.dart';
import '../../features/admin/auth/data/auth_repository.dart';
import '../../features/admin/auth/presentation/login_screen.dart';
import '../../features/admin/reference_data/data/measurement_unit_repository.dart';
import '../../features/admin/reference_data/domain/measurement_unit.dart';
import '../../features/admin/reference_data/presentation/measurement_unit_editor_screen.dart';
import '../../features/admin/reference_data/presentation/measurement_unit_import_screen.dart';
import '../../features/admin/reference_data/presentation/measurement_units_screen.dart';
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
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginScreen(
          repository: AuthRepository(
            apiConsumer: providers.apiConsumer,
            sessionStore: providers.sessionStore,
          ),
        ),
      ),
      GoRoute(
        path: '/measurement-units',
        builder: (context, state) => MeasurementUnitsScreen(
          repository: MeasurementUnitRepository(
            apiConsumer: providers.apiConsumer,
          ),
        ),
      ),
      GoRoute(
        path: '/measurement-units/new',
        builder: (context, state) => MeasurementUnitEditorScreen(
          repository: MeasurementUnitRepository(
            apiConsumer: providers.apiConsumer,
          ),
        ),
      ),
      GoRoute(
        path: '/measurement-units/edit',
        builder: (context, state) => MeasurementUnitEditorScreen(
          repository: MeasurementUnitRepository(
            apiConsumer: providers.apiConsumer,
          ),
          unit: state.extra as MeasurementUnit?,
        ),
      ),
      GoRoute(
        path: '/measurement-units/import',
        builder: (context, state) => MeasurementUnitImportScreen(
          repository: MeasurementUnitRepository(
            apiConsumer: providers.apiConsumer,
          ),
        ),
      ),
    ],
  );
}
