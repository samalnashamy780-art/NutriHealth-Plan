import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/medical/data/health_condition_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class FixtureApiConsumer implements ApiConsumer {
  FixtureApiConsumer(this.responses);
  final List<ApiResponse> responses;
  final requests = <ApiRequest>[];

  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    requests.add(request);
    return responses.removeAt(0);
  }
}

void main() {
  test('lists and maps health conditions', () async {
    final api = FixtureApiConsumer([
      const ApiResponse(
        statusCode: 200,
        body: {
          'data': [
            {
              'health_condition_id': 5,
              'condition_code': 'TEST_CONDITION',
              'name_ar': 'حالة اختبار',
              'name_en': 'Test condition',
              'condition_category': 'metabolic',
              'description': null,
              'is_active': true,
            },
          ],
          'meta': {
            'current_page': 1,
            'per_page': 100,
            'total': 1,
            'last_page': 1,
          },
        },
      ),
    ]);

    final conditions = await HealthConditionRepository(
      apiConsumer: api,
    ).listAll();

    expect(conditions.single.healthConditionId, 5);
    expect(
      api.requests.single.path,
      '/staff/medical/health-conditions?per_page=100',
    );
  });

  test('creates and updates disease stages', () async {
    final api = FixtureApiConsumer([
      const ApiResponse(
        statusCode: 201,
        body: {
          'data': {
            'disease_stage_id': 9,
            'health_condition_id': 5,
            'classification_system': 'test_system',
            'stage_code': 'stage_1',
            'name_ar': 'المرحلة الأولى',
            'name_en': null,
            'stage_definition_notes': null,
            'display_order': 1,
            'data_source_id': 3,
          },
        },
      ),
      const ApiResponse(
        statusCode: 200,
        body: {
          'data': {
            'disease_stage_id': 9,
            'health_condition_id': 5,
            'classification_system': 'test_system',
            'stage_code': 'stage_1',
            'name_ar': 'المرحلة الأولى',
            'name_en': 'Stage one',
            'stage_definition_notes': null,
            'display_order': 1,
            'data_source_id': 3,
          },
        },
      ),
    ]);
    final repository = DiseaseStageRepository(apiConsumer: api);

    await repository.create({
      'health_condition_id': 5,
      'classification_system': 'test_system',
      'stage_code': 'stage_1',
      'name_ar': 'المرحلة الأولى',
      'display_order': 1,
      'data_source_id': 3,
    });
    await repository.update(9, {'name_en': 'Stage one'});

    expect(api.requests[0].method, 'POST');
    expect(api.requests[1].method, 'PATCH');
  });
}
