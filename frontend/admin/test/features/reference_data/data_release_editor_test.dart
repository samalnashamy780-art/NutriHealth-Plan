import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/reference_data/data/data_release_repository.dart';
import 'package:admin/features/admin/reference_data/data/data_source_repository.dart';
import 'package:admin/features/admin/reference_data/domain/data_release.dart';
import 'package:admin/features/admin/reference_data/presentation/data_release_editor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FixtureApiConsumer implements ApiConsumer {
  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    if (request.path.endsWith('/validation')) {
      return const ApiResponse(
        statusCode: 200,
        body: {
          'data': {
            'data_release_id': 41,
            'release_status': 'approved',
            'submission': {'valid': true, 'blockers': []},
            'publication': {'valid': true, 'blockers': []},
          },
        },
      );
    }
    return const ApiResponse(
      statusCode: 200,
      body: {
        'data': [
          {
            'data_source_id': 9,
            'source_code': 'REF-SOURCE',
            'source_name': 'Reference source',
            'publisher': null,
            'publisher_type': 'academic',
            'description': null,
            'source_type': 'food_database',
            'publication_year': null,
            'source_url': null,
            'citation_text': null,
            'accessed_on': null,
            'license_note': null,
          },
        ],
        'meta': {
          'current_page': 1,
          'last_page': 1,
          'total': 1,
          'per_page': 100,
        },
      },
    );
  }
}

void main() {
  testWidgets('keeps non-draft release metadata read-only', (tester) async {
    final api = FixtureApiConsumer();
    const release = DataRelease(
      dataReleaseId: 41,
      dataSourceId: 9,
      sourceCode: 'REF-SOURCE',
      sourceName: 'Reference source',
      versionLabel: '2026.1',
      releaseDate: '2026-12-20',
      importedAt: '2026-12-20T12:00:00.000000Z',
      releaseStatus: 'approved',
      notes: 'Approved release',
      publishedAt: null,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DataReleaseEditorScreen(
          repository: DataReleaseRepository(apiConsumer: api),
          sourceRepository: DataSourceRepository(apiConsumer: api),
          release: release,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('This release is not a draft. Its metadata is read-only.'),
      findsOneWidget,
    );
    expect(find.text('Approved'), findsOneWidget);
    expect(
      tester
          .widgetList<EditableText>(find.byType(EditableText))
          .every((field) => field.readOnly),
      isTrue,
    );
    expect(find.byType(FilledButton), findsNothing);
  });
}
