import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/reference_data/data/measurement_unit_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockApiConsumer extends Mock implements ApiConsumer {}

void main() {
  setUpAll(() {
    registerFallbackValue(const ApiRequest(path: '/fallback'));
  });

  test('maps measurement unit API response to domain entities', () async {
    final api = MockApiConsumer();
    when(() => api.send(any())).thenAnswer(
      (_) async => const ApiResponse(
        statusCode: 200,
        body: {
          'data': [
            {
              'unit_id': 1,
              'unit_code': 'g',
              'name_ar': 'جرام',
              'name_en': 'gram',
              'symbol': 'g',
              'dimension': 'mass',
              'factor_to_base': '1.00000000',
              'base_unit_code': 'g',
              'is_active': true,
            },
          ],
        },
      ),
    );

    final units = await MeasurementUnitRepository(apiConsumer: api).list();

    expect(units, hasLength(1));
    expect(units.single.unitCode, 'g');
    expect(units.single.nameAr, 'جرام');
  });

  test('throws for a non-success API response', () async {
    final api = MockApiConsumer();
    when(
      () => api.send(any()),
    ).thenAnswer((_) async => const ApiResponse(statusCode: 401, body: null));

    expect(
      MeasurementUnitRepository(apiConsumer: api).list(),
      throwsA(isA<StateError>()),
    );
  });
}
