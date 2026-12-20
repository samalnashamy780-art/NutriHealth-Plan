import '../../../../core/api/api_consumer.dart';
import '../domain/health_indicator.dart';

class HealthIndicatorRepository {
  HealthIndicatorRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<HealthIndicatorPage> list({
    int page = 1,
    int perPage = 25,
    String? search,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      'search': ?search,
    };
    final response = await apiConsumer.send(
      ApiRequest(
        path:
            '/staff/medical/health-indicators?${Uri(queryParameters: query).query}',
      ),
    );
    if (response.statusCode != 200) {
      throw StateError(
        'Health indicators request failed: ${response.statusCode}',
      );
    }
    final body = response.body;
    if (body is! Map<String, dynamic> ||
        body['data'] is! List ||
        body['meta'] is! Map) {
      throw const FormatException('Invalid health indicators response.');
    }
    final meta = Map<String, dynamic>.from(body['meta'] as Map);
    final items = body['data'] as List;
    return HealthIndicatorPage(
      indicators: items.map((item) {
        if (item is! Map) {
          throw const FormatException('Invalid health indicator item.');
        }
        return HealthIndicator.fromJson(Map<String, dynamic>.from(item));
      }).toList(),
      currentPage: meta['current_page'] as int,
      lastPage: meta['last_page'] as int,
      total: meta['total'] as int,
    );
  }

  Future<HealthIndicator> create(Map<String, Object?> payload) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/medical/health-indicators',
        method: 'POST',
        body: payload,
      ),
    );
    return _parseOne(response, 201);
  }

  Future<HealthIndicator> update(
    int healthIndicatorId,
    Map<String, Object?> payload,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/medical/health-indicators/$healthIndicatorId',
        method: 'PATCH',
        body: payload,
      ),
    );
    return _parseOne(response, 200);
  }

  HealthIndicator _parseOne(ApiResponse response, int successStatus) {
    if (response.statusCode != successStatus) {
      throw StateError(
        'Health indicator request failed: ${response.statusCode}',
      );
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid health indicator response.');
    }
    return HealthIndicator.fromJson(
      Map<String, dynamic>.from(body['data'] as Map),
    );
  }
}
