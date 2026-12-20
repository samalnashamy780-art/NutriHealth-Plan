import '../../../../core/api/api_consumer.dart';
import '../domain/food_group.dart';
import '../domain/food_item.dart';
import '../domain/food_item_lookups.dart';
import '../domain/food_portion.dart';
import '../domain/measurement_unit.dart';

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
    if (data['food_groups'] is! List ||
        data['draft_releases'] is! List ||
        data['measurement_units'] is! List) {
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
      measurementUnits: (data['measurement_units'] as List)
          .map(
            (item) => MeasurementUnit.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }

  Future<List<FoodPortion>> portions(int foodItemId) async {
    final response = await apiConsumer.send(
      ApiRequest(path: '/staff/reference/food-items/$foodItemId/portions'),
    );
    if (response.statusCode != 200) {
      throw StateError('Food portions request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! List) {
      throw const FormatException('Invalid food portions response.');
    }
    return (body['data'] as List)
        .map(
          (item) =>
              FoodPortion.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<FoodPortion> createPortion(
    int foodItemId,
    Map<String, Object?> payload,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/food-items/$foodItemId/portions',
        method: 'POST',
        body: payload,
      ),
    );
    if (response.statusCode == 409) {
      throw StateError('Food item release is not a draft.');
    }
    if (response.statusCode != 201) {
      throw StateError('Create food portion failed: ${response.statusCode}');
    }
    return _parsePortion(response);
  }

  Future<FoodPortion> updatePortion(
    int foodItemId,
    int foodPortionId,
    Map<String, Object?> payload,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/food-items/$foodItemId/portions/$foodPortionId',
        method: 'PATCH',
        body: payload,
      ),
    );
    if (response.statusCode == 409) {
      throw StateError('Food item release is not a draft.');
    }
    if (response.statusCode != 200) {
      throw StateError('Update food portion failed: ${response.statusCode}');
    }
    return _parsePortion(response);
  }

  Future<FoodPortion> setDefaultPortion(
    int foodItemId,
    int foodPortionId,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path:
            '/staff/reference/food-items/$foodItemId/portions/$foodPortionId/default',
        method: 'POST',
      ),
    );
    if (response.statusCode == 409) {
      throw StateError('Food item release is not a draft.');
    }
    if (response.statusCode != 200) {
      throw StateError(
        'Set default food portion failed: ${response.statusCode}',
      );
    }
    return _parsePortion(response);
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

  FoodPortion _parsePortion(ApiResponse response) {
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid food portion response.');
    }
    return FoodPortion.fromJson(Map<String, dynamic>.from(body['data'] as Map));
  }
}
