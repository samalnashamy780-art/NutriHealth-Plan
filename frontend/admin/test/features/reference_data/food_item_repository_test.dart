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
  });
}
