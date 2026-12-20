import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/reference_data/data/nutrient_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class FixtureApiConsumer implements ApiConsumer {
  FixtureApiConsumer(this.response);

  final ApiResponse response;
  ApiRequest? lastRequest;

  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    lastRequest = request;
    return response;
  }
}

class PaginatedApiConsumer implements ApiConsumer {
  final requests = <ApiRequest>[];

  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    requests.add(request);
    final page = Uri.parse(request.path).queryParameters['page'];
    final item = Map<String, dynamic>.from(nutrient)
      ..['nutrient_id'] = page == '1' ? 8 : 9
      ..['nutrient_code'] = page == '1' ? 'VITAMIN_C' : 'VITAMIN_D';

    return ApiResponse(
      statusCode: 200,
      body: {
        'data': [item],
        'meta': {
          'current_page': int.parse(page!),
          'last_page': 2,
          'total': 101,
          'per_page': 100,
        },
      },
    );
  }
}

const unit = {
  'unit_id': 3,
  'unit_code': 'MG',
  'name_ar': 'ملليجرام',
  'name_en': 'Milligram',
  'symbol': 'mg',
  'dimension': 'mass',
  'factor_to_base': '0.00100000',
  'base_unit_code': 'g',
  'is_active': true,
};

const nutrient = {
  'nutrient_id': 8,
  'nutrient_code': 'VITAMIN_C',
  'name_ar': 'فيتامين ج',
  'name_en': 'Vitamin C',
  'nutrient_group': 'vitamin',
  'unit_id': 3,
  'measurement_unit': unit,
  'description': null,
  'is_active': true,
};

void main() {
  test('lists and maps nutrients with filters and measurement units', () async {
    final apiConsumer = FixtureApiConsumer(
      const ApiResponse(
        statusCode: 200,
        body: {
          'data': [nutrient],
          'meta': {
            'current_page': 2,
            'last_page': 4,
            'total': 80,
            'per_page': 25,
          },
        },
      ),
    );

    final page = await NutrientRepository(apiConsumer: apiConsumer).list(
      page: 2,
      search: 'vitamin c',
      nutrientGroup: 'vitamin',
      isActive: false,
    );

    expect(apiConsumer.lastRequest?.path, contains('search=vitamin+c'));
    expect(apiConsumer.lastRequest?.path, contains('nutrient_group=vitamin'));
    expect(apiConsumer.lastRequest?.path, contains('is_active=false'));
    expect(page.currentPage, 2);
    expect(page.lastPage, 4);
    expect(page.total, 80);
    expect(page.nutrients.single.nutrientCode, 'VITAMIN_C');
    expect(page.nutrients.single.measurementUnit.symbol, 'mg');
  });

  test('loads measurement-unit options from nutrient lookups', () async {
    final apiConsumer = FixtureApiConsumer(
      const ApiResponse(
        statusCode: 200,
        body: {
          'data': {
            'measurement_units': [unit],
          },
        },
      ),
    );

    final units = await NutrientRepository(apiConsumer: apiConsumer).lookups();

    expect(apiConsumer.lastRequest?.path, '/staff/reference/nutrients/lookups');
    expect(units.single.unitId, 3);
    expect(units.single.isActive, isTrue);
  });

  test('loads all active nutrients across result pages', () async {
    final apiConsumer = PaginatedApiConsumer();

    final nutrients = await NutrientRepository(
      apiConsumer: apiConsumer,
    ).listAll(isActive: true);

    expect(nutrients.map((item) => item.nutrientId), [8, 9]);
    expect(apiConsumer.requests, hasLength(2));
    expect(apiConsumer.requests[0].path, contains('per_page=100'));
    expect(apiConsumer.requests[1].path, contains('page=2'));
  });
}
