import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../config/localization/admin_locale_settings.dart';
import '../../config/theme/admin_theme_settings.dart';
import '../../core/di/admin_providers.dart';
import '../../features/admin/auth/data/auth_repository.dart';
import '../../features/admin/auth/presentation/login_screen.dart';
import '../../features/admin/reference_data/data/measurement_unit_repository.dart';
import '../../features/admin/reference_data/data/food_group_repository.dart';
import '../../features/admin/reference_data/data/dish_repository.dart';
import '../../features/admin/reference_data/data/food_item_repository.dart';
import '../../features/admin/reference_data/data/nutrient_repository.dart';
import '../../features/admin/reference_data/data/data_source_repository.dart';
import '../../features/admin/reference_data/data/data_release_repository.dart';
import '../../features/admin/reference_data/data/allergen_repository.dart';
import '../../features/admin/reference_data/domain/food_group.dart';
import '../../features/admin/reference_data/domain/measurement_unit.dart';
import '../../features/admin/reference_data/presentation/measurement_unit_editor_screen.dart';
import '../../features/admin/reference_data/presentation/measurement_unit_import_screen.dart';
import '../../features/admin/reference_data/presentation/measurement_units_screen.dart';
import '../../features/admin/reference_data/presentation/food_group_editor_screen.dart';
import '../../features/admin/reference_data/presentation/food_groups_screen.dart';
import '../../features/admin/reference_data/presentation/dishes_screen.dart';
import '../../features/admin/reference_data/presentation/dish_editor_screen.dart';
import '../../features/admin/reference_data/presentation/food_items_screen.dart';
import '../../features/admin/reference_data/presentation/food_item_editor_screen.dart';
import '../../features/admin/reference_data/presentation/nutrients_screen.dart';
import '../../features/admin/reference_data/presentation/nutrient_editor_screen.dart';
import '../../features/admin/reference_data/presentation/data_sources_screen.dart';
import '../../features/admin/reference_data/presentation/data_source_editor_screen.dart';
import '../../features/admin/reference_data/presentation/data_releases_screen.dart';
import '../../features/admin/reference_data/presentation/data_release_editor_screen.dart';
import '../../features/admin/reference_data/presentation/allergens_screen.dart';
import '../../features/admin/reference_data/presentation/allergen_editor_screen.dart';
import '../../features/admin/governance/data/audit_event_repository.dart';
import '../../features/admin/governance/presentation/audit_events_screen.dart';
import '../../features/admin/governance/presentation/data_release_compare_screen.dart';
import '../../features/admin/governance/presentation/data_release_import_screen.dart';
import '../../features/admin/governance/presentation/review_queue_screen.dart';
import '../../features/admin/team/data/team_account_repository.dart';
import '../../features/admin/team/presentation/team_accounts_screen.dart';
import '../../features/admin/medical/data/health_indicator_repository.dart';
import '../../features/admin/medical/domain/health_indicator.dart';
import '../../features/admin/medical/presentation/health_indicator_editor_screen.dart';
import '../../features/admin/medical/presentation/health_indicators_screen.dart';
import '../../features/admin/medical/data/health_condition_repository.dart';
import '../../features/admin/medical/domain/health_condition.dart';
import '../../features/admin/medical/presentation/health_conditions_screen.dart';
import '../../features/admin/medical/presentation/health_condition_editor_screen.dart';
import '../../features/admin/medical/presentation/disease_stage_editor_screen.dart';
import '../../features/admin/recipes/data/recipe_repository.dart';
import '../../features/admin/recipes/presentation/recipes_screen.dart';
import '../../features/admin/recipes/presentation/recipe_editor_screen.dart';
import '../../features/admin/criteria/data/criteria_repository.dart';
import '../../features/admin/criteria/presentation/criteria_editor_screen.dart';
import '../../features/admin/criteria/presentation/criteria_screen.dart';
import '../../features/admin/criteria/presentation/criteria_test_bench_screen.dart';
import '../../features/admin/reference_data/domain/dish.dart';
import '../../features/admin/reference_data/domain/food_item.dart';
import '../../features/admin/reference_data/domain/nutrient.dart';
import '../../features/admin/reference_data/domain/data_source.dart';
import '../../features/admin/reference_data/domain/allergen.dart';
import '../../features/admin/reference_data/domain/data_release.dart';
import 'admin_navigation_shell.dart';

class AdminRouter {
  AdminRouter({
    required this.providers,
    required this.themeSettings,
    required this.localeSettings,
  });

  final AdminProviders providers;
  final AdminThemeSettingsController themeSettings;
  final AdminLocaleSettingsController localeSettings;

  late final GoRouter router = GoRouter(
    redirect: (context, state) async {
      final token = await providers.sessionStore.readToken();
      final isAuthenticated = token != null && token.isNotEmpty;
      final isLoginRoute = state.uri.path == '/login';

      if (!isAuthenticated && !isLoginRoute) {
        return '/login';
      }
      if (isAuthenticated && isLoginRoute) {
        return '/';
      }
      return null;
    },
    routes: [
      ShellRoute(
        builder: (context, state, child) => AdminNavigationShell(
          themeSettings: themeSettings,
          localeSettings: localeSettings,
          providers: providers,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const SizedBox.shrink(),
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
            path: '/food-groups',
            builder: (context, state) => FoodGroupsScreen(
              repository: FoodGroupRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/dishes',
            builder: (context, state) => DishesScreen(
              repository: DishRepository(apiConsumer: providers.apiConsumer),
            ),
          ),
          GoRoute(
            path: '/recipes',
            builder: (context, state) => RecipesScreen(
              repository: RecipeRepository(apiConsumer: providers.apiConsumer),
            ),
          ),
          GoRoute(
            path: '/recipes/new',
            builder: (context, state) => RecipeEditorScreen(
              repository: RecipeRepository(apiConsumer: providers.apiConsumer),
              apiConsumer: providers.apiConsumer,
            ),
          ),
          GoRoute(
            path: '/recipes/:recipeId/edit',
            builder: (context, state) => RecipeEditorScreen(
              repository: RecipeRepository(apiConsumer: providers.apiConsumer),
              apiConsumer: providers.apiConsumer,
              recipeId: int.parse(state.pathParameters['recipeId']!),
            ),
          ),
          GoRoute(
            path: '/criteria/test-bench',
            builder: (context, state) => CriteriaTestBenchScreen(
              apiConsumer: providers.apiConsumer,
            ),
          ),
          GoRoute(
            path: '/criteria',
            builder: (context, state) => CriteriaScreen(
              repository: CriteriaRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/criteria/nutrient/new',
            builder: (context, state) => CriteriaEditorScreen(
              kind: CriterionKind.nutrient,
              repository: CriteriaRepository(
                apiConsumer: providers.apiConsumer,
              ),
              releaseRepository: DataReleaseRepository(
                apiConsumer: providers.apiConsumer,
              ),
              nutrientRepository: NutrientRepository(
                apiConsumer: providers.apiConsumer,
              ),
              healthIndicatorRepository: HealthIndicatorRepository(
                apiConsumer: providers.apiConsumer,
              ),
              healthConditionRepository: HealthConditionRepository(
                apiConsumer: providers.apiConsumer,
              ),
              stageRepository: DiseaseStageRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/criteria/nutrient/:criterionId/edit',
            builder: (context, state) => CriteriaEditorScreen(
              kind: CriterionKind.nutrient,
              repository: CriteriaRepository(
                apiConsumer: providers.apiConsumer,
              ),
              releaseRepository: DataReleaseRepository(
                apiConsumer: providers.apiConsumer,
              ),
              nutrientRepository: NutrientRepository(
                apiConsumer: providers.apiConsumer,
              ),
              healthIndicatorRepository: HealthIndicatorRepository(
                apiConsumer: providers.apiConsumer,
              ),
              healthConditionRepository: HealthConditionRepository(
                apiConsumer: providers.apiConsumer,
              ),
              stageRepository: DiseaseStageRepository(
                apiConsumer: providers.apiConsumer,
              ),
              nutrientCriterionId: int.parse(
                state.pathParameters['criterionId']!,
              ),
            ),
          ),
          GoRoute(
            path: '/criteria/indicator/new',
            builder: (context, state) => CriteriaEditorScreen(
              kind: CriterionKind.indicator,
              repository: CriteriaRepository(
                apiConsumer: providers.apiConsumer,
              ),
              releaseRepository: DataReleaseRepository(
                apiConsumer: providers.apiConsumer,
              ),
              nutrientRepository: NutrientRepository(
                apiConsumer: providers.apiConsumer,
              ),
              healthIndicatorRepository: HealthIndicatorRepository(
                apiConsumer: providers.apiConsumer,
              ),
              healthConditionRepository: HealthConditionRepository(
                apiConsumer: providers.apiConsumer,
              ),
              stageRepository: DiseaseStageRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/criteria/indicator/:criterionId/edit',
            builder: (context, state) => CriteriaEditorScreen(
              kind: CriterionKind.indicator,
              repository: CriteriaRepository(
                apiConsumer: providers.apiConsumer,
              ),
              releaseRepository: DataReleaseRepository(
                apiConsumer: providers.apiConsumer,
              ),
              nutrientRepository: NutrientRepository(
                apiConsumer: providers.apiConsumer,
              ),
              healthIndicatorRepository: HealthIndicatorRepository(
                apiConsumer: providers.apiConsumer,
              ),
              healthConditionRepository: HealthConditionRepository(
                apiConsumer: providers.apiConsumer,
              ),
              stageRepository: DiseaseStageRepository(
                apiConsumer: providers.apiConsumer,
              ),
              indicatorCriterionId: int.parse(
                state.pathParameters['criterionId']!,
              ),
            ),
          ),
          GoRoute(
            path: '/food-items',
            builder: (context, state) => FoodItemsScreen(
              repository: FoodItemRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/nutrients',
            builder: (context, state) => NutrientsScreen(
              repository: NutrientRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/health-indicators',
            builder: (context, state) => HealthIndicatorsScreen(
              repository: HealthIndicatorRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/health-indicators/new',
            builder: (context, state) => HealthIndicatorEditorScreen(
              repository: HealthIndicatorRepository(
                apiConsumer: providers.apiConsumer,
              ),
              unitRepository: MeasurementUnitRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/health-indicators/edit',
            builder: (context, state) => HealthIndicatorEditorScreen(
              repository: HealthIndicatorRepository(
                apiConsumer: providers.apiConsumer,
              ),
              unitRepository: MeasurementUnitRepository(
                apiConsumer: providers.apiConsumer,
              ),
              indicator: state.extra as HealthIndicator?,
            ),
          ),
          GoRoute(
            path: '/health-conditions',
            builder: (context, state) => HealthConditionsScreen(
              conditionRepository: HealthConditionRepository(
                apiConsumer: providers.apiConsumer,
              ),
              stageRepository: DiseaseStageRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/health-conditions/new',
            builder: (context, state) => HealthConditionEditorScreen(
              repository: HealthConditionRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/health-conditions/edit',
            builder: (context, state) => HealthConditionEditorScreen(
              repository: HealthConditionRepository(
                apiConsumer: providers.apiConsumer,
              ),
              condition: state.extra as HealthCondition?,
            ),
          ),
          GoRoute(
            path: '/disease-stages/new',
            builder: (context, state) => DiseaseStageEditorScreen(
              repository: DiseaseStageRepository(
                apiConsumer: providers.apiConsumer,
              ),
              conditionRepository: HealthConditionRepository(
                apiConsumer: providers.apiConsumer,
              ),
              sourceRepository: DataSourceRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/disease-stages/edit',
            builder: (context, state) => DiseaseStageEditorScreen(
              repository: DiseaseStageRepository(
                apiConsumer: providers.apiConsumer,
              ),
              conditionRepository: HealthConditionRepository(
                apiConsumer: providers.apiConsumer,
              ),
              sourceRepository: DataSourceRepository(
                apiConsumer: providers.apiConsumer,
              ),
              stage: state.extra as DiseaseStage?,
            ),
          ),
          GoRoute(
            path: '/data-sources',
            builder: (context, state) => DataSourcesScreen(
              repository: DataSourceRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/data-sources/new',
            builder: (context, state) => DataSourceEditorScreen(
              repository: DataSourceRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/data-sources/edit',
            builder: (context, state) => DataSourceEditorScreen(
              repository: DataSourceRepository(
                apiConsumer: providers.apiConsumer,
              ),
              source: state.extra as DataSource?,
            ),
          ),
          GoRoute(
            path: '/allergens',
            builder: (context, state) => AllergensScreen(
              repository: AllergenRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/allergens/new',
            builder: (context, state) => AllergenEditorScreen(
              repository: AllergenRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/allergens/edit',
            builder: (context, state) => AllergenEditorScreen(
              repository: AllergenRepository(
                apiConsumer: providers.apiConsumer,
              ),
              allergen: state.extra as Allergen?,
            ),
          ),
          GoRoute(
            path: '/team',
            builder: (context, state) => TeamAccountsScreen(
              repository: TeamAccountRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/review-queue',
            builder: (context, state) => ReviewQueueScreen(
              repository: DataReleaseRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/data-releases/import',
            builder: (context, state) => DataReleaseImportScreen(
              repository: DataReleaseRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/data-releases/compare',
            builder: (context, state) => DataReleaseCompareScreen(
              repository: DataReleaseRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/data-releases',
            builder: (context, state) => DataReleasesScreen(
              repository: DataReleaseRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/data-releases/new',
            builder: (context, state) => DataReleaseEditorScreen(
              repository: DataReleaseRepository(
                apiConsumer: providers.apiConsumer,
              ),
              sourceRepository: DataSourceRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/data-releases/edit',
            builder: (context, state) => DataReleaseEditorScreen(
              repository: DataReleaseRepository(
                apiConsumer: providers.apiConsumer,
              ),
              sessionStore: providers.sessionStore,
              sourceRepository: DataSourceRepository(
                apiConsumer: providers.apiConsumer,
              ),
              release: state.extra as DataRelease?,
            ),
          ),
          GoRoute(
            path: '/audit-events',
            builder: (context, state) => AuditEventsScreen(
              repository: AuditEventRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/nutrients/new',
            builder: (context, state) => NutrientEditorScreen(
              repository: NutrientRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/nutrients/edit',
            builder: (context, state) => NutrientEditorScreen(
              repository: NutrientRepository(
                apiConsumer: providers.apiConsumer,
              ),
              nutrient: state.extra as Nutrient?,
            ),
          ),
          GoRoute(
            path: '/food-items/new',
            builder: (context, state) => FoodItemEditorScreen(
              repository: FoodItemRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/food-items/edit',
            builder: (context, state) => FoodItemEditorScreen(
              repository: FoodItemRepository(
                apiConsumer: providers.apiConsumer,
              ),
              item: state.extra as FoodItem?,
            ),
          ),
          GoRoute(
            path: '/dishes/new',
            builder: (context, state) => DishEditorScreen(
              repository: DishRepository(apiConsumer: providers.apiConsumer),
            ),
          ),
          GoRoute(
            path: '/dishes/edit',
            builder: (context, state) => DishEditorScreen(
              repository: DishRepository(apiConsumer: providers.apiConsumer),
              dish: state.extra as Dish?,
            ),
          ),
          GoRoute(
            path: '/food-groups/new',
            builder: (context, state) => FoodGroupEditorScreen(
              repository: FoodGroupRepository(
                apiConsumer: providers.apiConsumer,
              ),
            ),
          ),
          GoRoute(
            path: '/food-groups/edit',
            builder: (context, state) => FoodGroupEditorScreen(
              repository: FoodGroupRepository(
                apiConsumer: providers.apiConsumer,
              ),
              group: state.extra as FoodGroup?,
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
      ),
    ],
  );
}
