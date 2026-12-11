import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/models/coin_report.dart';
import 'package:binance_quant_ui/widgets/coin_inspection_tab_view.dart';
import 'package:binance_quant_ui/widgets/candlestick_chart_widget.dart';
import 'package:binance_quant_ui/widgets/inspection/trade_advisory_banner.dart';

void main() {
  testWidgets('advisory remains visible when candle data is empty', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CandlestickChartWidget(
            candles: [],
            entryPrice: 1,
            stopLoss: 1,
            takeProfit1: 1,
            takeProfit2: 1,
            advisoryBanner: Text('empty chart advice'),
          ),
        ),
      ),
    );
    expect(find.text('empty chart advice'), findsOneWidget);
    expect(
      find.text('لا توجد بيانات شموع كافية للرسم البياني'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('advisory appears inside chart below legend and above candles', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final report = CoinInspectionReport.fromJson({
      'symbol': 'BTC/USDT',
      'timeframe': '1h',
      'price': 101,
      'candles': [
        {'timestamp': 1, 'open': 101, 'high': 103, 'low': 99, 'close': 102},
      ],
      'trade_advisory': {'headline': 'fixture advice', 'confirm_ticks': 1},
      'backtest': {'total_trades': 0, 'filtered_tops': 0},
      'expert_filters': {
        'mtf_consensus': {'bullish_frames': 0, 'bearish_frames': 0},
      },
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoinInspectionTabView(
            symbolController: controller,
            selectedTimeframe: '1h',
            isAutoRefresh: false,
            lastUpdatedAt: null,
            isInspecting: false,
            isTrainingAi: false,
            isServerOnline: false,
            report: report,
            errorMessage: null,
            onTimeframeChanged: (_) async {},
            onAutoRefreshChanged: (_) {},
            onTrainAiPressed: () async {},
            onInspectPressed: ([String? symbol]) async {},
            onBuyPressed: (_) {},
          ),
        ),
      ),
    );
    final chart = find.byType(CandlestickChartWidget);
    final banner = find.byType(TradeAdvisoryBanner);
    expect(find.descendant(of: chart, matching: banner), findsOneWidget);
    final legend = find.text('★ نقطة النصيحة');
    final paint = find
        .descendant(of: chart, matching: find.byType(CustomPaint))
        .last;
    expect(
      tester.getBottomLeft(legend).dy,
      lessThan(tester.getTopLeft(banner).dy),
    );
    expect(
      tester.getBottomLeft(banner).dy,
      lessThan(tester.getTopLeft(paint).dy),
    );
    expect(tester.takeException(), isNull);
  });
}
