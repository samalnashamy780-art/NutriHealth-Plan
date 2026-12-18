import 'dart:io';

import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/reference_data/data/measurement_unit_repository.dart';
import 'package:admin/features/admin/reference_data/presentation/measurement_unit_import_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class ImportApiConsumer implements ApiConsumer {
  ApiRequest? lastRequest;

  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    lastRequest = request;
    return const ApiResponse(
      statusCode: 200,
      body: {
        'data': {
          'filename': 'units.csv',
          'accepted_rows': 2,
          'inserted_rows': 2,
          'updated_rows': 0,
          'rejected_rows': 0,
        },
      },
    );
  }
}

void main() {
  testWidgets('submits CSV import path', (tester) async {
    final api = ImportApiConsumer();
    await tester.pumpWidget(
      MaterialApp(
        home: MeasurementUnitImportScreen(
          repository: MeasurementUnitRepository(apiConsumer: api),
        ),
      ),
    );

    await tester.enterText(
      find.byType(TextField),
      '${Directory.systemTemp.path}${Platform.pathSeparator}units.csv',
    );
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();

    expect(api.lastRequest?.method, 'POST');
    expect(api.lastRequest?.multipartFieldName, 'file');
  });

  test('repository sends multipart CSV request', () async {
    final api = ImportApiConsumer();
    final file = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}measurement_units_test.csv',
    );
    await file.writeAsString('unit_code,name_ar\n');

    await MeasurementUnitRepository(apiConsumer: api).importCsv(file.path);

    expect(api.lastRequest?.multipartFilePath, file.path);
    await file.delete();
  });
}
