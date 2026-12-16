import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/widgets/header_market_price.dart';
import 'package:binance_quant_ui/services/live_chart_candles.dart';
import 'package:binance_quant_ui/models/coin_report.dart';
import 'package:binance_quant_ui/screens/dashboard_screen.dart';

void main() {
  testWidgets('header uses shared quote and hides previous coin immediately', (
    tester,
  ) async {
    final symbol = TextEditingController(text: 'BTC');
    final quote = ValueNotifier<LiveCandleSnapshot?>(
      LiveCandleSnapshot('BTCUSDT', '5m', [
        CandlePoint.fromJson({
          'timestamp': 1,
          'open': 45120,
          'high': 45124,
          'low': 45119,
          'close': 45123.45,
          'volume': 1,
        }),
      ], DateTime.now()),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 250,
            child: HeaderMarketPrice(snapshot: quote, symbolController: symbol),
          ),
        ),
      ),
    );
    expect(find.text('BTCUSDT  45123.45'), findsOneWidget);
    symbol.text = 'ETH/USDT';
    await tester.pump();
    expect(find.text('BTCUSDT  45123.45'), findsNothing);
    expect(find.text('ETHUSDT  —'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    symbol.dispose();
    quote.dispose();
  });
  testWidgets('phone header keeps price beside app name without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));
    expect(find.byType(HeaderMarketPrice), findsOneWidget);
    expect(find.text('ارتقاء'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
