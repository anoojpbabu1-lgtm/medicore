import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medicore_delivery/core/app_theme.dart';
import 'package:medicore_delivery/screens/login_screen.dart';

void main() {
  testWidgets('Unified Medi Core Ops login toggles between Delivery and Pharmacy',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const LoginScreen(),
      ),
    );

    expect(find.text('Medi Core Ops'), findsOneWidget);
    expect(find.text('Delivery Partner Portal'), findsOneWidget);
    expect(find.text('Sign In to Delivery Dashboard'), findsOneWidget);

    await tester.tap(find.text('Pharmacy'));
    await tester.pumpAndSettle();

    expect(find.text('Pharmacy Partner Portal'), findsOneWidget);
    expect(find.text('Sign In to Pharmacy Dashboard'), findsOneWidget);
  });
}
