import '../../../../core/api/api_consumer.dart';
import '../domain/health_condition.dart';

class HealthConditionRepository {
  HealthConditionRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<List<HealthCondition>> listAll() async {
    final response = await apiConsumer.send(
      const ApiRequest(path: '/staff/medical/health-conditions?per_page=100'),
    );
    if (response.statusCode != 200) {
      throw StateError(
        'Health conditions request failed: ${response.statusCode}',
      );
    }
    final body = response.body;
    if (body is! Map || body['data'] is! List) {
      throw const FormatException('Invalid health conditions response.');
    }
    return (body['data'] as List)
        .map(
          (item) =>
              HealthCondition.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<HealthCondition> create(Map<String, Object?> payload) async =>
      _parseOne(
        await apiConsumer.send(
          ApiRequest(
            path: '/staff/medical/health-conditions',
            method: 'POST',
            body: payload,
          ),
        ),
        201,
      );

  Future<HealthCondition> update(int id, Map<String, Object?> payload) async =>
      _parseOne(
        await apiConsumer.send(
          ApiRequest(
            path: '/staff/medical/health-conditions/$id',
            method: 'PATCH',
            body: payload,
          ),
        ),
        200,
      );

  HealthCondition _parseOne(ApiResponse response, int status) {
    if (response.statusCode != status) {
      throw StateError(
        'Health condition request failed: ${response.statusCode}',
      );
    }
    final body = response.body;
    if (body is! Map || body['data'] is! Map) {
      throw const FormatException('Invalid health condition response.');
    }
    return HealthCondition.fromJson(
      Map<String, dynamic>.from(body['data'] as Map),
    );
  }
}

class DiseaseStageRepository {
  DiseaseStageRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<List<DiseaseStage>> listAll() async {
    final response = await apiConsumer.send(
      const ApiRequest(path: '/staff/medical/disease-stages?per_page=100'),
    );
    if (response.statusCode != 200) {
      throw StateError('Disease stages request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map || body['data'] is! List) {
      throw const FormatException('Invalid disease stages response.');
    }
    return (body['data'] as List)
        .map(
          (item) =>
              DiseaseStage.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<DiseaseStage> create(Map<String, Object?> payload) async => _parseOne(
    await apiConsumer.send(
      ApiRequest(
        path: '/staff/medical/disease-stages',
        method: 'POST',
        body: payload,
      ),
    ),
    201,
  );

  Future<DiseaseStage> update(int id, Map<String, Object?> payload) async =>
      _parseOne(
        await apiConsumer.send(
          ApiRequest(
            path: '/staff/medical/disease-stages/$id',
            method: 'PATCH',
            body: payload,
          ),
        ),
        200,
      );

  DiseaseStage _parseOne(ApiResponse response, int status) {
    if (response.statusCode != status) {
      throw StateError('Disease stage request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map || body['data'] is! Map) {
      throw const FormatException('Invalid disease stage response.');
    }
    return DiseaseStage.fromJson(
      Map<String, dynamic>.from(body['data'] as Map),
    );
  }
}
