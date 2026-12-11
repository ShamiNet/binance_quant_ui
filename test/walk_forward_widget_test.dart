import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/services/quant_api_service.dart';
import 'package:binance_quant_ui/widgets/backtest/walk_forward_panel.dart';

class WalkForwardApi extends QuantApiService {
  @override
  Future<Map<String, dynamic>> runWalkForward({
    required String symbol,
    required String timeframe,
    int candles = 1555,
  }) async => {
    'symbol': symbol,
    'timeframe': timeframe,
    'tested_folds': 2,
    'initial_capital': 1050.0,
    'final_capital': 1060.0,
    'net_profit_usdt': 10.0,
    'max_drawdown_pct': 1.2,
    'sharpe_ratio': 0.7,
    'total_trades': 4,
    'folds': [],
    'equity_curve': [],
  };
}

void main() {
  testWidgets('walk forward displays independently evaluated fold result', (
    tester,
  ) async {
    final api = WalkForwardApi();
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: WalkForwardPanel(api: api, timeframe: '1h'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('تشغيل Walk-Forward'));
    await tester.pumpAndSettle();
    expect(find.textContaining('نوافذ الاختبار: 2'), findsOneWidget);
    expect(find.textContaining('نموذج جديد'), findsWidgets);
  });
}
