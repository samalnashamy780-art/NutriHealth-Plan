import '../../../../core/api/api_consumer.dart';
import '../domain/measurement_unit.dart';
import '../domain/nutrient.dart';

class NutrientRepository {
  NutrientRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<NutrientPage> list({
    int page = 1,
    int perPage = 25,
    String? search,
    String? nutrientGroup,
    bool? isActive,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      'search': ?search,
      'nutrient_group': ?nutrientGroup,
      'is_active': ?isActive == null ? null : (isActive ? '1' : '0'),
    };
    final path =
        '/staff/reference/nutrients?${Uri(queryParameters: query).query}';
    final response = await apiConsumer.send(ApiRequest(path: path));
    if (response.statusCode != 200) {
      throw StateError('Nutrients request failed: ${response.statusCode}');
    }

    final body = response.body;
    if (body is! Map<String, dynamic> ||
        body['data'] is! List ||
        body['meta'] is! Map) {
      throw const FormatException('Invalid nutrients response.');
    }
    final meta = Map<String, dynamic>.from(body['meta'] as Map);
    final items = body['data'] as List;

    return NutrientPage(
      nutrients: items.map((item) {
        if (item is! Map) {
          throw const FormatException('Invalid nutrient item.');
        }
        return Nutrient.fromJson(Map<String, dynamic>.from(item));
      }).toList(),
      currentPage: meta['current_page'] as int,
      lastPage: meta['last_page'] as int,
      total: meta['total'] as int,
    );
  }

  Future<List<Nutrient>> listAll({bool? isActive}) async {
    final firstPage = await list(perPage: 100, isActive: isActive);
    final nutrients = [...firstPage.nutrients];

    for (var page = 2; page <= firstPage.lastPage; page++) {
      final result = await list(page: page, perPage: 100, isActive: isActive);
      nutrients.addAll(result.nutrients);
    }

    return nutrients;
  }

  Future<List<MeasurementUnit>> lookups() async {
    final response = await apiConsumer.send(
      const ApiRequest(path: '/staff/reference/nutrients/lookups'),
    );
    if (response.statusCode != 200) {
      throw StateError(
        'Nutrient lookups request failed: ${response.statusCode}',
      );
    }
    final body = response.body;
    if (body is! Map<String, dynamic> ||
        body['data'] is! Map ||
        (body['data'] as Map)['measurement_units'] is! List) {
      throw const FormatException('Invalid nutrient lookups response.');
    }
    final units = (body['data'] as Map)['measurement_units'] as List;
    return units.map((unit) {
      if (unit is! Map) {
        throw const FormatException('Invalid measurement unit item.');
      }
      return MeasurementUnit.fromJson(Map<String, dynamic>.from(unit));
    }).toList();
  }

  Future<Nutrient> create(Map<String, Object?> payload) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/nutrients',
        method: 'POST',
        body: payload,
      ),
    );
    return _parseOne(response, 201);
  }

  Future<Nutrient> update(int nutrientId, Map<String, Object?> payload) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/nutrients/$nutrientId',
        method: 'PATCH',
        body: payload,
      ),
    );
    return _parseOne(response, 200);
  }

  Nutrient _parseOne(ApiResponse response, int successStatus) {
    if (response.statusCode != successStatus) {
      throw StateError('Nutrient request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid nutrient response.');
    }
    return Nutrient.fromJson(Map<String, dynamic>.from(body['data'] as Map));
  }
}
