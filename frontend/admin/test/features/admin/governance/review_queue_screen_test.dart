import 'package:admin/config/theme/admin_theme.dart';
import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/governance/presentation/review_queue_screen.dart';
import 'package:admin/features/admin/reference_data/data/data_release_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubApiConsumer implements ApiConsumer {
  _StubApiConsumer(this.releases);

  final List<Map<String, Object?>> releases;
  final List<ApiRequest> requests = [];

  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    requests.add(request);
    return ApiResponse(
      statusCode: 200,
      body: {
        'data': releases,
        'meta': {
          'current_page': 1,
          'last_page': 1,
          'total': releases.length,
        },
      },
    );
  }
}

void main() {
  testWidgets('review queue displays in_review releases in Arabic', (
    tester,
  ) async {
    final api = _StubApiConsumer([
      {
        'data_release_id': 7,
        'data_source_id': 2,
        'version_label': '2027.1',
        'release_date': '2027-01-01',
        'imported_at': '2026-12-27T00:00:00Z',
        'release_status': 'in_review',
        'notes': 'Ready for review.',
        'published_at': null,
        'data_source': {
          'data_source_id': 2,
          'source_code': 'FCT-2027',
          'source_name': 'FCT 2027',
        },
      },
    ]);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AdminTheme.dark,
        home: ReviewQueueScreen(
          repository: DataReleaseRepository(apiConsumer: api),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(api.requests.single.path, contains('release_status=in_review'));
    expect(find.text('طابور المراجعة'), findsWidgets);
    expect(find.text('2027.1'), findsOneWidget);
    expect(find.text('FCT 2027'), findsOneWidget);
    expect(find.text('قيد المراجعة'), findsOneWidget);
  });

  testWidgets('review queue shows empty state when no releases await review', (
    tester,
  ) async {
    final api = _StubApiConsumer(const []);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AdminTheme.light,
        home: ReviewQueueScreen(
          repository: DataReleaseRepository(apiConsumer: api),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('No data releases are currently awaiting review.'),
      findsOneWidget,
    );
  });
}
