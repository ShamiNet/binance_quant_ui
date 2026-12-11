import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/models/coin_report.dart';
import 'package:binance_quant_ui/widgets/inspection/inspection_formatters.dart';

void main() {
  test('inspection buy signal preserves the approved strategy revision', () {
    final report = CoinInspectionReport.fromJson({
      'symbol': 'BTC/USDT', 'timeframe': '1h', 'strategy_revision': 3,
      'entry_price': 101.0, 'stop_loss': 97.6, 'take_profit_1': 106.6,
      'trade_advisory': {'confirm_ticks': 1},
      'backtest': {'total_trades': 0, 'filtered_tops': 0},
      'expert_filters': {'mtf_consensus': {'bullish_frames': 0, 'bearish_frames': 0}},
    });
    expect(reportToSpotSignal(report).strategyRevision, 3);
  });
}
