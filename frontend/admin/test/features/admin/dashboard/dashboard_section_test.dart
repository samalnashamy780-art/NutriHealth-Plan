import 'package:admin/config/theme/admin_theme.dart';
import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/dashboard/data/dashboard_repository.dart';
import 'package:admin/features/admin/dashboard/presentation/dashboard_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubDashboardApi implements ApiConsumer {
  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    return const ApiResponse(
      statusCode: 200,
      body: {
        'data': {
          'counts': {
            'food_items': 10,
            'active_food_items': 9,
            'recipes': 4,
            'criteria': 6,
            'data_releases': 2,
            'pending_reviews': 1,
            'users': 5,
          },
          'quality': {
            'food_items_with_nutrients': 8,
            'food_items_with_portions': 6,
            'food_items_with_allergens': 4,
            'food_items_missing_nutrients': 2,
            'food_items_missing_allergens': 6,
            'recipes_pending_review': 0,
          },
        },
      },
    );
  }
}

void main() {
  testWidgets('dashboard section displays Arabic KPIs and quality bars', (
    tester,
  ) async {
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
        home: Scaffold(
          body: SingleChildScrollView(
            child: DashboardSection(
              repository: DashboardRepository(apiConsumer: _StubDashboardApi()),
              hasSession: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('الأصناف الغذائية'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('مؤشرات جودة البيانات'), findsOneWidget);
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(find.text('يحتاج عملًا'), findsOneWidget);
  });
}
