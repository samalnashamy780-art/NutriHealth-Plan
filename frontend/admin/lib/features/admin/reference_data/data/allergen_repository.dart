import 'dart:convert';

import '../../../../core/api/api_consumer.dart';
import '../domain/allergen.dart';

class AllergenRepository {
  AllergenRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<AllergenPage> list({
    int page = 1,
    int perPage = 25,
    String? search,
    bool? isActive,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      'search': ?search,
      'is_active': ?isActive == null ? null : (isActive ? '1' : '0'),
    };
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/allergens?${Uri(queryParameters: query).query}',
      ),
    );
    if (response.statusCode != 200) {
      throw StateError('Allergens request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> ||
        body['data'] is! List ||
        body['meta'] is! Map) {
      throw const FormatException('Invalid allergens response.');
    }
    final meta = Map<String, dynamic>.from(body['meta'] as Map);
    final items = body['data'] as List;

    return AllergenPage(
      allergens: items.map((item) {
        if (item is! Map) {
          throw const FormatException('Invalid allergen item.');
        }
        return Allergen.fromJson(Map<String, dynamic>.from(item));
      }).toList(),
      currentPage: meta['current_page'] as int,
      lastPage: meta['last_page'] as int,
      total: meta['total'] as int,
    );
  }

  Future<List<Allergen>> listAll({bool? isActive}) async {
    final firstPage = await list(perPage: 100, isActive: isActive);
    final allergens = [...firstPage.allergens];

    for (var page = 2; page <= firstPage.lastPage; page++) {
      final result = await list(page: page, perPage: 100, isActive: isActive);
      allergens.addAll(result.allergens);
    }

    return allergens;
  }

  Future<Allergen> create(Map<String, Object?> payload) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/allergens',
        method: 'POST',
        body: payload,
      ),
    );
    return _parseOne(response, 201);
  }

  Future<Allergen> update(int allergenId, Map<String, Object?> payload) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/allergens/$allergenId',
        method: 'PATCH',
        body: payload,
      ),
    );
    return _parseOne(response, 200);
  }

  Allergen _parseOne(ApiResponse response, int successStatus) {
    if (response.statusCode != successStatus) {
      final body = response.body;
      if (body is Map && body['message'] is String) {
        throw StateError('${body['message']} (${response.statusCode})');
      }
      throw StateError(
        'Allergen request failed: ${response.statusCode} ${body == null ? '' : jsonEncode(body)}',
      );
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid allergen response.');
    }
    return Allergen.fromJson(Map<String, dynamic>.from(body['data'] as Map));
  }
}
