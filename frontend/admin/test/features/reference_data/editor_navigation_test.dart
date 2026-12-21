import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/reference_data/data/dish_repository.dart';
import 'package:admin/features/admin/reference_data/data/food_group_repository.dart';
import 'package:admin/features/admin/reference_data/data/measurement_unit_repository.dart';
import 'package:admin/features/admin/reference_data/domain/dish.dart';
import 'package:admin/features/admin/reference_data/domain/food_group.dart';
import 'package:admin/features/admin/reference_data/domain/measurement_unit.dart';
import 'package:admin/features/admin/reference_data/presentation/dish_editor_screen.dart';
import 'package:admin/features/admin/reference_data/presentation/dishes_screen.dart';
import 'package:admin/features/admin/reference_data/presentation/food_group_editor_screen.dart';
import 'package:admin/features/admin/reference_data/presentation/food_groups_screen.dart';
import 'package:admin/features/admin/reference_data/presentation/measurement_unit_editor_screen.dart';
import 'package:admin/features/admin/reference_data/presentation/measurement_unit_import_screen.dart';
import 'package:admin/features/admin/reference_data/presentation/measurement_units_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

typedef _ResponseHandler = ApiResponse Function(ApiRequest request);

class _FixtureApiConsumer implements ApiConsumer {
  _FixtureApiConsumer(this._responseHandler);

  final _ResponseHandler _responseHandler;
  final requests = <ApiRequest>[];

  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    requests.add(request);
    return _responseHandler(request);
  }
}

void main() {
  testWidgets('dish create cancel and save return to the list', (tester) async {
    var saved = false;
    final dishJson = <String, dynamic>{
      'dish_id': 1,
      'dish_code': null,
      'name_ar': 'طبق تجريبي',
      'name_en': null,
      'description': null,
      'is_active': true,
      'rating_count': 0,
      'rating_sum': 0,
      'rating_average': null,
    };
    final api = _FixtureApiConsumer((request) {
      if (request.method == 'POST') {
        saved = true;
        return ApiResponse(statusCode: 201, body: {'data': dishJson});
      }
      if (request.method == 'PATCH') {
        dishJson['name_ar'] = 'طبق معدل';
        return ApiResponse(statusCode: 200, body: {'data': dishJson});
      }
      return ApiResponse(
        statusCode: 200,
        body: {
          'data': saved ? [dishJson] : [],
        },
      );
    });
    final repository = DishRepository(apiConsumer: api);
    final router = GoRouter(
      initialLocation: '/dishes',
      routes: [
        GoRoute(
          path: '/dishes',
          builder: (_, _) => DishesScreen(repository: repository),
        ),
        GoRoute(
          path: '/dishes/new',
          builder: (_, _) => DishEditorScreen(repository: repository),
        ),
        GoRoute(
          path: '/dishes/edit',
          builder: (_, state) => DishEditorScreen(
            repository: repository,
            dish: state.extra as Dish?,
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('No dishes'), findsOneWidget);

    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), 'طبق تجريبي');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('طبق تجريبي'), findsOneWidget);
    expect(
      api.requests.where((request) => request.method == 'POST'),
      hasLength(1),
    );

    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), 'طبق معدل');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('طبق معدل'), findsOneWidget);
    expect(
      api.requests.where((request) => request.method == 'PATCH'),
      hasLength(1),
    );
  });

  testWidgets('food group create cancel and save return to the list', (
    tester,
  ) async {
    var saved = false;
    final groupJson = <String, dynamic>{
      'food_group_id': 1,
      'parent_group_id': null,
      'group_code': 'TEST_GROUP',
      'name_ar': 'مجموعة تجريبية',
      'name_en': null,
      'description': null,
      'display_order': 0,
      'is_active': true,
    };
    final api = _FixtureApiConsumer((request) {
      if (request.method == 'POST') {
        saved = true;
        return ApiResponse(statusCode: 201, body: {'data': groupJson});
      }
      if (request.method == 'PATCH') {
        groupJson['name_ar'] = 'مجموعة معدلة';
        return ApiResponse(statusCode: 200, body: {'data': groupJson});
      }
      return ApiResponse(
        statusCode: 200,
        body: {
          'data': saved ? [groupJson] : [],
        },
      );
    });
    final repository = FoodGroupRepository(apiConsumer: api);
    final router = GoRouter(
      initialLocation: '/food-groups',
      routes: [
        GoRoute(
          path: '/food-groups',
          builder: (_, _) => FoodGroupsScreen(repository: repository),
        ),
        GoRoute(
          path: '/food-groups/new',
          builder: (_, _) => FoodGroupEditorScreen(repository: repository),
        ),
        GoRoute(
          path: '/food-groups/edit',
          builder: (_, state) => FoodGroupEditorScreen(
            repository: repository,
            group: state.extra as FoodGroup?,
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('No food groups'), findsOneWidget);

    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'TEST_GROUP');
    await tester.enterText(find.byType(TextFormField).at(1), 'مجموعة تجريبية');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('مجموعة تجريبية'), findsOneWidget);
    expect(
      api.requests.where((request) => request.method == 'POST'),
      hasLength(1),
    );

    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), 'مجموعة معدلة');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('مجموعة معدلة'), findsOneWidget);
    expect(
      api.requests.where((request) => request.method == 'PATCH'),
      hasLength(1),
    );
  });

  testWidgets('measurement unit create cancel and save return to the list', (
    tester,
  ) async {
    var saved = false;
    final unitJson = <String, dynamic>{
      'unit_id': 1,
      'unit_code': 'kg',
      'name_ar': 'كيلوجرام',
      'name_en': null,
      'symbol': 'kg',
      'dimension': 'mass',
      'factor_to_base': '1000.00000000',
      'base_unit_code': 'g',
      'is_active': true,
    };
    final api = _FixtureApiConsumer((request) {
      if (request.method == 'POST') {
        saved = true;
        return ApiResponse(statusCode: 201, body: {'data': unitJson});
      }
      if (request.method == 'PATCH') {
        unitJson['name_ar'] = 'كيلوجرام معدل';
        return ApiResponse(statusCode: 200, body: {'data': unitJson});
      }
      return ApiResponse(
        statusCode: 200,
        body: {
          'data': saved ? [unitJson] : [],
        },
      );
    });
    final repository = MeasurementUnitRepository(apiConsumer: api);
    final router = GoRouter(
      initialLocation: '/measurement-units',
      routes: [
        GoRoute(
          path: '/measurement-units',
          builder: (_, _) => MeasurementUnitsScreen(repository: repository),
        ),
        GoRoute(
          path: '/measurement-units/new',
          builder: (_, _) =>
              MeasurementUnitEditorScreen(repository: repository),
        ),
        GoRoute(
          path: '/measurement-units/edit',
          builder: (_, state) => MeasurementUnitEditorScreen(
            repository: repository,
            unit: state.extra as MeasurementUnit?,
          ),
        ),
        GoRoute(
          path: '/measurement-units/import',
          builder: (_, _) =>
              MeasurementUnitImportScreen(repository: repository),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('No measurement units'), findsOneWidget);

    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'kg');
    await tester.enterText(fields.at(1), 'كيلوجرام');
    await tester.enterText(fields.at(2), 'kg');
    await tester.enterText(fields.at(5), 'g');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('كيلوجرام'), findsOneWidget);
    expect(
      api.requests.where((request) => request.method == 'POST'),
      hasLength(1),
    );

    await tester.tap(find.text('كيلوجرام'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), 'كيلوجرام معدل');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('كيلوجرام معدل'), findsOneWidget);
    expect(
      api.requests.where((request) => request.method == 'PATCH'),
      hasLength(1),
    );
  });
}
