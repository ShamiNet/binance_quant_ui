import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/models/coin_report.dart';
import 'package:binance_quant_ui/widgets/coin_inspection_tab_view.dart';
import 'package:binance_quant_ui/widgets/candlestick_chart_widget.dart';
import 'package:binance_quant_ui/widgets/inspection/trade_advisory_banner.dart';
import 'package:binance_quant_ui/widgets/chart/superchart_toolbars.dart';
import 'package:binance_quant_ui/widgets/chart/superchart_painters.dart';

void main() {
  testWidgets(
    'a late report from another coin or timeframe never shows its chart or advice',
    (tester) async {
      final controller = TextEditingController(text: 'ETH/USDT');
      final report = CoinInspectionReport.fromJson({
        'symbol': 'BTC/USDT',
        'timeframe': '1h',
        'price': 45000,
        'candles': [
          {
            'timestamp': 1,
            'open': 45000,
            'high': 45010,
            'low': 44990,
            'close': 45005,
          },
        ],
        'trade_advisory': {'headline': 'stale BTC advice'},
      });
      Widget view(String timeframe) => MaterialApp(
        home: Scaffold(
          body: CoinInspectionTabView(
            symbolController: controller,
            selectedTimeframe: timeframe,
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
      );
      await tester.pumpWidget(view('1h'));
      expect(find.byType(CandlestickChartWidget), findsNothing);
      expect(find.text('stale BTC advice'), findsNothing);
      controller.text = 'BTC/USDT';
      await tester.pumpWidget(view('15m'));
      expect(find.byType(CandlestickChartWidget), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );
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
  testWidgets(
    'advisory remains inside chart above workspace controls and candles',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = TextEditingController(text: 'BTC/USDT');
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
      final toolbar = find.descendant(
        of: chart,
        matching: find.byType(SuperchartTopToolbar),
      );
      final paint = find.descendant(
        of: chart,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint && widget.painter is SuperchartMainPainter,
        ),
      );
      expect(toolbar, findsOneWidget);
      expect(paint, findsOneWidget);
      expect(find.text('fixture advice'), findsOneWidget);
      expect(
        tester.getBottomLeft(banner).dy,
        lessThan(tester.getTopLeft(toolbar).dy),
      );
      expect(
        tester.getBottomLeft(toolbar).dy,
        lessThan(tester.getTopLeft(paint).dy),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
