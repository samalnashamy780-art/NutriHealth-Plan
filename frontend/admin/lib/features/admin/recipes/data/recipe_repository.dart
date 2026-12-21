import '../../../../core/api/api_consumer.dart';
import '../domain/recipe.dart';

class RecipeRepository {
  RecipeRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<List<Recipe>> list() async {
    final response = await apiConsumer.send(
      const ApiRequest(path: '/staff/recipes?per_page=100'),
    );
    if (response.statusCode != 200) {
      throw StateError('Recipes request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map || body['data'] is! List) {
      throw const FormatException('Invalid recipes response.');
    }
    return (body['data'] as List)
        .map((item) => Recipe.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<Recipe> create(Map<String, Object?> payload) async => _parseOne(
    await apiConsumer.send(
      ApiRequest(path: '/staff/recipes', method: 'POST', body: payload),
    ),
    201,
  );

  Future<Recipe> update(int id, Map<String, Object?> payload) async =>
      _parseOne(
        await apiConsumer.send(
          ApiRequest(
            path: '/staff/recipes/$id',
            method: 'PATCH',
            body: payload,
          ),
        ),
        200,
      );

  Recipe _parseOne(ApiResponse response, int status) {
    if (response.statusCode != status) {
      throw StateError('Recipe request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map || body['data'] is! Map) {
      throw const FormatException('Invalid recipe response.');
    }
    return Recipe.fromJson(Map<String, dynamic>.from(body['data'] as Map));
  }
}
