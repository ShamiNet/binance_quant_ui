import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/models/backtest_result.dart';
import 'package:binance_quant_ui/services/quant_api_service.dart';
import 'package:binance_quant_ui/widgets/backtest/strategy_optimizer_panel.dart';

class OptimizerApi extends QuantApiService {
  final pending = Completer<List<OptimizeConfigItem>>();
  @override
  Future<List<OptimizeConfigItem>> optimizeSymbolStrategy({
    required String symbol,
    required String timeframe,
    required int candles,
    required double initialCapital,
    required double tradeAmountUsdt,
  }) => pending.future;
}

void main() {
  Widget panel(OptimizerApi api, String timeframe) => MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: StrategyOptimizerPanel(
          apiService: api,
          timeframe: timeframe,
          candles: 555,
          initialCapital: 1050,
          tradeAmountUsdt: 250,
          onApplyConfig: (_) {},
        ),
      ),
    ),
  );

  testWidgets('results for an old timeframe cannot be applied to a new one', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1555, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = OptimizerApi();
    await tester.pumpWidget(panel(api, '1h'));
    await tester.tap(find.text('اكتشاف أفضل SL / TP / AI'));
    await tester.pump();
    await tester.pumpWidget(panel(api, '4h'));
    api.pending.complete([
      OptimizeConfigItem.fromJson({
        'min_ai_confidence': 56.0,
        'sl_mult': 1.7,
        'tp_mult': 2.8,
      }),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('تطبيق على المحفظة'), findsNothing);
  });
}
