class SpotSignal {
  final String symbol;
  final String timeframe;
  final String candleTime;
  final double entryPrice;
  final double stopLoss;
  final double takeProfit1;
  final double takeProfit2;
  final double riskPct;
  final double rewardPct;
  final double rsi14;
  final double volumeRatio;
  final double? aiConfidencePct;
  final List<String> reasons;
  final int strategyRevision;

  SpotSignal({
    required this.symbol,
    required this.timeframe,
    required this.candleTime,
    required this.entryPrice,
    required this.stopLoss,
    required this.takeProfit1,
    required this.takeProfit2,
    required this.riskPct,
    required this.rewardPct,
    required this.rsi14,
    required this.volumeRatio,
    this.aiConfidencePct,
    required this.reasons,
    this.strategyRevision = 0,
  });

  factory SpotSignal.fromJson(Map<String, dynamic> json) {
    final entry = (json['entry_price'] as num).toDouble();
    final sl = (json['stop_loss'] as num).toDouble();
    final tp1 = (json['take_profit_1'] as num).toDouble();
    final tp2 = (json['take_profit_2'] as num).toDouble();

    final calculatedRisk =
        json['risk_pct'] != null
            ? (json['risk_pct'] as num).toDouble()
            : ((entry - sl) / entry) * 100.0;
    final calculatedReward =
        json['reward_pct'] != null
            ? (json['reward_pct'] as num).toDouble()
            : ((tp1 - entry) / entry) * 100.0;

    return SpotSignal(
      symbol: json['symbol'] as String,
      strategyRevision: (json['strategy_revision'] as num?)?.toInt() ?? 0,
      timeframe: json['timeframe'] as String,
      candleTime: json['candle_time'] as String,
      entryPrice: entry,
      stopLoss: sl,
      takeProfit1: tp1,
      takeProfit2: tp2,
      riskPct: calculatedRisk,
      rewardPct: calculatedReward,
      rsi14: (json['rsi_14'] as num).toDouble(),
      volumeRatio: (json['volume_ratio'] as num).toDouble(),
      aiConfidencePct:
          json['ai_confidence_pct'] != null
              ? (json['ai_confidence_pct'] as num).toDouble()
              : null,
      reasons:
          (json['reasons'] as List<dynamic>? ?? [])
              .map((e) => e.toString())
              .toList(),
    );
  }
}