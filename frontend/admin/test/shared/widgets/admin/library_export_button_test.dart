import 'package:admin/config/theme/admin_theme.dart';
import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/shared/widgets/admin/library_export_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubExportApi implements ApiConsumer {
  final List<ApiRequest> requests = [];

  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    requests.add(request);
    return const ApiResponse(
      statusCode: 200,
      body: {
        'data': {
          'exported_at': '2026-12-27T00:00:00Z',
          'sections': ['data_sources'],
          'library': {
            'data_sources': [
              {'source_name': 'FCT 2027'},
            ],
          },
        },
      },
    );
  }
}

void main() {
  testWidgets('LibraryExportButton fetches and displays JSON in Arabic', (
    tester,
  ) async {
    final api = _StubExportApi();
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
        home: LibraryExportScope(
          apiConsumer: api,
          child: Scaffold(
            appBar: AppBar(actions: const [LibraryExportButton()]),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('تصدير المكتبة JSON'));
    await tester.pumpAndSettle();

    expect(
      api.requests.single.path,
      '/staff/administration/library-export',
    );
    expect(find.text('تصدير المكتبة (JSON)'), findsOneWidget);
    expect(find.textContaining('FCT 2027'), findsOneWidget);
    expect(find.text('نسخ'), findsOneWidget);
  });

  testWidgets('LibraryExportButton hides gracefully without scope', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: LibraryExportButton())),
    );

    expect(find.byIcon(Icons.download_outlined), findsNothing);
  });
}
