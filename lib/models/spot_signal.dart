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
  final Map<String, dynamic>? entryContext;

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
    this.entryContext,
  });

  Map<String, dynamic> captureEntryContext() {
    dynamic freeze(dynamic value) {
      if (value is Map) {
        return Map<String, dynamic>.unmodifiable(
          value.map((key, item) => MapEntry(key.toString(), freeze(item))),
        );
      }
      if (value is List) return List<dynamic>.unmodifiable(value.map(freeze));
      return value;
    }

    return freeze({
      'schema_version': 1,
      'source': 'client_signal',
      'recommendation_action': null,
      'recommendation_headline': null,
      'ai_confidence_pct': aiConfidencePct,
      'applied_threshold_pct': null,
      'mtf_confirmation': null,
      'decision_at': null,
      'reference_entry': entryPrice > 0 ? entryPrice : null,
      'stop_loss': stopLoss > 0 ? stopLoss : null,
      'take_profit_1': takeProfit1 > 0 ? takeProfit1 : null,
      'take_profit_2': takeProfit2 > 0 ? takeProfit2 : null,
      ...?entryContext,
      'symbol': symbol,
      'timeframe': timeframe,
    }) as Map<String, dynamic>;
  }

  factory SpotSignal.fromJson(Map<String, dynamic> json) {
    final entry = (json['entry_price'] as num).toDouble();
    final sl = (json['stop_loss'] as num).toDouble();
    final tp1 = (json['take_profit_1'] as num).toDouble();
    final tp2 = (json['take_profit_2'] as num).toDouble();

    final calculatedRisk = json['risk_pct'] != null
        ? (json['risk_pct'] as num).toDouble()
        : ((entry - sl) / entry) * 100.0;
    final calculatedReward = json['reward_pct'] != null
        ? (json['reward_pct'] as num).toDouble()
        : ((tp1 - entry) / entry) * 100.0;

    return SpotSignal(
      entryContext: json['entry_context'] is Map
          ? Map<String, dynamic>.from(json['entry_context'])
          : null,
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
      aiConfidencePct: json['ai_confidence_pct'] != null
          ? (json['ai_confidence_pct'] as num).toDouble()
          : null,
      reasons: (json['reasons'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}
