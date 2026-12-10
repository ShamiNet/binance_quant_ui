import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:binance_quant_ui/screens/dashboard_screen.dart';

void main() {
  testWidgets('Dashboard screen renders main title smoke test',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DashboardScreen(),
      ),
    );

    expect(
      find.text('منصة التحليل الكمي والذكاء الاصطناعي (Spot Only)'),
      findsOneWidget,
    );
  });
}