import '../../../../core/api/api_consumer.dart';
import '../domain/food_group.dart';

class FoodGroupRepository {
  FoodGroupRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<List<FoodGroup>> list() async {
    final response = await apiConsumer.send(
      const ApiRequest(path: '/staff/reference/food-groups?per_page=100'),
    );
    if (response.statusCode != 200) {
      throw StateError('Food groups request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! List) {
      throw const FormatException('Invalid food groups response.');
    }
    return (body['data'] as List)
        .map(
          (item) => FoodGroup.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<FoodGroup> create(Map<String, Object?> payload) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/food-groups',
        method: 'POST',
        body: payload,
      ),
    );
    if (response.statusCode != 201) {
      throw StateError('Create food group failed: ${response.statusCode}');
    }
    return _parseOne(response);
  }

  Future<FoodGroup> update(int id, Map<String, Object?> payload) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/food-groups/$id',
        method: 'PATCH',
        body: payload,
      ),
    );
    if (response.statusCode != 200) {
      throw StateError('Update food group failed: ${response.statusCode}');
    }
    return _parseOne(response);
  }

  Future<void> delete(int id) async {
    final response = await apiConsumer.send(
      ApiRequest(path: '/staff/reference/food-groups/$id', method: 'DELETE'),
    );
    if (response.statusCode == 409) {
      throw StateError('Food group has child groups.');
    }
    if (response.statusCode != 204) {
      throw StateError('Delete food group failed: ${response.statusCode}');
    }
  }

  FoodGroup _parseOne(ApiResponse response) {
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid food group response.');
    }
    return FoodGroup.fromJson(Map<String, dynamic>.from(body['data'] as Map));
  }
}
