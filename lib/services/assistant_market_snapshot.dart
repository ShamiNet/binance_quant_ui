import '../models/coin_report.dart';

/// A bounded snapshot of the visible inspection report, never account data.
Map<String, dynamic>? assistantMarketSnapshot({
  required CoinInspectionReport? report,
  required DateTime? updatedAt,
  required String selectedSymbol,
  required String selectedTimeframe,
  required bool online,
  required bool refreshing,
  required bool autoRefresh,
  required bool hasError,
  required String Function(double) formatPrice,
  DateTime? capturedAt,
}) {
  if (report == null) return null;
  final r = report;
  final now = capturedAt ?? DateTime.now();
  double? finite(dynamic value, {bool positive = false}) {
    if (value is! num || !value.toDouble().isFinite || (positive && value <= 0)) return null;
    return value.toDouble();
  }
  String? text(dynamic value, [int limit = 512]) {
    if (value is! String || value.isEmpty) return null;
    return value.length > limit ? value.substring(0, limit) : value;
  }
  final age = updatedAt == null ? null : now.difference(updatedAt).inSeconds;
  final matches = r.symbol.replaceAll('/', '').toUpperCase() ==
      selectedSymbol.trim().replaceAll('/', '').toUpperCase() && r.timeframe == selectedTimeframe;
  final prices = <String, double?>{
    'price': finite(r.price, positive: true), 'entry_price': finite(r.entryPrice, positive: true),
    'stop_loss': finite(r.stopLoss, positive: true), 'take_profit_1': finite(r.takeProfit1, positive: true),
    'take_profit_2': finite(r.takeProfit2, positive: true),
  };
  final advisory = r.reportedAdvisory ?? <String, dynamic>{};
  final mtf = r.reportedMtfConfirmation ?? <String, dynamic>{};
  final flow = r.expertFilters['order_flow'] is Map ? r.expertFilters['order_flow'] as Map : <String, dynamic>{};
  final rawFrames = mtf['frames'] is Map ? mtf['frames'] as Map : <String, dynamic>{};
  return {
    'schema_version': 1, 'source': 'client_display', 'symbol': r.symbol, 'timeframe': r.timeframe,
    'quote_asset': 'USDT', 'updated_at': updatedAt?.toUtc().toIso8601String(),
    'report_response_at': text(r.responseAt, 45), 'age_seconds': age == null || age < 0 ? null : age,
    'stale': age == null || age < 0 || age > 60 || !online || hasError || !matches,
    'server_online': online, 'refreshing': refreshing, 'auto_refresh': autoRefresh,
    'selection_matches_report': matches, 'requested_symbol': text(selectedSymbol.trim(), 25) ?? '',
    'requested_timeframe': selectedTimeframe,
    ...prices,
    'displayed_prices': {for (final entry in prices.entries)
      entry.key: entry.value == null ? null : formatPrice(entry.value!)},
    'signal': text(r.reportedSignal, 40), 'model_loaded': r.modelLoaded,
    'ai_confidence_pct': finite(r.reportedAiConfidence), 'ai_threshold_pct': finite(r.reportedAiThreshold),
    'indicators': {for (final key in ['rsi', 'ema20', 'ema50', 'macd', 'macd_signal', 'macd_hist', 'atr', 'vol_ratio'])
      key: finite(r.indicators[key])},
    'advisory': {
      'action': text(advisory['action'], 40), 'headline': text(advisory['headline']),
      'rationale': text(advisory['rationale'], 1024), 'target_price': finite(advisory['target_price'], positive: true),
      'invalidation_price': finite(advisory['invalidation_price'], positive: true),
      'confidence_pct': finite(advisory['confidence_pct']),
    },
    'mtf': {
      'consensus_pct': finite(mtf['mtf_consensus_pct']), 'overall_bias': text(mtf['overall_bias'], 40),
      'summary': text(mtf['summary_ar']),
      'frames': {for (final frame in rawFrames.entries.take(8))
        if (frame.value is Map) frame.key.toString(): {
          'bias': text((frame.value as Map)['bias'], 40),
          'score': finite((frame.value as Map)['score']), 'rsi': finite((frame.value as Map)['rsi']),
        }},
    },
    'order_flow': {for (final key in ['bid_ask_ratio', 'imbalance_pct', 'spread_pct', 'net_delta_usdt', 'volume_delta_pct'])
      key: finite(flow[key])},
  };
}
