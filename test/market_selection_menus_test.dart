import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/widgets/market_selection_menus.dart';
import 'package:binance_quant_ui/screens/dashboard_screen.dart';

void main() {
  testWidgets(
    'market menus change symbol and timeframe and accept a validated custom Spot pair',
    (tester) async {
      final symbol = TextEditingController(text: 'BTC/USDT');
      String frame = '5m';
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, update) => MarketSelectionMenus(
                symbolController: symbol,
                timeframe: frame,
                timeframes: const ['1m', '5m', '15m'],
                onSymbolSelected: (value) => symbol.text = value,
                onTimeframeSelected: (value) => update(() => frame = value),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byTooltip('اختيار العملة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ETH/USDT'));
      await tester.pumpAndSettle();
      expect(symbol.text, 'ETH/USDT');
      await tester.tap(find.byTooltip('اختيار الفريم'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15m'));
      await tester.pumpAndSettle();
      expect(frame, '15m');
      await tester.tap(find.byTooltip('اختيار العملة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('عملة أخرى…'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'LINKUSDT');
      await tester.tap(find.text('اختيار'));
      await tester.pumpAndSettle();
      expect(symbol.text, 'LINK/USDT');
      await tester.pumpWidget(const SizedBox());
      symbol.dispose();
    },
  );
  testWidgets('selectors beside both live prices stay inside a 320px layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));
    expect(find.byType(MarketSelectionMenus), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
