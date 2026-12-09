import 'spot_signal.dart';

class CandlePoint {
  final String time;
  final double open;
  final double high;
  final double low;
  final double close;
  final double? ema20;
  final double? ema50;
  final double? aiProb;
  final String? signal; // BUY | SELL | SELL_TP | SELL_SL

  CandlePoint({
    required this.time,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    this.ema20,
    this.ema50,
    this.aiProb,
    this.signal,
  });

  factory CandlePoint.fromJson(Map<String, dynamic> json) {
    return CandlePoint(
      time: json['time'] as String,
      open: (json['open'] as num).toDouble(),
      high: (json['high'] as num).toDouble(),
      low: (json['low'] as num).toDouble(),
      close: (json['close'] as num).toDouble(),
      ema20: (json['ema_20'] as num?)?.toDouble(),
      ema50: (json['ema_50'] as num?)?.toDouble(),
      aiProb: (json['ai_prob'] as num?)?.toDouble(),
      signal: json['signal'] as String?,
    );
  }
}

class CoinBacktestSummary {
  final int totalTrades;
  final int wins;
  final int losses;
  final double winRatePct;
  final double netReturnPct;

  CoinBacktestSummary({
    required this.totalTrades,
    required this.wins,
    required this.losses,
    required this.winRatePct,
    required this.netReturnPct,
  });

  factory CoinBacktestSummary.fromJson(Map<String, dynamic> json) {
    return CoinBacktestSummary(
      totalTrades: (json['total_trades'] as num?)?.toInt() ?? 0,
      wins: (json['wins'] as num?)?.toInt() ?? 0,
      losses: (json['losses'] as num?)?.toInt() ?? 0,
      winRatePct: (json['win_rate_pct'] as num?)?.toDouble() ?? 0.0,
      netReturnPct: (json['net_return_pct'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class CoinInspectionReport {
  final String symbol;
  final String timeframe;
  final double livePrice;
  final double entryPrice;
  final double stopLoss;
  final double takeProfit1;
  final double takeProfit2;
  final double riskPct;
  final double rewardPct;
  final double rsi14;
  final double adx14;
  final double volumeRatio;
  final double? aiConfidencePct;
  final double optimalThresholdPct;
  final String verdictCode;
  final String verdictTitle;
  final String verdictSummary;
  final bool isValidEntry;
  final List<String> passedChecks;
  final List<String> failedChecks;
  final CoinBacktestSummary backtest;
  final List<CandlePoint> candles;

  CoinInspectionReport({
    required this.symbol,
    required this.timeframe,
    required this.livePrice,
    required this.entryPrice,
    required this.stopLoss,
    required this.takeProfit1,
    required this.takeProfit2,
    required this.riskPct,
    required this.rewardPct,
    required this.rsi14,
    required this.adx14,
    required this.volumeRatio,
    required this.aiConfidencePct,
    required this.optimalThresholdPct,
    required this.verdictCode,
    required this.verdictTitle,
    required this.verdictSummary,
    required this.isValidEntry,
    required this.passedChecks,
    required this.failedChecks,
    required this.backtest,
    required this.candles,
  });

  factory CoinInspectionReport.fromJson(Map<String, dynamic> json) {
    return CoinInspectionReport(
      symbol: json['symbol'] as String,
      timeframe: json['timeframe'] as String,
      livePrice: (json['live_price'] as num).toDouble(),
      entryPrice: (json['entry_price'] as num).toDouble(),
      stopLoss: (json['stop_loss'] as num).toDouble(),
      takeProfit1: (json['take_profit_1'] as num).toDouble(),
      takeProfit2: (json['take_profit_2'] as num).toDouble(),
      riskPct: (json['risk_pct'] as num).toDouble(),
      rewardPct: (json['reward_pct'] as num).toDouble(),
      rsi14: (json['rsi_14'] as num).toDouble(),
      adx14: (json['adx_14'] as num).toDouble(),
      volumeRatio: (json['volume_ratio'] as num).toDouble(),
      aiConfidencePct: (json['ai_confidence_pct'] as num?)?.toDouble(),
      optimalThresholdPct: (json['optimal_threshold_pct'] as num).toDouble(),
      verdictCode: json['verdict_code'] as String,
      verdictTitle: json['verdict_title'] as String,
      verdictSummary: json['verdict_summary'] as String,
      isValidEntry: json['is_valid_entry'] as bool? ?? false,
      passedChecks: List<String>.from(json['passed_checks'] ?? const []),
      failedChecks: List<String>.from(json['failed_checks'] ?? const []),
      backtest: CoinBacktestSummary.fromJson(
        (json['backtest'] as Map<String, dynamic>?) ?? const {},
      ),
      candles: ((json['candles'] as List<dynamic>?) ?? const [])
          .map((e) => CandlePoint.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  SpotSignal toSpotSignal() {
    return SpotSignal(
      symbol: symbol,
      timeframe: timeframe,
      candleTime: DateTime.now().toUtc().toIso8601String(),
      entryPrice: livePrice,
      stopLoss: stopLoss,
      takeProfit1: takeProfit1,
      takeProfit2: takeProfit2,
      riskPct: riskPct,
      rewardPct: rewardPct,
      rsi14: rsi14,
      volumeRatio: volumeRatio,
      aiConfidencePct: aiConfidencePct,
      reasons: passedChecks,
    );
  }
}