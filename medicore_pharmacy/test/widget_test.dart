import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medicore_pharmacy/core/app_theme.dart';
import 'package:medicore_pharmacy/screens/login_screen.dart';

void main() {
  testWidgets('Unified Medi Core Ops login toggles between Pharmacy and Delivery',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const LoginScreen(),
      ),
    );

    expect(find.text('Medi Core Ops'), findsOneWidget);
    expect(find.text('Pharmacy Partner Portal'), findsOneWidget);
    expect(find.text('Sign In to Pharmacy Dashboard'), findsOneWidget);

    await tester.tap(find.text('Delivery'));
    await tester.pumpAndSettle();

    expect(find.text('Delivery Partner Portal'), findsOneWidget);
    expect(find.text('Sign In to Delivery Dashboard'), findsOneWidget);
  });
}
