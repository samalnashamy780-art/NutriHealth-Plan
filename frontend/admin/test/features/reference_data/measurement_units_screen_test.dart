import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/reference_data/data/measurement_unit_repository.dart';
import 'package:admin/features/admin/reference_data/presentation/measurement_units_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FixtureApiConsumer implements ApiConsumer {
  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    return const ApiResponse(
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
    );
  }
}

void main() {
  testWidgets('renders measurement units from repository', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MeasurementUnitsScreen(
          repository: MeasurementUnitRepository(
            apiConsumer: FixtureApiConsumer(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('جرام'), findsOneWidget);
    expect(find.text('g • mass'), findsOneWidget);
  });
}
