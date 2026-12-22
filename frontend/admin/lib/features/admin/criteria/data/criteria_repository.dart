import '../../../../core/api/api_consumer.dart';
import '../domain/indicator_criterion.dart';
import '../domain/nutrient_criterion.dart';

class CriteriaRepository {
  CriteriaRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<List<NutrientCriterion>> listNutrient({
    String? search,
    int? dataReleaseId,
    String? reviewStatus,
  }) async {
    final criteria = <NutrientCriterion>[];
    var page = 1;
    var lastPage = 1;
    do {
      final response = await apiConsumer.send(
        ApiRequest(
          path: _path(
            '/staff/criteria/nutrient',
            page: page,
            search: search,
            dataReleaseId: dataReleaseId,
            reviewStatus: reviewStatus,
          ),
        ),
      );
      final body = _parsePage(response, 'Nutrient criteria');
      criteria.addAll(
        _parseItems(
          body['data'],
          NutrientCriterion.fromJson,
          'nutrient criterion',
        ),
      );
      final meta = Map<String, dynamic>.from(body['meta'] as Map);
      page = (meta['current_page'] as num).toInt() + 1;
      lastPage = (meta['last_page'] as num).toInt();
    } while (page <= lastPage);

    return criteria;
  }

  Future<List<IndicatorCriterion>> listIndicator({
    String? search,
    int? dataReleaseId,
    String? reviewStatus,
  }) async {
    final criteria = <IndicatorCriterion>[];
    var page = 1;
    var lastPage = 1;
    do {
      final response = await apiConsumer.send(
        ApiRequest(
          path: _path(
            '/staff/criteria/indicator',
            page: page,
            search: search,
            dataReleaseId: dataReleaseId,
            reviewStatus: reviewStatus,
          ),
        ),
      );
      final body = _parsePage(response, 'Indicator criteria');
      criteria.addAll(
        _parseItems(
          body['data'],
          IndicatorCriterion.fromJson,
          'indicator criterion',
        ),
      );
      final meta = Map<String, dynamic>.from(body['meta'] as Map);
      page = (meta['current_page'] as num).toInt() + 1;
      lastPage = (meta['last_page'] as num).toInt();
    } while (page <= lastPage);

    return criteria;
  }

  Future<NutrientCriterion> createNutrient(Map<String, Object?> payload) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/criteria/nutrient',
        method: 'POST',
        body: payload,
      ),
    );
    return _parseOne(
      response,
      201,
      NutrientCriterion.fromJson,
      'Nutrient criterion',
    );
  }

  Future<NutrientCriterion> getNutrient(int id) async {
    final response = await apiConsumer.send(
      ApiRequest(path: '/staff/criteria/nutrient/$id'),
    );
    return _parseOne(
      response,
      200,
      NutrientCriterion.fromJson,
      'Nutrient criterion',
    );
  }

  Future<NutrientCriterion> updateNutrient(
    int id,
    Map<String, Object?> payload,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/criteria/nutrient/$id',
        method: 'PATCH',
        body: payload,
      ),
    );
    return _parseOne(
      response,
      200,
      NutrientCriterion.fromJson,
      'Nutrient criterion',
    );
  }

  Future<IndicatorCriterion> createIndicator(
    Map<String, Object?> payload,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/criteria/indicator',
        method: 'POST',
        body: payload,
      ),
    );
    return _parseOne(
      response,
      201,
      IndicatorCriterion.fromJson,
      'Indicator criterion',
    );
  }

  Future<IndicatorCriterion> getIndicator(int id) async {
    final response = await apiConsumer.send(
      ApiRequest(path: '/staff/criteria/indicator/$id'),
    );
    return _parseOne(
      response,
      200,
      IndicatorCriterion.fromJson,
      'Indicator criterion',
    );
  }

  Future<IndicatorCriterion> updateIndicator(
    int id,
    Map<String, Object?> payload,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/criteria/indicator/$id',
        method: 'PATCH',
        body: payload,
      ),
    );
    return _parseOne(
      response,
      200,
      IndicatorCriterion.fromJson,
      'Indicator criterion',
    );
  }

  String _path(
    String endpoint, {
    required int page,
    String? search,
    int? dataReleaseId,
    String? reviewStatus,
  }) {
    final query = <String, String>{
      'page': '$page',
      'per_page': '100',
      'search': ?search,
      'data_release_id': ?dataReleaseId?.toString(),
      'review_status': ?reviewStatus,
    };
    return '$endpoint?${Uri(queryParameters: query).query}';
  }

  Map<String, dynamic> _parsePage(ApiResponse response, String name) {
    if (response.statusCode != 200) {
      throw StateError('$name request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> ||
        body['data'] is! List ||
        body['meta'] is! Map) {
      throw FormatException('Invalid $name response.');
    }
    return body;
  }

  List<T> _parseItems<T>(
    Object? rawItems,
    T Function(Map<String, dynamic>) parse,
    String name,
  ) {
    if (rawItems is! List) {
      throw FormatException('Invalid $name list.');
    }
    return rawItems.map((item) {
      if (item is! Map) {
        throw FormatException('Invalid $name item.');
      }
      return parse(Map<String, dynamic>.from(item));
    }).toList();
  }

  T _parseOne<T>(
    ApiResponse response,
    int successStatus,
    T Function(Map<String, dynamic>) parse,
    String name,
  ) {
    if (response.statusCode != successStatus) {
      throw StateError('$name request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw FormatException('Invalid $name response.');
    }
    return parse(Map<String, dynamic>.from(body['data'] as Map));
  }
}
