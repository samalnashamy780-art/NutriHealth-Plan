import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/reference_data/data/measurement_unit_repository.dart';
import 'package:admin/features/admin/reference_data/presentation/measurement_unit_editor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class EditorApiConsumer implements ApiConsumer {
  ApiRequest? lastRequest;

  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    lastRequest = request;
    return const ApiResponse(
      statusCode: 201,
      body: {
        'data': {
          'unit_id': 2,
          'unit_code': 'kg',
          'name_ar': 'كيلوجرام',
          'name_en': null,
          'symbol': 'kg',
          'dimension': 'mass',
          'factor_to_base': '1000.00000000',
          'base_unit_code': 'g',
          'is_active': true,
        },
      },
    );
  }
}

void main() {
  testWidgets('submits create measurement unit form', (tester) async {
    final api = EditorApiConsumer();
    await tester.pumpWidget(
      MaterialApp(
        home: MeasurementUnitEditorScreen(
          repository: MeasurementUnitRepository(apiConsumer: api),
        ),
      ),
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'kg');
    await tester.enterText(fields.at(1), 'كيلوجرام');
    await tester.enterText(fields.at(2), 'kg');
    await tester.enterText(fields.at(5), 'g');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.lastRequest?.method, 'POST');
    expect(api.lastRequest?.body, isA<Map<String, Object?>>());
  });
}
