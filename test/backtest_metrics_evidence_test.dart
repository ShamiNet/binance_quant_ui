import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/models/backtest_result.dart';
import 'package:binance_quant_ui/widgets/backtest/backtest_metrics_grid.dart';

void main() {
  testWidgets(
    'undefined denominators and insufficient sample remain explicit',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1536);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final result = PortfolioBacktestResult.fromJson({
        'total_trades': 0,
        'profit_factor': null,
        'performance_summary': {
          'sortino_ratio': null,
          'sharpe_ratio': null,
          'expectancy_usdt': null,
          'total_fees': 0,
          'total_slippage_cost': 0,
        },
      });
      expect(result.profitFactor, isNull);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BacktestMetricsGrid(result: result),
            ),
          ),
        ),
      );
      expect(find.textContaining('الأرقام وصفية'), findsOneWidget);
      expect(find.text('غير معرّف (0 صفقة)'), findsOneWidget);
      expect(find.text('99.90'), findsNothing);
      expect(find.text('Sortino'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
