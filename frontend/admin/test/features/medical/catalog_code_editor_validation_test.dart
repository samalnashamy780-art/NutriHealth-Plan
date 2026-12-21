import 'package:admin/config/localization/admin_strings.dart';
import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/medical/data/health_condition_repository.dart';
import 'package:admin/features/admin/medical/data/health_indicator_repository.dart';
import 'package:admin/features/admin/medical/presentation/health_condition_editor_screen.dart';
import 'package:admin/features/admin/medical/presentation/health_indicator_editor_screen.dart';
import 'package:admin/features/admin/reference_data/data/allergen_repository.dart';
import 'package:admin/features/admin/reference_data/data/measurement_unit_repository.dart';
import 'package:admin/features/admin/reference_data/presentation/allergen_editor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingApiConsumer implements ApiConsumer {
  final requests = <ApiRequest>[];

  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    requests.add(request);
    return const ApiResponse(statusCode: 200, body: {'data': []});
  }
}

Future<void> _expectInvalidCodeNotSubmitted(
  WidgetTester tester,
  Widget editor,
  _RecordingApiConsumer api,
) async {
  await tester.pumpWidget(MaterialApp(home: editor));
  await tester.pumpAndSettle();

  expect(
    find.text(AdminStrings.catalogCodeFormatHint(AdminLocale.en)),
    findsOneWidget,
  );
  await tester.enterText(find.byType(TextFormField).at(0), 'lowercase_1');
  await tester.enterText(find.byType(TextFormField).at(1), 'Test name');
  await tester.scrollUntilVisible(
    find.text('Save'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
  await tester.drag(find.byType(ListView), const Offset(0, 800));
  await tester.pumpAndSettle();

  expect(
    find.text(AdminStrings.invalidCatalogCodeFormat(AdminLocale.en)),
    findsOneWidget,
  );
  expect(api.requests.where((request) => request.method == 'POST'), isEmpty);
}

void main() {
  testWidgets('health indicator explains and rejects invalid code format', (
    tester,
  ) async {
    final api = _RecordingApiConsumer();
    await _expectInvalidCodeNotSubmitted(
      tester,
      HealthIndicatorEditorScreen(
        repository: HealthIndicatorRepository(apiConsumer: api),
        unitRepository: MeasurementUnitRepository(apiConsumer: api),
      ),
      api,
    );
  });

  testWidgets('health condition explains and rejects invalid optional code', (
    tester,
  ) async {
    final api = _RecordingApiConsumer();
    await _expectInvalidCodeNotSubmitted(
      tester,
      HealthConditionEditorScreen(
        repository: HealthConditionRepository(apiConsumer: api),
      ),
      api,
    );
  });

  testWidgets('allergen explains and rejects invalid optional code', (
    tester,
  ) async {
    final api = _RecordingApiConsumer();
    await _expectInvalidCodeNotSubmitted(
      tester,
      AllergenEditorScreen(repository: AllergenRepository(apiConsumer: api)),
      api,
    );
  });
}
