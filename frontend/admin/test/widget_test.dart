import 'package:admin/app/admin/admin_app.dart';
import 'package:admin/core/di/admin_providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('foundation shell renders in English', (tester) async {
    await tester.pumpWidget(
      AdminApp(providers: AdminProviders.create(), locale: const Locale('en')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nutrition Platform Administration'), findsOneWidget);
    expect(find.text('Administration foundation'), findsOneWidget);
  });

  testWidgets('foundation shell renders in Arabic', (tester) async {
    await tester.pumpWidget(
      AdminApp(providers: AdminProviders.create(), locale: const Locale('ar')),
    );
    await tester.pumpAndSettle();

    expect(find.text('إدارة منصة التغذية'), findsOneWidget);
    expect(find.text('أساس تطبيق الإدارة'), findsOneWidget);
  });
}
