import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/models/coin_report.dart';
import 'package:binance_quant_ui/services/assistant_market_snapshot.dart';
import 'package:binance_quant_ui/widgets/inspection/inspection_formatters.dart';

void main() {
  final at = DateTime.utc(2026, 12, 14, 12);
  Map<String, dynamic>? snapshot(Map<String, dynamic>? json, {String frame = '15m', int age = 5}) => assistantMarketSnapshot(
    report: json == null ? null : CoinInspectionReport.fromJson(json),
    updatedAt: at.subtract(Duration(seconds: age)), capturedAt: at,
    selectedSymbol: 'SOL/USDT', selectedTimeframe: frame, online: true,
    refreshing: false, autoRefresh: true, hasError: false, formatPrice: formatCryptoPrice);

  test('snapshot carries displayed report values and real zero indicators', () {
    final result = snapshot({'symbol': 'SOL/USDT', 'timeframe': '15m', 'price': 57.17,
      'entry_price': 56.83, 'stop_loss': 55.2, 'take_profit_1': 59.3, 'take_profit_2': 60.7,
      'signal': 'BOTTOM', 'ai_confidence': 28.4, 'ai_threshold': 35,
      'indicators': {'rsi': 36.2, 'macd_hist': 0},
      'expert_filters': {'mtf_consensus': {'mtf_consensus_pct': 0}, 'order_flow': {'spread_pct': 0}},
      'trade_advisory': {'action': 'BUY_ZONE_READY', 'target_price': 56.83}})!;
    expect(result['price'], 57.17);
    expect((result['displayed_prices'] as Map)['price'], formatCryptoPrice(57.17));
    expect(result['ai_threshold_pct'], 35);
    expect((result['indicators'] as Map)['macd_hist'], 0);
    expect((result['mtf'] as Map)['consensus_pct'], 0);
    expect(result['stale'], false);
    expect(jsonEncode(result), isNot(contains('NaN')));
  });

  test('missing values do not become model or MTf defaults', () {
    final result = snapshot({'symbol': 'SOL/USDT', 'timeframe': '15m'})!;
    expect(result['price'], null);
    expect(result['entry_price'], null);
    expect(result['ai_threshold_pct'], null);
    expect((result['mtf'] as Map)['consensus_pct'], null);
    expect(snapshot(null), null);
  });

  test('pending frame selection never relabels old report data', () {
    final result = snapshot({'symbol': 'SOL/USDT', 'timeframe': '1h', 'price': 57.17})!;
    expect(result['timeframe'], '1h');
    expect(result['requested_timeframe'], '15m');
    expect(result['selection_matches_report'], false);
    expect(result['stale'], true);
  });

  test('old or invalid numeric data is identified', () {
    final result = snapshot({'symbol': 'SOL/USDT', 'timeframe': '15m',
      'price': double.infinity, 'indicators': {'rsi': double.nan}}, age: 75)!;
    expect(result['stale'], true);
    expect(result['price'], null);
    expect((result['indicators'] as Map)['rsi'], null);
    expect(() => jsonEncode(result), returnsNormally);
  });
}
