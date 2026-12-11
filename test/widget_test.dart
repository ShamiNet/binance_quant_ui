import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:binance_quant_ui/screens/dashboard_screen.dart';
import 'package:binance_quant_ui/widgets/info_explain_box.dart';

void main() {
  testWidgets('Dashboard screen renders main title smoke test', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));

    expect(find.text('ارتقاء | منصة التحليل الكمي'), findsOneWidget);
  });
  testWidgets('narrow desktop keeps explanation mode accessible', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));
    final control = find.byTooltip('تبديل وضع الشرح (Ctrl)');
    expect(control, findsOneWidget);
    await tester.tap(control);
    expect(ExplainModeController.switchEnabled.value, isTrue);
    ExplainModeController.switchEnabled.value = false;
    await tester.pumpWidget(const SizedBox());
  });
}
