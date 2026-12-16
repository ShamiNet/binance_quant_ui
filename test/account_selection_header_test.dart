import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/widgets/dashboard/dashboard_app_bar_widgets.dart';

void main() {
  testWidgets('account selection changes labels and never reuses demo balance for unavailable main account', (tester) async {
    bool main = false;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: StatefulBuilder(builder: (context, update) => AccountSelectionHeader(
      mainAccount: main, loading: false, balance: main ? null : '25.12',
      error: main ? 'الحساب غير مربوط' : null,
      onChanged: (value) => update(() => main = value),
    )))));
    expect(find.text('25.12 USDT'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<bool>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الأساسي • قراءة فقط').last);
    await tester.pumpAndSettle();
    expect(main, isTrue);
    expect(find.text('25.12 USDT'), findsNothing);
    expect(find.text('الرصيد غير متاح'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<bool>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Testnet • تجريبي').last);
    await tester.pumpAndSettle();
    expect(main, isFalse);
    expect(find.text('25.12 USDT'), findsOneWidget);
  });
}
