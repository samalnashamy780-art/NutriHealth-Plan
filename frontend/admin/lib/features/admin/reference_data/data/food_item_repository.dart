import '../../../../core/api/api_consumer.dart';
import '../domain/food_group.dart';
import '../domain/food_item.dart';
import '../domain/food_item_lookups.dart';

class FoodItemRepository {
  FoodItemRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<List<FoodItem>> list() async {
    final response = await apiConsumer.send(
      const ApiRequest(path: '/staff/reference/food-items?per_page=100'),
    );
    if (response.statusCode != 200) {
      throw StateError('Food items request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! List) {
      throw const FormatException('Invalid food items response.');
    }
    return (body['data'] as List)
        .map(
          (item) => FoodItem.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<FoodItemLookups> lookups() async {
    final response = await apiConsumer.send(
      const ApiRequest(path: '/staff/reference/food-items/lookups'),
    );
    if (response.statusCode != 200) {
      throw StateError('Food item lookups failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid food item lookups response.');
    }
    final data = Map<String, dynamic>.from(body['data'] as Map);
    if (data['food_groups'] is! List || data['draft_releases'] is! List) {
      throw const FormatException('Invalid food item lookup data.');
    }
    return FoodItemLookups(
      foodGroups: (data['food_groups'] as List)
          .map(
            (item) =>
                FoodGroup.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),
      draftReleases: (data['draft_releases'] as List)
          .map(
            (item) => DraftDataRelease.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }

  Future<FoodItem> create(Map<String, Object?> payload) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/food-items',
        method: 'POST',
        body: payload,
      ),
    );
    if (response.statusCode != 201) {
      throw StateError('Create food item failed: ${response.statusCode}');
    }
    return _parseOne(response);
  }

  Future<FoodItem> update(int id, Map<String, Object?> payload) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/food-items/$id',
        method: 'PATCH',
        body: payload,
      ),
    );
    if (response.statusCode == 409) {
      throw StateError('Food item release is not a draft.');
    }
    if (response.statusCode != 200) {
      throw StateError('Update food item failed: ${response.statusCode}');
    }
    return _parseOne(response);
  }

  FoodItem _parseOne(ApiResponse response) {
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid food item response.');
    }
    return FoodItem.fromJson(Map<String, dynamic>.from(body['data'] as Map));
  }
}
