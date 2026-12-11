import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/models/coin_report.dart';
import 'package:binance_quant_ui/widgets/candlestick_chart_widget.dart';

void main() {
  testWidgets('candles stay fixed across advice and signal changes', (tester) async {
    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Future<Offset> position(Widget? advice, String signal) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body:
        SingleChildScrollView(child: CandlestickChartWidget(
          candles: [CandlePoint.fromJson({
            'timestamp': 1, 'open': 101, 'high': 103, 'low': 99,
            'close': 102, 'signal': signal,
          })],
          entryPrice: 101, stopLoss: 99, takeProfit1: 103, takeProfit2: 105,
          advisoryBanner: advice,
        )),
      )));
      expect(tester.takeException(), isNull);
      return tester.getTopLeft(find.descendant(
        of: find.byType(CandlestickChartWidget), matching: find.byType(CustomPaint),
      ).last);
    }
    final initial = await position(null, 'HOLD');
    expect(await position(const Text('advice'), 'BOTTOM'), initial);
    expect(await position(Text(List.filled(90, 'long advice').join(' ')), 'BUY'), initial);
    expect(await position(null, 'HOLD'), initial);
  });
}
