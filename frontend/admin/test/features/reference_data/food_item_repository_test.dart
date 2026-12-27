import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/reference_data/data/food_item_repository.dart';
import 'package:admin/features/admin/reference_data/domain/food_item.dart';
import 'package:admin/features/admin/reference_data/presentation/food_item_editor_screen.dart';
import 'package:admin/features/admin/reference_data/presentation/food_items_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class FixtureApiConsumer implements ApiConsumer {
  final requests = <ApiRequest>[];

  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    requests.add(request);
    final foodAllergen = <String, Object?>{
      'food_allergen_id': 41,
      'food_item_id': 12,
      'allergen_id': 14,
      'allergen': {
        'allergen_id': 14,
        'allergen_code': 'TEST_ALLERGEN',
        'name_ar': 'مسبب اختبار',
        'name_en': 'Test allergen',
        'description': null,
        'is_active': true,
      },
      'presence_type': 'contains',
      'data_release_id': 7,
      'data_release': {
        'data_release_id': 7,
        'version_label': 'draft-v1',
        'release_status': 'draft',
        'data_source': {
          'data_source_id': 5,
          'source_code': 'TEST-SOURCE',
          'source_name': 'Test source',
        },
      },
      'notes': 'Test notes.',
    };
    if (request.path.contains('/food-items/') &&
        request.path.contains('/allergens')) {
      if (request.method == 'DELETE') {
          return const ApiResponse(statusCode: 204, body: null);
      }
      return ApiResponse(
        statusCode: request.method == 'POST' ? 201 : 200,
        body: {
          'data': request.method == 'GET' ? [foodAllergen] : foodAllergen,
        },
      );
    }
    if (request.path.startsWith('/staff/reference/allergens?')) {
      return const ApiResponse(
        statusCode: 200,
        body: {
          'data': [
            {
              'allergen_id': 14,
              'allergen_code': 'TEST_ALLERGEN',
              'name_ar': 'مسبب اختبار',
              'name_en': 'Test allergen',
              'description': null,
              'is_active': true,
            },
          ],
          'meta': {
            'current_page': 1,
            'last_page': 1,
            'total': 1,
            'per_page': 100,
          },
        },
      );
    }
    if (request.path.contains('/nutrient-values')) {
      if (request.method == 'DELETE') {
        return const ApiResponse(statusCode: 204, body: null);
      }
      final value = <String, Object?>{
        'food_nutrient_value_id': 31,
        'food_item_id': 12,
        'nutrient_id': 8,
        'nutrient': {
          'nutrient_id': 8,
          'nutrient_code': 'VITAMIN_C',
          'name_ar': 'فيتامين ج',
          'name_en': 'Vitamin C',
          'nutrient_group': 'vitamin',
          'unit_id': 3,
          'measurement_unit': {
            'unit_id': 3,
            'unit_code': 'MG',
            'name_ar': 'ملليجرام',
            'name_en': 'Milligram',
            'symbol': 'mg',
            'dimension': 'mass',
            'factor_to_base': '0.00100000',
            'base_unit_code': 'g',
            'is_active': true,
          },
          'description': null,
          'is_active': true,
        },
        'food_state': 'raw',
        'nutrient_amount': '0.00000000',
        'basis_g': '100.000',
        'data_release_id': 7,
        'data_release': {
          'data_release_id': 7,
          'version_label': 'draft-v1',
          'release_status': 'draft',
          'data_source': {
            'data_source_id': 5,
            'source_code': 'TEST-SOURCE',
            'source_name': 'Test source',
          },
        },
        'quality_note': null,
      };
      return ApiResponse(
        statusCode: request.method == 'POST' ? 201 : 200,
        body: {
          'data': request.method == 'GET' ? [value] : value,
        },
      );
    }
    if (request.path.startsWith('/staff/reference/nutrients?')) {
      return const ApiResponse(
        statusCode: 200,
        body: {
          'data': [
            {
              'nutrient_id': 8,
              'nutrient_code': 'VITAMIN_C',
              'name_ar': 'فيتامين ج',
              'name_en': 'Vitamin C',
              'nutrient_group': 'vitamin',
              'unit_id': 3,
              'measurement_unit': {
                'unit_id': 3,
                'unit_code': 'MG',
                'name_ar': 'ملليجرام',
                'name_en': 'Milligram',
                'symbol': 'mg',
                'dimension': 'mass',
                'factor_to_base': '0.00100000',
                'base_unit_code': 'g',
                'is_active': true,
              },
              'description': null,
              'is_active': true,
            },
          ],
          'meta': {
            'current_page': 1,
            'last_page': 1,
            'total': 1,
            'per_page': 100,
          },
        },
      );
    }
    if (request.path.endsWith('/lookups')) {
      return const ApiResponse(
        statusCode: 200,
        body: {
          'data': {
            'food_groups': [
              {
                'food_group_id': 4,
                'parent_group_id': null,
                'group_code': 'TEST-GROUP',
                'name_ar': 'مجموعة اختبار',
                'name_en': null,
                'description': null,
                'display_order': 0,
                'is_active': true,
              },
            ],
            'draft_releases': [
              {
                'data_release_id': 7,
                'version_label': 'draft-v1',
                'source_name': 'Test source',
              },
            ],
            'measurement_units': [
              {
                'unit_id': 3,
                'unit_code': 'g',
                'name_ar': 'غرام',
                'name_en': 'Gram',
                'symbol': 'g',
                'dimension': 'mass',
                'factor_to_base': '1.00000000',
                'base_unit_code': 'g',
                'is_active': true,
              },
            ],
          },
        },
      );
    }
    if (request.path.contains('/portions')) {
      if (request.method == 'DELETE') {
        return const ApiResponse(statusCode: 204, body: null);
      }
      final portion = <String, Object?>{
        'food_portion_id': 21,
        'food_item_id': 12,
        'unit_id': 3,
        'measurement_unit': {
          'unit_id': 3,
          'unit_code': 'g',
          'name_ar': 'غرام',
          'symbol': 'g',
          'dimension': 'mass',
        },
        'portion_label_ar': 'حصة اختبارية',
        'portion_label_en': 'Test portion',
        'portion_quantity': '1.0000',
        'food_state': 'raw',
        'grams_equivalent': '100.0000',
        'data_release_id': 7,
        'is_default': request.path.endsWith('/default'),
      };
      return ApiResponse(
        statusCode:
            request.method == 'POST' && request.path.endsWith('/portions')
            ? 201
            : 200,
        body: {
          'data': request.method == 'GET' ? [portion] : portion,
        },
      );
    }
    if (request.path == '/staff/reference/food-items/12' &&
        request.method == 'PATCH') {
      return const ApiResponse(
        statusCode: 200,
        body: {
          'data': {
            'food_item_id': 12,
            'food_code': 'TEST-FOOD',
            'name_ar': 'عنصر اختباري',
            'name_en': null,
            'food_group_id': 4,
            'food_group': {
              'food_group_id': 4,
              'name_ar': 'مجموعة اختبار',
              'name_en': null,
            },
            'description': null,
            'data_release_id': 7,
            'data_release': {
              'data_release_id': 7,
              'version_label': 'draft-v1',
              'release_status': 'draft',
            },
            'is_active': true,
          },
        },
      );
    }
    return const ApiResponse(
      statusCode: 200,
      body: {
        'data': [
          {
            'food_item_id': 12,
            'food_code': 'TEST-FOOD',
            'name_ar': 'عنصر اختباري',
            'name_en': null,
            'food_group_id': 4,
            'food_group': {
              'food_group_id': 4,
              'name_ar': 'مجموعة اختبار',
              'name_en': null,
            },
            'description': null,
            'data_release_id': 7,
            'data_release': {
              'data_release_id': 7,
              'version_label': 'draft-v1',
              'release_status': 'draft',
            },
            'is_active': true,
          },
        ],
      },
    );
  }
}

void main() {
  test('maps food items and their release/group metadata', () async {
    final api = FixtureApiConsumer();
    final items = await FoodItemRepository(apiConsumer: api).list();

    expect(items, hasLength(1));
    expect(items.single.foodCode, 'TEST-FOOD');
    expect(items.single.foodGroupNameAr, 'مجموعة اختبار');
    expect(items.single.dataReleaseVersion, 'draft-v1');
    expect(items.single.releaseStatus, 'draft');
    expect(
      api.requests.single.path,
      '/staff/reference/food-items?per_page=100',
    );
  });

  test('maps draft release and food group lookup options', () async {
    final lookups = await FoodItemRepository(
      apiConsumer: FixtureApiConsumer(),
    ).lookups();

    expect(lookups.foodGroups.single.foodGroupId, 4);
    expect(lookups.draftReleases.single.dataReleaseId, 7);
    expect(lookups.draftReleases.single.sourceName, 'Test source');
    expect(lookups.measurementUnits.single.unitId, 3);
  });

  test('maps food portions and sends nested write requests', () async {
    final api = FixtureApiConsumer();
    final repository = FoodItemRepository(apiConsumer: api);

    final portions = await repository.portions(12);
    expect(portions.single.foodPortionId, 21);
    expect(portions.single.portionQuantity, 1);
    expect(portions.single.measurementUnit.symbol, 'g');

    final payload = <String, Object?>{
      'unit_id': 3,
      'portion_label_ar': 'حصة اختبارية',
      'portion_quantity': 1,
      'food_state': 'raw',
      'grams_equivalent': 100,
    };
    await repository.createPortion(12, payload);
    await repository.setDefaultPortion(12, 21);
    await repository.deletePortion(12, 21);

    expect(api.requests[0].path, '/staff/reference/food-items/12/portions');
    expect(api.requests[1].method, 'POST');
    expect(api.requests[1].path, '/staff/reference/food-items/12/portions');
    expect(
      api.requests[2].path,
      '/staff/reference/food-items/12/portions/21/default',
    );
    expect(api.requests[3].method, 'DELETE');
    expect(
      api.requests[3].path,
      '/staff/reference/food-items/12/portions/21',
    );
  });

  test(
    'maps nutrient values and sends nested nutrient-value requests',
    () async {
      final api = FixtureApiConsumer();
      final repository = FoodItemRepository(apiConsumer: api);

      final values = await repository.nutrientValues(12);
      expect(values.single.foodNutrientValueId, 31);
      expect(values.single.nutrient.nameEn, 'Vitamin C');
      expect(values.single.nutrient.measurementUnit.symbol, 'mg');
      expect(values.single.nutrientAmount, '0.00000000');
      expect(values.single.dataSourceName, 'Test source');
      expect(values.single.dataReleaseVersion, 'draft-v1');

      final nutrients = await repository.activeNutrients();
      expect(nutrients.single.nutrientId, 8);

      await repository.createNutrientValue(12, {
        'nutrient_id': 8,
        'food_state': 'raw',
        'nutrient_amount': '12.5',
        'basis_g': '100',
      });
      await repository.updateNutrientValue(12, 31, {
        'nutrient_amount': '10',
        'basis_g': '100',
      });
      await repository.deleteNutrientValue(12, 31);

      expect(
        api.requests[0].path,
        '/staff/reference/food-items/12/nutrient-values',
      );
      expect(
        api.requests[1].path,
        '/staff/reference/nutrients?page=1&per_page=100&is_active=1',
      );
      expect(api.requests[2].method, 'POST');
      expect(api.requests[2].path, api.requests[0].path);
      expect(api.requests[3].method, 'PATCH');
      expect(
        api.requests[3].path,
        '/staff/reference/food-items/12/nutrient-values/31',
      );
      expect(api.requests[4].method, 'DELETE');
      expect(
        api.requests[4].path,
        '/staff/reference/food-items/12/nutrient-values/31',
      );
    },
  );

  test('maps food allergen links and sends nested CRUD requests', () async {
    final api = FixtureApiConsumer();
    final repository = FoodItemRepository(apiConsumer: api);

    final links = await repository.allergenLinks(12);
    expect(links.single.foodAllergenId, 41);
    expect(links.single.allergen.nameAr, 'مسبب اختبار');
    expect(links.single.presenceType, 'contains');
    expect(links.single.dataSourceName, 'Test source');
    expect(links.single.dataReleaseVersion, 'draft-v1');

    final allergens = await repository.activeAllergens();
    expect(allergens.single.allergenId, 14);

    await repository.createAllergenLink(12, {
      'allergen_id': 14,
      'presence_type': 'contains',
    });
    await repository.updateAllergenLink(12, 41, {'notes': 'Updated note.'});
    await repository.deleteAllergenLink(12, 41);

    expect(api.requests[0].path, '/staff/reference/food-items/12/allergens');
    expect(
      api.requests[1].path,
      '/staff/reference/allergens?page=1&per_page=100&is_active=1',
    );
    expect(api.requests[2].method, 'POST');
    expect(api.requests[2].path, api.requests[0].path);
    expect(api.requests[3].method, 'PATCH');
    expect(api.requests[3].path, '/staff/reference/food-items/12/allergens/41');
    expect(api.requests[4].method, 'DELETE');
  });

  testWidgets('food-item list shows release and activity status badges', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FoodItemsScreen(
          repository: FoodItemRepository(apiConsumer: FixtureApiConsumer()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('draft-v1 · draft'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
  });

  testWidgets('food-item editor navigation returns to the list', (
    tester,
  ) async {
    final repository = FoodItemRepository(apiConsumer: FixtureApiConsumer());
    final router = GoRouter(
      initialLocation: '/food-items',
      routes: [
        GoRoute(
          path: '/food-items',
          builder: (_, _) => FoodItemsScreen(repository: repository),
        ),
        GoRoute(
          path: '/food-items/new',
          builder: (_, _) => FoodItemEditorScreen(repository: repository),
        ),
        GoRoute(
          path: '/food-items/edit',
          builder: (_, state) => FoodItemEditorScreen(
            repository: repository,
            item: state.extra as FoodItem?,
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('Food items'), findsOneWidget);

    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Create food item'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Food items'), findsOneWidget);
  });

  testWidgets('non-draft food items render read-only editor controls', (
    tester,
  ) async {
    final item = FoodItem(
      foodItemId: 12,
      foodCode: 'TEST-FOOD',
      nameAr: 'عنصر اختباري',
      nameEn: null,
      foodGroupId: 4,
      foodGroupNameAr: 'مجموعة اختبار',
      description: null,
      dataReleaseId: 7,
      dataReleaseVersion: 'released-v1',
      releaseStatus: 'published',
      isActive: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FoodItemEditorScreen(
          repository: FoodItemRepository(apiConsumer: FixtureApiConsumer()),
          item: item,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Food item details'), findsOneWidget);
    expect(find.text('Classification and release'), findsOneWidget);
    expect(find.text('Read only'), findsOneWidget);

    final foodGroupField = tester.widget<DropdownButtonFormField<int?>>(
      find.byType(DropdownButtonFormField<int?>),
    );
    expect(foodGroupField.onChanged, isNull);

    await tester.drag(find.byType(ListView), const Offset(0, -1800));
    await tester.pumpAndSettle();
    expect(find.text('Food portions'), findsOneWidget);
  });

  testWidgets('food-item editor creates a portion through the repository', (
    tester,
  ) async {
    final api = FixtureApiConsumer();
    final item = FoodItem(
      foodItemId: 12,
      foodCode: 'TEST-FOOD',
      nameAr: 'عنصر اختباري',
      nameEn: null,
      foodGroupId: 4,
      foodGroupNameAr: 'مجموعة اختبار',
      description: null,
      dataReleaseId: 7,
      dataReleaseVersion: 'draft-v1',
      releaseStatus: 'draft',
      isActive: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FoodItemEditorScreen(
          repository: FoodItemRepository(apiConsumer: api),
          item: item,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Add portion'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Add portion'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Arabic portion label'),
      'ملعقة',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Portion quantity'),
      '1.5',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Grams equivalent'),
      '30',
    );
    final unitDropdown = find.byType(DropdownButtonFormField<int>);
    await tester.ensureVisible(unitDropdown);
    await tester.pumpAndSettle();
    await tester.tap(unitDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('غرام (g)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save portion'));
    await tester.pumpAndSettle();

    // Pending portion creation is sent when Save is tapped.
    expect(
      api.requests.any(
        (request) =>
            request.method == 'POST' && request.path.endsWith('/portions'),
      ),
      isFalse,
    );

    final saveButton = find.widgetWithText(FilledButton, 'Save');
    await tester.scrollUntilVisible(
      saveButton,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();
    final createRequest = api.requests.singleWhere(
      (request) =>
          request.method == 'POST' && request.path.endsWith('/portions'),
    );
    expect(createRequest.path, '/staff/reference/food-items/12/portions');
    expect(createRequest.body, {
      'unit_id': 3,
      'portion_label_ar': 'ملعقة',
      'portion_label_en': null,
      'portion_quantity': 1.5,
      'food_state': 'raw',
      'grams_equivalent': 30,
      'is_default': false,
    });

    // Save pops the editor; reopen with a fresh navigator to verify deferred default update.
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('reopened-portion-app'),
        home: FoodItemEditorScreen(
          repository: FoodItemRepository(apiConsumer: api),
          item: item,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byTooltip('Set as default'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('Set as default'));
    await tester.pumpAndSettle();
    expect(
      api.requests.any(
        (request) =>
            request.method == 'PATCH' && request.path.endsWith('/portions/21'),
      ),
      isFalse,
    );
    await tester.scrollUntilVisible(
      saveButton,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();
    expect(
      api.requests.any(
        (request) =>
            request.method == 'PATCH' &&
            request.path == '/staff/reference/food-items/12/portions/21' &&
            (request.body as Map)['is_default'] == true,
      ),
      isTrue,
    );
  });

  testWidgets('food-item editor displays nutrient values with their units', (
    tester,
  ) async {
    final item = FoodItem(
      foodItemId: 12,
      foodCode: 'TEST-FOOD',
      nameAr: 'عنصر اختباري',
      nameEn: null,
      foodGroupId: 4,
      foodGroupNameAr: 'مجموعة اختبار',
      description: null,
      dataReleaseId: 7,
      dataReleaseVersion: 'draft-v1',
      releaseStatus: 'draft',
      isActive: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FoodItemEditorScreen(
          repository: FoodItemRepository(apiConsumer: FixtureApiConsumer()),
          item: item,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Nutrient values'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('فيتامين ج'), findsOneWidget);
    expect(
      find.text('0.00000000 mg per 100.000 g • raw • Test source (draft-v1)'),
      findsOneWidget,
    );
    expect(find.text('Add value'), findsOneWidget);
  });

  testWidgets(
    'food-item editor displays allergen provenance and unknown state',
    (tester) async {
      final item = FoodItem(
        foodItemId: 12,
        foodCode: 'TEST-FOOD',
        nameAr: 'عنصر اختباري',
        nameEn: null,
        foodGroupId: 4,
        foodGroupNameAr: 'مجموعة اختبار',
        description: null,
        dataReleaseId: 7,
        dataReleaseVersion: 'draft-v1',
        releaseStatus: 'draft',
        isActive: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: FoodItemEditorScreen(
            repository: FoodItemRepository(apiConsumer: FixtureApiConsumer()),
            item: item,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Allergen information'),
        500,
        scrollable: find.byType(Scrollable).first,
      );

      expect(
        find.text(
          'No recorded link means unknown; it does not mean allergen-free.',
        ),
        findsOneWidget,
      );
      expect(find.text('مسبب اختبار'), findsOneWidget);
      expect(find.text('contains • Test source (draft-v1)'), findsOneWidget);
    },
  );

  testWidgets('food-item editor creates and removes allergen information', (
    tester,
  ) async {
    final api = FixtureApiConsumer();
    final item = FoodItem(
      foodItemId: 12,
      foodCode: 'TEST-FOOD',
      nameAr: 'عنصر اختباري',
      nameEn: null,
      foodGroupId: 4,
      foodGroupNameAr: 'مجموعة اختبار',
      description: null,
      dataReleaseId: 7,
      dataReleaseVersion: 'draft-v1',
      releaseStatus: 'draft',
      isActive: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FoodItemEditorScreen(
          repository: FoodItemRepository(apiConsumer: api),
          item: item,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Allergen information'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Add allergen'));
    await tester.pumpAndSettle();

    final allergenDropdown = find.byType(DropdownButtonFormField<int>).last;
    await tester.tap(allergenDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('مسبب اختبار').last);
    await tester.pumpAndSettle();

    final presenceDropdown = find.byType(DropdownButtonFormField<String>).last;
    await tester.tap(presenceDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('may_contain').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Notes'),
      'May contain trace amounts.',
    );
    await tester.tap(find.text('Save allergen'));
    await tester.pumpAndSettle();
    final saveButton = find.widgetWithText(FilledButton, 'Save');
    await tester.scrollUntilVisible(
      saveButton,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();
    final createRequest = api.requests.singleWhere(
      (request) =>
          request.method == 'POST' && request.path.endsWith('/allergens'),
    );
    expect(createRequest.body, {
      'allergen_id': 14,
      'presence_type': 'may_contain',
      'notes': 'May contain trace amounts.',
    });

    // Save pops the editor; reopen with a fresh navigator to verify deferred allergen removal.
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('reopened-allergen-app'),
        home: FoodItemEditorScreen(
          repository: FoodItemRepository(apiConsumer: api),
          item: item,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byTooltip('Remove allergen information'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('Remove allergen information'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(
      api.requests.any(
        (request) =>
            request.method == 'DELETE' &&
            request.path == '/staff/reference/food-items/12/allergens/41',
      ),
      isFalse,
    );
    await tester.scrollUntilVisible(
      saveButton,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();
    expect(
      api.requests.any(
        (request) =>
            request.method == 'DELETE' &&
            request.path == '/staff/reference/food-items/12/allergens/41',
      ),
      isTrue,
    );
  });

  testWidgets('food-item editor submits state-specific nutrient values', (
    tester,
  ) async {
    final api = FixtureApiConsumer();
    final item = FoodItem(
      foodItemId: 12,
      foodCode: 'TEST-FOOD',
      nameAr: 'عنصر اختباري',
      nameEn: null,
      foodGroupId: 4,
      foodGroupNameAr: 'مجموعة اختبار',
      description: null,
      dataReleaseId: 7,
      dataReleaseVersion: 'draft-v1',
      releaseStatus: 'draft',
      isActive: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FoodItemEditorScreen(
          repository: FoodItemRepository(apiConsumer: api),
          item: item,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Nutrient values'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Add value'));
    await tester.pumpAndSettle();

    final nutrientDropdown = find.byType(DropdownButtonFormField<int>).last;
    await tester.tap(nutrientDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('فيتامين ج (mg)').last);
    await tester.pumpAndSettle();

    final stateDropdown = find.byType(DropdownButtonFormField<String>).last;
    await tester.tap(stateDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('cooked').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nutrient amount'),
      '0',
    );
    await tester.tap(find.text('Save value'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Save', skipOffstage: false),
    );
    await tester.tap(
      find.widgetWithText(FilledButton, 'Save', skipOffstage: false).last,
    );
    await tester.pumpAndSettle();
    final request = api.requests.singleWhere(
      (request) =>
          request.method == 'POST' && request.path.endsWith('/nutrient-values'),
    );
    expect(request.body, {
      'nutrient_id': 8,
      'food_state': 'cooked',
      'nutrient_amount': '0',
      'basis_g': '100',
      'quality_note': null,
    });
  });
}
