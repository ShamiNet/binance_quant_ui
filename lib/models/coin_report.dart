class CandlePoint {
  final int timestamp;
  final String time;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;
  final double ema20;
  final double ema50;
  final double rsi;
  final double aiProb;
  final String signal;

  CandlePoint({
    required this.timestamp,
    required this.time,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
    required this.ema20,
    required this.ema50,
    required this.rsi,
    required this.aiProb,
    required this.signal,
  });

  factory CandlePoint.fromJson(Map<String, dynamic> json) {
    return CandlePoint(
      timestamp: (json['timestamp'] ?? 0) is int
          ? json['timestamp']
          : int.tryParse(json['timestamp'].toString()) ?? 0,
      time: (json['time'] ?? '').toString(),
      open: _toDouble(json['open']),
      high: _toDouble(json['high']),
      low: _toDouble(json['low']),
      close: _toDouble(json['close']),
      volume: _toDouble(json['volume']),
      ema20: _toDouble(json['ema20']),
      ema50: _toDouble(json['ema50']),
      rsi: _toDouble(json['rsi'], fallback: 50.0),
      aiProb: _toDouble(json['ai_prob'], fallback: 0.5),
      signal: (json['signal'] ?? 'HOLD').toString(),
    );
  }
}

class CoinBacktestSummary {
  final int totalTrades;
  final double winRate;
  final double netPnlPct;
  final int filteredTops;

  CoinBacktestSummary({
    required this.totalTrades,
    required this.winRate,
    required this.netPnlPct,
    required this.filteredTops,
  });

  factory CoinBacktestSummary.fromJson(Map<String, dynamic> json) {
    return CoinBacktestSummary(
      totalTrades: (json['total_trades'] ?? 0) is int
          ? (json['total_trades'] ?? 0)
          : int.tryParse(json['total_trades'].toString()) ?? 0,
      winRate: _toDouble(json['win_rate']),
      netPnlPct: _toDouble(json['net_pnl_pct']),
      filteredTops: (json['filtered_tops'] ?? 0) is int
          ? (json['filtered_tops'] ?? 0)
          : int.tryParse(json['filtered_tops'].toString()) ?? 0,
    );
  }
}

class MtfFrameItem {
  final String timeframe;
  final String bias;
  final double score;
  final double rsi;
  final bool aboveEma20;
  final bool emaAligned;

  MtfFrameItem({
    required this.timeframe,
    required this.bias,
    required this.score,
    required this.rsi,
    required this.aboveEma20,
    required this.emaAligned,
  });

  factory MtfFrameItem.fromJson(String tf, Map<String, dynamic> json) {
    return MtfFrameItem(
      timeframe: (json['timeframe'] ?? tf).toString(),
      bias: (json['bias'] ?? 'NEUTRAL').toString(),
      score: _toDouble(json['score'], fallback: 50.0),
      rsi: _toDouble(json['rsi'], fallback: 50.0),
      aboveEma20: json['above_ema20'] == true,
      emaAligned: json['ema_aligned'] == true,
    );
  }
}

class MtfConsensusData {
  final double consensusPct;
  final String overallBias;
  final String summaryAr;
  final int bullishFrames;
  final int bearishFrames;
  final Map<String, MtfFrameItem> frames;

  MtfConsensusData({
    required this.consensusPct,
    required this.overallBias,
    required this.summaryAr,
    required this.bullishFrames,
    required this.bearishFrames,
    required this.frames,
  });

  factory MtfConsensusData.fromJson(Map<String, dynamic> json) {
    final Map<String, MtfFrameItem> parsedFrames = {};
    final rawFrames = json['frames'];
    if (rawFrames is Map) {
      rawFrames.forEach((key, val) {
        if (val is Map) {
          parsedFrames[key.toString()] = MtfFrameItem.fromJson(
            key.toString(),
            Map<String, dynamic>.from(val),
          );
        }
      });
    }

    return MtfConsensusData(
      consensusPct: _toDouble(json['mtf_consensus_pct'], fallback: 50.0),
      overallBias: (json['overall_bias'] ?? 'MIXED').toString(),
      summaryAr: (json['summary_ar'] ?? 'تباين بين الفريمات').toString(),
      bullishFrames: (json['bullish_frames'] ?? 0) is int
          ? (json['bullish_frames'] ?? 0)
          : int.tryParse(json['bullish_frames'].toString()) ?? 0,
      bearishFrames: (json['bearish_frames'] ?? 0) is int
          ? (json['bearish_frames'] ?? 0)
          : int.tryParse(json['bearish_frames'].toString()) ?? 0,
      frames: parsedFrames,
    );
  }
}

class OrderFlowData {
  final double bidUsdt;
  final double askUsdt;
  final double bidSharePct;
  final double askSharePct;
  final double bidAskRatio;
  final double imbalancePct;
  final double spreadPct;
  final double bidWallPrice;
  final double bidWallUsdt;
  final double askWallPrice;
  final double askWallUsdt;
  final double netDeltaUsdt;
  final double lastCandleDeltaUsdt;
  final double volumeDeltaPct;
  final String flowBias;
  final String flowLabelAr;

  OrderFlowData({
    required this.bidUsdt,
    required this.askUsdt,
    required this.bidSharePct,
    required this.askSharePct,
    required this.bidAskRatio,
    required this.imbalancePct,
    required this.spreadPct,
    required this.bidWallPrice,
    required this.bidWallUsdt,
    required this.askWallPrice,
    required this.askWallUsdt,
    required this.netDeltaUsdt,
    required this.lastCandleDeltaUsdt,
    required this.volumeDeltaPct,
    required this.flowBias,
    required this.flowLabelAr,
  });

  factory OrderFlowData.fromJson(Map<String, dynamic> json) {
    return OrderFlowData(
      bidUsdt: _toDouble(json['bid_usdt']),
      askUsdt: _toDouble(json['ask_usdt']),
      bidSharePct: _toDouble(json['bid_share_pct'], fallback: 50.0),
      askSharePct: _toDouble(json['ask_share_pct'], fallback: 50.0),
      bidAskRatio: _toDouble(json['bid_ask_ratio'], fallback: 1.0),
      imbalancePct: _toDouble(json['imbalance_pct']),
      spreadPct: _toDouble(json['spread_pct']),
      bidWallPrice: _toDouble(json['bid_wall_price']),
      bidWallUsdt: _toDouble(json['bid_wall_usdt']),
      askWallPrice: _toDouble(json['ask_wall_price']),
      askWallUsdt: _toDouble(json['ask_wall_usdt']),
      netDeltaUsdt: _toDouble(json['net_delta_usdt']),
      lastCandleDeltaUsdt: _toDouble(json['last_candle_delta_usdt']),
      volumeDeltaPct: _toDouble(json['volume_delta_pct']),
      flowBias: (json['flow_bias'] ?? 'BALANCED').toString(),
      flowLabelAr: (json['flow_label_ar'] ?? 'توازن في السيولة').toString(),
    );
  }
}

class TradeAdvisoryData {
  final String action;
  final String shortLabel;
  final String chartMarkerLabel;
  final String headline;
  final String rationale;
  final double targetPrice;
  final double invalidationPrice;
  final double confidencePct;
  final String continuityStatus;
  final String continuityLabel;
  final int confirmTicks;
  final String updatedAt;

  TradeAdvisoryData({
    required this.action,
    required this.shortLabel,
    required this.chartMarkerLabel,
    required this.headline,
    required this.rationale,
    required this.targetPrice,
    required this.invalidationPrice,
    required this.confidencePct,
    required this.continuityStatus,
    required this.continuityLabel,
    required this.confirmTicks,
    required this.updatedAt,
  });

  factory TradeAdvisoryData.fromJson(Map<String, dynamic> json) {
    return TradeAdvisoryData(
      action: (json['action'] ?? 'WAIT_WATCH').toString(),
      shortLabel: (json['short_label'] ?? 'انتظار ومراقبة').toString(),
      chartMarkerLabel: (json['chart_marker_label'] ?? '★ نقطة مراقبة')
          .toString(),
      headline:
          (json['headline'] ??
                  'جاري تحليل حركة السعر لتحديد أفضل نقطة دخول أو خروج...')
              .toString(),
      rationale: (json['rationale'] ?? '').toString(),
      targetPrice: _toDouble(json['target_price']),
      invalidationPrice: _toDouble(json['invalidation_price']),
      confidencePct: _toDouble(json['confidence_pct'], fallback: 50.0),
      continuityStatus: (json['continuity_status'] ?? 'NEW').toString(),
      continuityLabel: (json['continuity_label'] ?? 'تحليل لحظي نشط')
          .toString(),
      confirmTicks: (json['confirm_ticks'] ?? 1) is int
          ? (json['confirm_ticks'] ?? 1)
          : int.tryParse(json['confirm_ticks'].toString()) ?? 1,
      updatedAt: (json['updated_at'] ?? '').toString(),
    );
  }
}

class CoinInspectionReport {
  final String symbol;
  final String timeframe;
  final double price;
  final String signal;
  final double aiConfidence;
  final double aiThreshold;
  final bool modelLoaded;
  final int strategyRevision;
  final String? decisionAt;
  final String? responseAt;
  final double? reportedAiConfidence;
  final double? reportedAiThreshold;
  final String? reportedSignal;
  final Map<String, dynamic>? reportedAdvisory;
  final Map<String, dynamic>? reportedMtfConfirmation;
  final double entryPrice;
  final double stopLoss;
  final double takeProfit1;
  final double takeProfit2;
  final TradeAdvisoryData advisory;
  final Map<String, dynamic> indicators;
  final Map<String, dynamic> expertFilters;
  final CoinBacktestSummary backtest;
  final List<CandlePoint> candles;
  final MtfConsensusData mtfConsensus;
  final OrderFlowData orderFlow;

  CoinInspectionReport({
    required this.symbol,
    required this.timeframe,
    required this.price,
    required this.signal,
    required this.aiConfidence,
    required this.aiThreshold,
    required this.modelLoaded,
    this.strategyRevision = 0,
    this.decisionAt,
    this.responseAt,
    this.reportedAiConfidence,
    this.reportedAiThreshold,
    this.reportedSignal,
    this.reportedAdvisory,
    this.reportedMtfConfirmation,
    required this.entryPrice,
    required this.stopLoss,
    required this.takeProfit1,
    required this.takeProfit2,
    required this.advisory,
    required this.indicators,
    required this.expertFilters,
    required this.backtest,
    required this.candles,
    required this.mtfConsensus,
    required this.orderFlow,
  });

  factory CoinInspectionReport.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> indMap = json['indicators'] is Map
        ? Map<String, dynamic>.from(json['indicators'])
        : <String, dynamic>{};

    final Map<String, dynamic> filtersMap = json['expert_filters'] is Map
        ? Map<String, dynamic>.from(json['expert_filters'])
        : <String, dynamic>{};

    final Map<String, dynamic> btMap = json['backtest'] is Map
        ? Map<String, dynamic>.from(json['backtest'])
        : <String, dynamic>{};

    final Map<String, dynamic> advisoryMap = json['trade_advisory'] is Map
        ? Map<String, dynamic>.from(json['trade_advisory'])
        : <String, dynamic>{};

    final List<CandlePoint> parsedCandles = [];
    if (json['candles'] is List) {
      for (final item in json['candles']) {
        if (item is Map) {
          parsedCandles.add(
            CandlePoint.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final Map<String, dynamic> mtfRaw = filtersMap['mtf_consensus'] is Map
        ? Map<String, dynamic>.from(filtersMap['mtf_consensus'])
        : <String, dynamic>{};

    final Map<String, dynamic> flowRaw = filtersMap['order_flow'] is Map
        ? Map<String, dynamic>.from(filtersMap['order_flow'])
        : <String, dynamic>{};

    return CoinInspectionReport(
      symbol: (json['symbol'] ?? 'BTC/USDT').toString(),
      timeframe: (json['timeframe'] ?? '1h').toString(),
      price: _toDouble(json['price']),
      signal: (json['signal'] ?? 'HOLD').toString(),
      aiConfidence: _toDouble(json['ai_confidence']),
      aiThreshold: _toDouble(json['ai_threshold'], fallback: 62.0),
      modelLoaded: json['model_loaded'] == true,
      reportedAiConfidence: (json['ai_confidence'] as num?)?.toDouble(),
      reportedAiThreshold: (json['ai_threshold'] as num?)?.toDouble(),
      reportedSignal: json['signal']?.toString(),
      reportedAdvisory: json['trade_advisory'] is Map ? advisoryMap : null,
      reportedMtfConfirmation: filtersMap['mtf_consensus'] is Map
          ? mtfRaw
          : null,
      decisionAt: json['decision_at']?.toString(),
      responseAt: json['response_at']?.toString(),
      strategyRevision: (json['strategy_revision'] as num?)?.toInt() ?? 0,
      entryPrice: _toDouble(json['entry_price']),
      stopLoss: _toDouble(json['stop_loss']),
      takeProfit1: _toDouble(json['take_profit_1']),
      takeProfit2: _toDouble(json['take_profit_2']),
      advisory: TradeAdvisoryData.fromJson(advisoryMap),
      indicators: indMap,
      expertFilters: filtersMap,
      backtest: CoinBacktestSummary.fromJson(btMap),
      candles: parsedCandles,
      mtfConsensus: MtfConsensusData.fromJson(mtfRaw),
      orderFlow: OrderFlowData.fromJson(flowRaw),
    );
  }
}

double _toDouble(dynamic value, {double fallback = 0.0}) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? fallback;
}
