import '../../../../core/api/api_consumer.dart';
import '../domain/data_source.dart';

class DataSourceRepository {
  DataSourceRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<DataSourcePage> list({
    int page = 1,
    int perPage = 25,
    String? search,
    String? publisherType,
    String? sourceType,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      'search': ?search,
      'publisher_type': ?publisherType,
      'source_type': ?sourceType,
    };
    final path =
        '/staff/governance/data-sources?${Uri(queryParameters: query).query}';
    final response = await apiConsumer.send(ApiRequest(path: path));
    if (response.statusCode != 200) {
      throw StateError('Data sources request failed: ${response.statusCode}');
    }

    final body = response.body;
    if (body is! Map<String, dynamic> ||
        body['data'] is! List ||
        body['meta'] is! Map) {
      throw const FormatException('Invalid data sources response.');
    }
    final meta = Map<String, dynamic>.from(body['meta'] as Map);
    final items = body['data'] as List;

    return DataSourcePage(
      sources: items.map((item) {
        if (item is! Map) {
          throw const FormatException('Invalid data source item.');
        }
        return DataSource.fromJson(Map<String, dynamic>.from(item));
      }).toList(),
      currentPage: meta['current_page'] as int,
      lastPage: meta['last_page'] as int,
      total: meta['total'] as int,
    );
  }

  Future<List<DataSource>> listAll() async {
    final firstPage = await list(perPage: 100);
    final sources = [...firstPage.sources];

    for (var page = 2; page <= firstPage.lastPage; page++) {
      final result = await list(page: page, perPage: 100);
      sources.addAll(result.sources);
    }

    return sources;
  }

  Future<DataSource> create(Map<String, Object?> payload) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/governance/data-sources',
        method: 'POST',
        body: payload,
      ),
    );
    return _parseOne(response, 201);
  }

  Future<DataSource> update(
    int dataSourceId,
    Map<String, Object?> payload,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/governance/data-sources/$dataSourceId',
        method: 'PATCH',
        body: payload,
      ),
    );
    return _parseOne(response, 200);
  }

  DataSource _parseOne(ApiResponse response, int successStatus) {
    if (response.statusCode != successStatus) {
      throw StateError('Data source request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid data source response.');
    }
    return DataSource.fromJson(Map<String, dynamic>.from(body['data'] as Map));
  }
}
