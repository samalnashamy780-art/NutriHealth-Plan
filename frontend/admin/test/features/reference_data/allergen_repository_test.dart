import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/reference_data/data/allergen_repository.dart';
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

const allergen = {
  'allergen_id': 7,
  'allergen_code': 'TEST_ALLERGEN',
  'name_ar': 'مسبّب اختبار',
  'name_en': 'Test allergen',
  'description': 'Synthetic test record.',
  'is_active': true,
};

void main() {
  test('lists and maps allergens', () async {
    final api = FixtureApiConsumer([
      const ApiResponse(
        statusCode: 200,
        body: {
          'data': [allergen],
          'meta': {
            'current_page': 1,
            'last_page': 1,
            'total': 1,
            'per_page': 25,
          },
        },
      ),
    ]);

    final page = await AllergenRepository(
      apiConsumer: api,
    ).list(search: 'TEST');

    expect(api.requests.single.path, contains('/staff/reference/allergens'));
    expect(page.allergens.single.nameAr, 'مسبّب اختبار');
  });

  test('creates and updates allergens', () async {
    final api = FixtureApiConsumer([
      const ApiResponse(statusCode: 201, body: {'data': allergen}),
      const ApiResponse(statusCode: 200, body: {'data': allergen}),
    ]);
    final repository = AllergenRepository(apiConsumer: api);

    await repository.create({
      'allergen_code': 'TEST_ALLERGEN',
      'name_ar': 'مسبّب اختبار',
    });
    await repository.update(7, {'is_active': false});

    expect(api.requests[0].method, 'POST');
    expect(api.requests[1].method, 'PATCH');
    expect(api.requests[1].path, '/staff/reference/allergens/7');
  });
}
