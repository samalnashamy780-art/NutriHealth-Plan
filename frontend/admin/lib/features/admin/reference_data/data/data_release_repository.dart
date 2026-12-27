import '../../../../core/api/api_consumer.dart';
import '../domain/data_release.dart';

class DataReleaseRepository {
  DataReleaseRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<DataReleasePage> list({
    int page = 1,
    int perPage = 25,
    String? search,
    int? dataSourceId,
    String? releaseStatus,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      'search': ?search,
      'data_source_id': ?dataSourceId?.toString(),
      'release_status': ?releaseStatus,
    };
    final path =
        '/staff/governance/data-releases?${Uri(queryParameters: query).query}';
    final response = await apiConsumer.send(ApiRequest(path: path));
    if (response.statusCode != 200) {
      throw StateError('Data releases request failed: ${response.statusCode}');
    }

    final body = response.body;
    if (body is! Map<String, dynamic> ||
        body['data'] is! List ||
        body['meta'] is! Map) {
      throw const FormatException('Invalid data releases response.');
    }
    final meta = Map<String, dynamic>.from(body['meta'] as Map);
    final items = body['data'] as List;

    return DataReleasePage(
      releases: items.map((item) {
        if (item is! Map) {
          throw const FormatException('Invalid data release item.');
        }
        return DataRelease.fromJson(Map<String, dynamic>.from(item));
      }).toList(),
      currentPage: meta['current_page'] as int,
      lastPage: meta['last_page'] as int,
      total: meta['total'] as int,
    );
  }

  Future<DataRelease> create(Map<String, Object?> payload) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/governance/data-releases',
        method: 'POST',
        body: payload,
      ),
    );
    return _parseOne(response, 201);
  }

  Future<DataRelease> update(
    int dataReleaseId,
    Map<String, Object?> payload,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/governance/data-releases/$dataReleaseId',
        method: 'PATCH',
        body: payload,
      ),
    );
    return _parseOne(response, 200);
  }

  Future<DataRelease> submit(int dataReleaseId) =>
      _governanceAction(dataReleaseId, 'submit');

  Future<Map<String, dynamic>> validation(int dataReleaseId) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/governance/data-releases/$dataReleaseId/validation',
      ),
    );
    if (response.statusCode != 200) {
      throw StateError(
        'Data release validation request failed: ${response.statusCode}',
      );
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid data release validation response.');
    }
    return Map<String, dynamic>.from(body['data'] as Map);
  }

  Future<DataRelease> review({
    required int dataReleaseId,
    required String decision,
    required String comments,
  }) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/governance/data-releases/$dataReleaseId/review',
        method: 'POST',
        body: {'decision': decision, 'comments': comments},
      ),
    );
    return _parseOne(response, 200);
  }

  Future<DataRelease> returnToDraft(int dataReleaseId) =>
      _governanceAction(dataReleaseId, 'return-to-draft');

  Future<DataRelease> publish(int dataReleaseId) =>
      _governanceAction(dataReleaseId, 'publish');

  Future<DataRelease> archive(int dataReleaseId) =>
      _governanceAction(dataReleaseId, 'archive');

  Future<Map<String, dynamic>> compare({
    required int baseReleaseId,
    required int targetReleaseId,
  }) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path:
            '/staff/governance/data-releases/compare?base_release_id=$baseReleaseId&target_release_id=$targetReleaseId',
      ),
    );
    if (response.statusCode != 200) {
      throw StateError('Data release compare failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid data release compare response.');
    }
    return Map<String, dynamic>.from(body['data'] as Map);
  }

  Future<Map<String, dynamic>> importBatch({
    required int dataReleaseId,
    required List<Map<String, Object?>> foodItems,
  }) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/governance/data-releases/$dataReleaseId/import',
        method: 'POST',
        body: {'food_items': foodItems},
      ),
    );
    if (response.statusCode == 201 && response.body is Map<String, dynamic>) {
      return Map<String, dynamic>.from(response.body as Map);
    }
    if (response.statusCode == 422 && response.body is Map<String, dynamic>) {
      return {
        ...Map<String, dynamic>.from(response.body as Map),
        'failed': true,
      };
    }
    throw StateError('Batch import failed: ${response.statusCode}');
  }

  Future<DataRelease> _governanceAction(
    int dataReleaseId,
    String action,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/governance/data-releases/$dataReleaseId/$action',
        method: 'POST',
      ),
    );
    return _parseOne(response, 200);
  }

  DataRelease _parseOne(ApiResponse response, int successStatus) {
    if (response.statusCode != successStatus) {
      throw StateError('Data release request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid data release response.');
    }
    return DataRelease.fromJson(Map<String, dynamic>.from(body['data'] as Map));
  }
}
