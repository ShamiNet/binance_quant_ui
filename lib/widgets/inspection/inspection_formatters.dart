import '../../models/coin_report.dart';
import '../../models/spot_signal.dart';

String formatCryptoPrice(double price) {
  if (price >= 1000) return price.toStringAsFixed(2);
  if (price >= 1) return price.toStringAsFixed(4);
  if (price >= 0.01) return price.toStringAsFixed(5);
  return price.toStringAsFixed(7);
}

String formatCompactUsdt(double val) {
  final absVal = val.abs();
  final sign = val < 0 ? '-' : '';
  if (absVal >= 1000000) {
    return '$sign\$${(absVal / 1000000).toStringAsFixed(2)}M';
  }
  if (absVal >= 1000) {
    return '$sign\$${(absVal / 1000).toStringAsFixed(1)}K';
  }
  return '$sign\$${absVal.toStringAsFixed(0)}';
}

SpotSignal reportToSpotSignal(CoinInspectionReport r) {
  final entry = r.entryPrice > 0 ? r.entryPrice : r.price;
  final sl = r.stopLoss > 0 ? r.stopLoss : entry * 0.985;
  final tp1 = r.takeProfit1 > 0 ? r.takeProfit1 : entry * 1.025;
  final tp2 = r.takeProfit2 > 0 ? r.takeProfit2 : entry * 1.045;

  return SpotSignal.fromJson({
    'entry_context': {
      'source': 'client_inspection',
      'recommendation_action': r.reportedAdvisory?['action'],
      'recommendation_headline': r.reportedAdvisory?['headline'],
      'final_signal': r.reportedSignal,
      'advisory_action': r.reportedAdvisory?['action'],
      'advisory_confidence_pct': r.reportedAdvisory?['confidence_pct'],
      'ai_confidence_pct': r.reportedAiConfidence,
      'applied_threshold_pct': r.reportedAiThreshold,
      'decision_at': r.decisionAt,
      'response_at': r.responseAt,
      'advisory_updated_at': advisoryTimestampForRequest(r.reportedAdvisory?['updated_at']),
      'reference_entry': r.entryPrice > 0 ? r.entryPrice : null,
      'stop_loss': r.stopLoss > 0 ? r.stopLoss : null,
      'take_profit_1': r.takeProfit1 > 0 ? r.takeProfit1 : null,
      'take_profit_2': r.takeProfit2 > 0 ? r.takeProfit2 : null,
      'mtf_confirmation': r.reportedMtfConfirmation,
    },
    'symbol': r.symbol,
    'timeframe': r.timeframe,
    'strategy_revision': r.strategyRevision,
    'candle_time': r.candles.isNotEmpty ? r.candles.last.time : 'الآن',
    'entry_price': entry,
    'stop_loss': sl,
    'take_profit_1': tp1,
    'take_profit_2': tp2,
    'rsi_14': (r.indicators['rsi'] as num?)?.toDouble() ?? 50.0,
    'volume_ratio': (r.indicators['vol_ratio'] as num?)?.toDouble() ?? 1.0,
    'ai_confidence_pct': r.aiConfidence,
    'reasons': [
      'فحص مباشر على فريم ${r.timeframe}',
      'إجماع الفريمات MTF: ${r.mtfConsensus.consensusPct.toStringAsFixed(1)}%',
      r.advisory.headline,
    ],
  });
}

String? advisoryTimestampForRequest(dynamic value) {
  if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}[T ]').hasMatch(value)) return null;
  final parsed = DateTime.tryParse(value);
  return parsed?.toIso8601String();
}
