import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/services/live_chart_candles.dart';
import 'package:binance_quant_ui/widgets/candlestick_chart_widget.dart';
import 'package:binance_quant_ui/widgets/chart/superchart_painters.dart';

void main() {
  testWidgets('expanded chart repaints when live candle arrives without pointer interaction', (tester) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final candles = parseLiveKlines([for (var i = 1; i <= 20; i++) [i * 900000, '10', '12', '9', '11', '5']], '15m');
    final feed = ValueNotifier<LiveCandleSnapshot?>(null);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: CandlestickChartWidget(
      candles: candles, liveCandles: feed, symbol: 'BTC/USDT', timeframe: '15m',
      entryPrice: 10, stopLoss: 9, takeProfit1: 12, takeProfit2: 13)))));
    await tester.tap(find.text('ملء الشاشة'));
    await tester.pumpAndSettle();
    final painterFinder = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is SuperchartMainPainter);
    final before = tester.widgetList<CustomPaint>(painterFinder).last.painter;
    feed.value = LiveCandleSnapshot('BTCUSDT', '15m', parseLiveKlines([[18000000, '10', '15', '9', '14', '8']], '15m'), DateTime.now());
    await tester.pump();
    await tester.pump();
    final after = tester.widgetList<CustomPaint>(painterFinder).last.painter;
    expect(after, isNot(same(before)));
    expect((after as SuperchartMainPainter).visibleCandles.last.raw.close, 14);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('إغلاق الموسّع'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    feed.dispose();
  });
}

