import '../../../../core/api/api_consumer.dart';
import 'allergen_repository.dart';
import 'nutrient_repository.dart';
import '../domain/food_group.dart';
import '../domain/allergen.dart';
import '../domain/food_allergen_link.dart';
import '../domain/food_nutrient_value.dart';
import '../domain/food_item.dart';
import '../domain/food_item_lookups.dart';
import '../domain/food_portion.dart';
import '../domain/measurement_unit.dart';
import '../domain/nutrient.dart';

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

  Future<List<FoodNutrientValue>> nutrientValues(int foodItemId) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/food-items/$foodItemId/nutrient-values',
      ),
    );
    if (response.statusCode != 200) {
      throw StateError(
        'Food nutrient values request failed: ${response.statusCode}',
      );
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! List) {
      throw const FormatException('Invalid food nutrient values response.');
    }
    return (body['data'] as List)
        .map(
          (item) => FoodNutrientValue.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<List<FoodAllergenLink>> allergenLinks(int foodItemId) async {
    final response = await apiConsumer.send(
      ApiRequest(path: '/staff/reference/food-items/$foodItemId/allergens'),
    );
    if (response.statusCode != 200) {
      throw StateError(
        'Food allergen links request failed: ${response.statusCode}',
      );
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! List) {
      throw const FormatException('Invalid food allergen links response.');
    }
    return (body['data'] as List)
        .map(
          (item) =>
              FoodAllergenLink.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<List<Allergen>> activeAllergens() {
    return AllergenRepository(apiConsumer: apiConsumer).listAll(isActive: true);
  }

  Future<List<Nutrient>> activeNutrients() {
    return NutrientRepository(apiConsumer: apiConsumer).listAll(isActive: true);
  }

  Future<FoodNutrientValue> createNutrientValue(
    int foodItemId,
    Map<String, Object?> payload,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/food-items/$foodItemId/nutrient-values',
        method: 'POST',
        body: payload,
      ),
    );
    if (response.statusCode == 409) {
      throw StateError('Food item release is not a draft.');
    }
    if (response.statusCode != 201) {
      throw StateError(
        'Create food nutrient value failed: ${response.statusCode}',
      );
    }
    return _parseNutrientValue(response);
  }

  Future<FoodNutrientValue> updateNutrientValue(
    int foodItemId,
    int foodNutrientValueId,
    Map<String, Object?> payload,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path:
            '/staff/reference/food-items/$foodItemId/nutrient-values/$foodNutrientValueId',
        method: 'PATCH',
        body: payload,
      ),
    );
    if (response.statusCode == 409) {
      throw StateError('Food item release is not a draft.');
    }
    if (response.statusCode != 200) {
      throw StateError(
        'Update food nutrient value failed: ${response.statusCode}',
      );
    }
    return _parseNutrientValue(response);
  }

  Future<void> deleteNutrientValue(
    int foodItemId,
    int foodNutrientValueId,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path:
            '/staff/reference/food-items/$foodItemId/nutrient-values/$foodNutrientValueId',
        method: 'DELETE',
      ),
    );
    if (response.statusCode == 409) {
      throw StateError('Food item release is not a draft.');
    }
    if (response.statusCode != 204) {
      throw StateError(
        'Delete food nutrient value failed: ${response.statusCode}',
      );
    }
  }

  Future<FoodAllergenLink> createAllergenLink(
    int foodItemId,
    Map<String, Object?> payload,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/food-items/$foodItemId/allergens',
        method: 'POST',
        body: payload,
      ),
    );
    if (response.statusCode == 409) {
      throw StateError('Food item release is not a draft.');
    }
    if (response.statusCode != 201) {
      throw StateError(
        'Create food allergen link failed: ${response.statusCode}',
      );
    }
    return _parseAllergenLink(response);
  }

  Future<FoodAllergenLink> updateAllergenLink(
    int foodItemId,
    int foodAllergenId,
    Map<String, Object?> payload,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path:
            '/staff/reference/food-items/$foodItemId/allergens/$foodAllergenId',
        method: 'PATCH',
        body: payload,
      ),
    );
    if (response.statusCode == 409) {
      throw StateError('Food item release is not a draft.');
    }
    if (response.statusCode != 200) {
      throw StateError(
        'Update food allergen link failed: ${response.statusCode}',
      );
    }
    return _parseAllergenLink(response);
  }

  Future<void> deleteAllergenLink(int foodItemId, int foodAllergenId) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path:
            '/staff/reference/food-items/$foodItemId/allergens/$foodAllergenId',
        method: 'DELETE',
      ),
    );
    if (response.statusCode == 409) {
      throw StateError('Food item release is not a draft.');
    }
    if (response.statusCode != 204) {
      throw StateError(
        'Delete food allergen link failed: ${response.statusCode}',
      );
    }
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

  Future<void> deletePortion(int foodItemId, int foodPortionId) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path:
            '/staff/reference/food-items/$foodItemId/portions/$foodPortionId',
        method: 'DELETE',
      ),
    );
    if (response.statusCode == 409) {
      throw StateError('Food item release is not a draft.');
    }
    if (response.statusCode != 204) {
      throw StateError('Delete food portion failed: ${response.statusCode}');
    }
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

  FoodNutrientValue _parseNutrientValue(ApiResponse response) {
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid food nutrient value response.');
    }
    return FoodNutrientValue.fromJson(
      Map<String, dynamic>.from(body['data'] as Map),
    );
  }

  FoodAllergenLink _parseAllergenLink(ApiResponse response) {
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid food allergen link response.');
    }
    return FoodAllergenLink.fromJson(
      Map<String, dynamic>.from(body['data'] as Map),
    );
  }
}
