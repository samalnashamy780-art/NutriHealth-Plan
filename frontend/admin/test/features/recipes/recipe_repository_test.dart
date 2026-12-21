import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/recipes/data/recipe_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class FixtureApiConsumer implements ApiConsumer {
  FixtureApiConsumer(this.responses);
  final List<ApiResponse> responses;
  final requests = <ApiRequest>[];

  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    requests.add(request);
    return responses.removeAt(0);
  }
}

const recipe = {
  'recipe_id': 8,
  'dish_id': 3,
  'recipe_title_ar': 'وصفة اختبار',
  'recipe_title_en': 'Test recipe',
  'version_no': 1,
  'yield_servings': '2.000',
  'yield_weight_g': '300.000',
  'preparation_text': null,
  'data_release_id': 4,
  'approval_status': 'draft',
  'is_active': true,
};

void main() {
  test('lists and maps recipes', () async {
    final api = FixtureApiConsumer([
      const ApiResponse(
        statusCode: 200,
        body: {
          'data': [recipe],
          'meta': {
            'current_page': 1,
            'per_page': 100,
            'total': 1,
            'last_page': 1,
          },
        },
      ),
    ]);

    final recipes = await RecipeRepository(apiConsumer: api).list();

    expect(recipes.single.recipeId, 8);
    expect(recipes.single.yieldServings, 2);
  });

  test('creates and updates recipes', () async {
    final api = FixtureApiConsumer([
      const ApiResponse(statusCode: 201, body: {'data': recipe}),
      const ApiResponse(statusCode: 200, body: {'data': recipe}),
    ]);
    final repository = RecipeRepository(apiConsumer: api);

    await repository.create({'dish_id': 3, 'recipe_title_ar': 'وصفة اختبار'});
    await repository.update(8, {'recipe_title_en': 'Updated'});

    expect(api.requests[0].method, 'POST');
    expect(api.requests[1].method, 'PATCH');
  });

  test('defaults missing is_active in recipe responses', () async {
    final response = {
      'recipe_id': 8,
      'dish_id': 3,
      'recipe_title_ar': 'وصفة اختبار',
      'recipe_title_en': null,
      'version_no': 1,
      'yield_servings': '2.000',
      'yield_weight_g': null,
      'preparation_text': null,
      'data_release_id': 4,
      'approval_status': 'draft',
    };
    final api = FixtureApiConsumer([
      ApiResponse(statusCode: 201, body: {'data': response}),
    ]);

    final recipe = await RecipeRepository(apiConsumer: api).create({});

    expect(recipe.isActive, isTrue);
  });
}
