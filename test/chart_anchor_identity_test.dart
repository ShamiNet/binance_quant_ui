import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/models/coin_report.dart';
import 'package:binance_quant_ui/widgets/candlestick_chart_widget.dart';
import 'package:binance_quant_ui/widgets/chart/superchart_models.dart';
import 'package:binance_quant_ui/widgets/chart/superchart_overlay_painter.dart';

void main() {
  for (final tool in ChartDrawingTool.values.where(
    (tool) => tool != ChartDrawingTool.crosshair,
  )) {
    testWidgets('${tool.name} keeps candle identity and clears market state', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final epoch = DateTime.utc(2026, 12, 11).millisecondsSinceEpoch;
      List<CandlePoint> candles(int first, {bool seconds = false}) =>
          List.generate(
            90,
            (index) => CandlePoint.fromJson({
              'timestamp': seconds
                  ? (epoch + Duration(hours: first + index).inMilliseconds) ~/
                        Duration.millisecondsPerSecond
                  : epoch + Duration(hours: first + index).inMilliseconds,
              'open': 101,
              'high': 103,
              'low': 99,
              'close': 102,
            }),
          );
      Future<void> show(
        int first, {
        String symbol = 'BTC',
        String timeframe = '1h',
        bool seconds = false,
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: CandlestickChartWidget(
                  candles: candles(first, seconds: seconds),
                  symbol: symbol,
                  timeframe: timeframe,
                  entryPrice: 101,
                  stopLoss: 99,
                  takeProfit1: 103,
                  takeProfit2: 105,
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }

      Finder overlayFinder() => find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is SuperchartOverlayPainter,
      );
      SuperchartOverlayPainter overlay() =>
          (tester.widget<CustomPaint>(overlayFinder()).painter!
              as SuperchartOverlayPainter);
      Future<void> draw({bool draft = false}) async {
        await tester.tap(find.byTooltip(tool.labelAr));
        await tester.pump();
        final rect = tester.getRect(overlayFinder());
        await tester.tapAt(rect.topLeft + Offset(rect.width * .4, 90));
        await tester.pump(const Duration(milliseconds: 350));
        if (tool != ChartDrawingTool.horizontalLine && !draft) {
          await tester.tapAt(rect.topLeft + Offset(rect.width * .6, 140));
          await tester.pump(const Duration(milliseconds: 350));
        }
      }

      await show(0);
      await draw();
      expect(overlay().drawings, hasLength(1));
      final initial = overlay().drawings.single;
      await show(1, seconds: true, symbol: 'btc/usdt');
      final shifted = overlay().drawings.single;
      expect(shifted.start.candleIndex, initial.start.candleIndex - 1);
      expect(shifted.end!.candleIndex, initial.end!.candleIndex - 1);
      expect(shifted.start.price, initial.start.price);
      await show(89);
      expect(overlay().drawings, isEmpty);
      await draw();
      await show(89, symbol: 'ETH');
      expect(overlay().drawings, isEmpty);
      expect(overlay().selectedDrawingId, isNull);
      await draw(draft: true);
      await show(89, symbol: 'ETH', timeframe: '4h');
      expect(overlay().drawings, isEmpty);
      expect(overlay().draftDrawing, isNull);
      expect(overlay().selectedDrawingId, isNull);
    });
  }
}
