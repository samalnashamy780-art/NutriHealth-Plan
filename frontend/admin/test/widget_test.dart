import 'package:admin/app/admin/admin_app.dart';
import 'package:admin/core/di/admin_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('foundation shell renders', (tester) async {
    await tester.pumpWidget(
      AdminApp(providers: AdminProviders.create()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nutrition Platform Administration'), findsOneWidget);
    expect(find.text('Administration foundation'), findsOneWidget);
  });
}
