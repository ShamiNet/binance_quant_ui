class EquityPoint {
  final String time;
  final double equity;

  const EquityPoint({required this.time, required this.equity});

  factory EquityPoint.fromJson(Map<String, dynamic> json) => EquityPoint(
    time: (json['time'] ?? '').toString(),
    equity: (json['equity'] as num?)?.toDouble() ?? 0.0,
  );
}

class SymbolBacktestSummary {
  final String symbol;
  final double netProfitUsdt;
  final double netProfitPct;
  final int totalTrades;
  final double winRatePct;
  final double sharpeRatio;

  const SymbolBacktestSummary({
    required this.symbol,
    required this.netProfitUsdt,
    required this.netProfitPct,
    required this.totalTrades,
    required this.winRatePct,
    required this.sharpeRatio,
  });

  factory SymbolBacktestSummary.fromJson(Map<String, dynamic> json) =>
      SymbolBacktestSummary(
        symbol: (json['symbol'] ?? '').toString(),
        netProfitUsdt: (json['net_profit_usdt'] as num?)?.toDouble() ?? 0.0,
        netProfitPct: (json['net_profit_pct'] as num?)?.toDouble() ?? 0.0,
        totalTrades: (json['total_trades'] as num?)?.toInt() ?? 0,
        winRatePct: (json['win_rate_pct'] as num?)?.toDouble() ?? 0.0,
        sharpeRatio: (json['sharpe_ratio'] as num?)?.toDouble() ?? 0.0,
      );
}

class BacktestTradeItem {
  final String symbol;
  final String entryTime;
  final String exitTime;
  final double entryPrice;
  final double exitPrice;
  final String exitReason;
  final double pnlUsdt;
  final double pnlPct;

  const BacktestTradeItem({
    required this.symbol,
    required this.entryTime,
    required this.exitTime,
    required this.entryPrice,
    required this.exitPrice,
    required this.exitReason,
    required this.pnlUsdt,
    required this.pnlPct,
  });

  factory BacktestTradeItem.fromJson(Map<String, dynamic> json) =>
      BacktestTradeItem(
        symbol: (json['symbol'] ?? '').toString(),
        entryTime: (json['entry_time'] ?? '').toString(),
        exitTime: (json['exit_time'] ?? '').toString(),
        entryPrice: (json['entry_price'] as num?)?.toDouble() ?? 0.0,
        exitPrice: (json['exit_price'] as num?)?.toDouble() ?? 0.0,
        exitReason: (json['exit_reason'] ?? '').toString(),
        pnlUsdt: (json['pnl_usdt'] as num?)?.toDouble() ?? 0.0,
        pnlPct: (json['pnl_pct'] as num?)?.toDouble() ?? 0.0,
      );
}

class OptimizeConfigItem {
  final double minAiConfidence;
  final double slMult;
  final double tpMult;
  final double netProfitUsdt;
  final int totalTrades;
  final double winRatePct;
  final double sharpeRatio;

  const OptimizeConfigItem({
    required this.minAiConfidence,
    required this.slMult,
    required this.tpMult,
    required this.netProfitUsdt,
    required this.totalTrades,
    required this.winRatePct,
    required this.sharpeRatio,
  });

  factory OptimizeConfigItem.fromJson(Map<String, dynamic> json) =>
      OptimizeConfigItem(
        minAiConfidence:
            (json['min_ai_confidence'] as num?)?.toDouble() ?? 42.0,
        slMult: (json['sl_mult'] as num?)?.toDouble() ?? 1.4,
        tpMult: (json['tp_mult'] as num?)?.toDouble() ?? 2.2,
        netProfitUsdt: (json['net_profit_usdt'] as num?)?.toDouble() ?? 0.0,
        totalTrades: (json['total_trades'] as num?)?.toInt() ?? 0,
        winRatePct: (json['win_rate_pct'] as num?)?.toDouble() ?? 0.0,
        sharpeRatio: (json['sharpe_ratio'] as num?)?.toDouble() ?? 0.0,
      );
}

class PortfolioBacktestResult {
  final String timeframe;
  final double initialCapital;
  final double finalCapital;
  final double netProfitUsdt;
  final double netProfitPct;
  final int totalTrades;
  final double winRatePct;
  final double maxDrawdownPct;
  final double sharpeRatio;
  final double? profitFactor;
  final Map<String, dynamic> performanceSummary;
  final List<EquityPoint> equityCurve;
  final List<SymbolBacktestSummary> perSymbol;
  final List<BacktestTradeItem> recentTrades;

  const PortfolioBacktestResult({
    required this.timeframe,
    required this.initialCapital,
    required this.finalCapital,
    required this.netProfitUsdt,
    required this.netProfitPct,
    required this.totalTrades,
    required this.winRatePct,
    required this.maxDrawdownPct,
    required this.sharpeRatio,
    required this.profitFactor,
    this.performanceSummary = const {},
    required this.equityCurve,
    required this.perSymbol,
    required this.recentTrades,
  });

  factory PortfolioBacktestResult.fromJson(Map<String, dynamic> json) =>
      PortfolioBacktestResult(
        timeframe: (json['timeframe'] ?? '1h').toString(),
        initialCapital: (json['initial_capital'] as num?)?.toDouble() ?? 0.0,
        finalCapital: (json['final_capital'] as num?)?.toDouble() ?? 0.0,
        netProfitUsdt: (json['net_profit_usdt'] as num?)?.toDouble() ?? 0.0,
        netProfitPct: (json['net_profit_pct'] as num?)?.toDouble() ?? 0.0,
        totalTrades: (json['total_trades'] as num?)?.toInt() ?? 0,
        winRatePct: (json['win_rate_pct'] as num?)?.toDouble() ?? 0.0,
        maxDrawdownPct: (json['max_drawdown_pct'] as num?)?.toDouble() ?? 0.0,
        sharpeRatio: (json['sharpe_ratio'] as num?)?.toDouble() ?? 0.0,
        profitFactor: (json['profit_factor'] as num?)?.toDouble(),
        performanceSummary: json['performance_summary'] is Map
            ? Map<String, dynamic>.from(json['performance_summary'] as Map)
            : const {},
        equityCurve: (json['equity_curve'] as List<dynamic>? ?? [])
            .map((e) => EquityPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
        perSymbol: (json['per_symbol'] as List<dynamic>? ?? [])
            .map(
              (e) => SymbolBacktestSummary.fromJson(e as Map<String, dynamic>),
            )
            .toList(),
        recentTrades: (json['recent_trades'] as List<dynamic>? ?? [])
            .map((e) => BacktestTradeItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
