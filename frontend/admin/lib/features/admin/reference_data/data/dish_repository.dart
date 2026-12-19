import '../../../../core/api/api_consumer.dart';
import '../domain/dish.dart';

class DishRepository {
  DishRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<List<Dish>> list() async {
    final response = await apiConsumer.send(
      const ApiRequest(path: '/staff/reference/dishes?per_page=100'),
    );
    if (response.statusCode != 200) {
      throw StateError('Dishes request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! List) {
      throw const FormatException('Invalid dishes response.');
    }
    return (body['data'] as List)
        .map((item) => Dish.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<Dish> create(Map<String, Object?> payload) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/dishes',
        method: 'POST',
        body: payload,
      ),
    );
    if (response.statusCode != 201) {
      throw StateError('Create dish failed: ${response.statusCode}');
    }
    return _parseOne(response);
  }

  Future<Dish> update(int id, Map<String, Object?> payload) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/dishes/$id',
        method: 'PATCH',
        body: payload,
      ),
    );
    if (response.statusCode != 200) {
      throw StateError('Update dish failed: ${response.statusCode}');
    }
    return _parseOne(response);
  }

  Future<void> delete(int id) async {
    final response = await apiConsumer.send(
      ApiRequest(path: '/staff/reference/dishes/$id', method: 'DELETE'),
    );
    if (response.statusCode == 409) {
      throw StateError('Dish has recipes.');
    }
    if (response.statusCode != 204) {
      throw StateError('Delete dish failed: ${response.statusCode}');
    }
  }

  Dish _parseOne(ApiResponse response) {
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid dish response.');
    }
    return Dish.fromJson(Map<String, dynamic>.from(body['data'] as Map));
  }
}
