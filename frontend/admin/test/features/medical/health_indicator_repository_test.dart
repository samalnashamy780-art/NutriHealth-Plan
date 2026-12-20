import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/medical/data/health_indicator_repository.dart';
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

const indicator = {
  'health_indicator_id': 12,
  'indicator_code': 'TEST_WEIGHT',
  'name_ar': 'الوزن',
  'name_en': 'Weight',
  'indicator_type': 'anthropometric',
  'default_unit_id': 3,
  'default_unit': null,
  'value_kind': 'numeric',
  'description': null,
  'is_active': true,
};

void main() {
  test('lists and maps health indicators', () async {
    final api = FixtureApiConsumer([
      const ApiResponse(
        statusCode: 200,
        body: {
          'data': [indicator],
          'meta': {
            'current_page': 1,
            'last_page': 1,
            'total': 1,
            'per_page': 25,
          },
        },
      ),
    ]);

    final page = await HealthIndicatorRepository(
      apiConsumer: api,
    ).list(search: 'WEIGHT');

    expect(
      api.requests.single.path,
      contains('/staff/medical/health-indicators'),
    );
    expect(page.indicators.single.indicatorCode, 'TEST_WEIGHT');
  });

  test('creates and updates health indicators', () async {
    final api = FixtureApiConsumer([
      const ApiResponse(statusCode: 201, body: {'data': indicator}),
      const ApiResponse(statusCode: 200, body: {'data': indicator}),
    ]);
    final repository = HealthIndicatorRepository(apiConsumer: api);

    await repository.create({
      'indicator_code': 'TEST_WEIGHT',
      'name_ar': 'الوزن',
      'indicator_type': 'anthropometric',
      'value_kind': 'numeric',
      'default_unit_id': 3,
    });
    await repository.update(12, {'name_en': 'Body weight'});

    expect(api.requests[0].method, 'POST');
    expect(api.requests[1].method, 'PATCH');
    expect(api.requests[1].path, '/staff/medical/health-indicators/12');
  });
}
