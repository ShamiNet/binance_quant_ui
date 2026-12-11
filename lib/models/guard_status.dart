double _asDouble(dynamic v, [double fallback = 0.0]) =>
    (v is num) ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? fallback;

int _asInt(dynamic v, [int fallback = 0]) =>
    (v is num) ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? fallback;

class GuardPortfolioSummary {
  final int activeCount;
  final double totalInvestedUsdt;
  final double totalCurrentValueUsdt;
  final double totalUnrealizedPnlUsdt;
  final double totalUnrealizedPnlPct;
  final double totalAtRiskUsdt;
  final double totalLockedProfitUsdt;
  final double totalPotentialTp1Usdt;
  final int breakEvenProtectedCount;
  final int trailingActiveCount;
  final int closedCount;
  final double realizedPnlUsdt;
  final double closedWinRatePct;

  const GuardPortfolioSummary({
    required this.activeCount,
    required this.totalInvestedUsdt,
    required this.totalCurrentValueUsdt,
    required this.totalUnrealizedPnlUsdt,
    required this.totalUnrealizedPnlPct,
    required this.totalAtRiskUsdt,
    required this.totalLockedProfitUsdt,
    required this.totalPotentialTp1Usdt,
    required this.breakEvenProtectedCount,
    required this.trailingActiveCount,
    required this.closedCount,
    required this.realizedPnlUsdt,
    required this.closedWinRatePct,
  });

  factory GuardPortfolioSummary.fromJson(Map<String, dynamic> json) {
    return GuardPortfolioSummary(
      activeCount: _asInt(json['active_count']),
      totalInvestedUsdt: _asDouble(json['total_invested_usdt']),
      totalCurrentValueUsdt: _asDouble(json['total_current_value_usdt']),
      totalUnrealizedPnlUsdt: _asDouble(json['total_unrealized_pnl_usdt']),
      totalUnrealizedPnlPct: _asDouble(json['total_unrealized_pnl_pct']),
      totalAtRiskUsdt: _asDouble(json['total_at_risk_usdt']),
      totalLockedProfitUsdt: _asDouble(json['total_locked_profit_usdt']),
      totalPotentialTp1Usdt: _asDouble(json['total_potential_tp1_usdt']),
      breakEvenProtectedCount: _asInt(json['break_even_protected_count']),
      trailingActiveCount: _asInt(json['trailing_active_count']),
      closedCount: _asInt(json['closed_count']),
      realizedPnlUsdt: _asDouble(json['realized_pnl_usdt']),
      closedWinRatePct: _asDouble(json['closed_win_rate_pct']),
    );
  }
}

class GuardedPosition {
  final String symbol;
  final String? timeframe;
  final int strategyRevision;
  final double quantity;
  final double entryPrice;
  final double initialStopLoss;
  final double stopLoss;
  final double takeProfit1;
  final double takeProfit2;
  final double highestPrice;
  final double lowestPrice;
  final double lastPrice;
  final double entryValueUsdt;
  final double currentValueUsdt;
  final double unrealizedPnlUsdt;
  final double unrealizedPnlPct;
  final double initialRiskUsdt;
  final double atRiskUsdt;
  final double lockedProfitUsdt;
  final double potentialProfitTp1Usdt;
  final double potentialProfitTp2Usdt;
  final double riskRewardRatio;
  final double distanceToTp1Pct;
  final double distanceToTp2Pct;
  final double distanceToSlPct;
  final double rangeProgressPct;
  final double entryMarkerPct;
  final bool breakEvenEnabled;
  final bool breakEvenTriggered;
  final double breakEvenTriggerPrice;
  final double distanceToBePct;
  final bool trailingStopEnabled;
  final double trailingStopPct;
  final double trailingStopCandidate;
  final double maxRunupPct;
  final double maxDrawdownPct;
  final double drawdownFromPeakPct;
  final int elapsedSeconds;
  final String elapsedHuman;
  final double change24hPct;
  final double high24h;
  final double low24h;
  final double quoteVolume24h;
  final double bidPrice;
  final double askPrice;
  final double spreadPct;
  final String createdAt;
  final String updatedAt;

  const GuardedPosition({
    required this.symbol,
    required this.timeframe,
    required this.strategyRevision,
    required this.quantity,
    required this.entryPrice,
    required this.initialStopLoss,
    required this.stopLoss,
    required this.takeProfit1,
    required this.takeProfit2,
    required this.highestPrice,
    required this.lowestPrice,
    required this.lastPrice,
    required this.entryValueUsdt,
    required this.currentValueUsdt,
    required this.unrealizedPnlUsdt,
    required this.unrealizedPnlPct,
    required this.initialRiskUsdt,
    required this.atRiskUsdt,
    required this.lockedProfitUsdt,
    required this.potentialProfitTp1Usdt,
    required this.potentialProfitTp2Usdt,
    required this.riskRewardRatio,
    required this.distanceToTp1Pct,
    required this.distanceToTp2Pct,
    required this.distanceToSlPct,
    required this.rangeProgressPct,
    required this.entryMarkerPct,
    required this.breakEvenEnabled,
    required this.breakEvenTriggered,
    required this.breakEvenTriggerPrice,
    required this.distanceToBePct,
    required this.trailingStopEnabled,
    required this.trailingStopPct,
    required this.trailingStopCandidate,
    required this.maxRunupPct,
    required this.maxDrawdownPct,
    required this.drawdownFromPeakPct,
    required this.elapsedSeconds,
    required this.elapsedHuman,
    required this.change24hPct,
    required this.high24h,
    required this.low24h,
    required this.quoteVolume24h,
    required this.bidPrice,
    required this.askPrice,
    required this.spreadPct,
    required this.createdAt,
    required this.updatedAt,
  });

  factory GuardedPosition.fromJson(Map<String, dynamic> json) {
    final entry = _asDouble(json['entry_price']);
    final qty = _asDouble(json['quantity']);
    final last = _asDouble(json['last_price'], entry);
    final entryVal = _asDouble(json['entry_value_usdt'], qty * entry);
    final currVal = _asDouble(json['current_value_usdt'], qty * last);

    return GuardedPosition(
      symbol: (json['symbol'] ?? '').toString(),
      timeframe: json['timeframe']?.toString(),
      strategyRevision: _asInt(json['strategy_revision']),
      quantity: qty,
      entryPrice: entry,
      initialStopLoss: _asDouble(json['initial_stop_loss'], _asDouble(json['stop_loss'])),
      stopLoss: _asDouble(json['stop_loss']),
      takeProfit1: _asDouble(json['take_profit_1']),
      takeProfit2: _asDouble(json['take_profit_2']),
      highestPrice: _asDouble(json['highest_price'], last),
      lowestPrice: _asDouble(json['lowest_price'], last),
      lastPrice: last,
      entryValueUsdt: entryVal,
      currentValueUsdt: currVal,
      unrealizedPnlUsdt: _asDouble(json['unrealized_pnl_usdt'], currVal - entryVal),
      unrealizedPnlPct: _asDouble(json['unrealized_pnl_pct']),
      initialRiskUsdt: _asDouble(json['initial_risk_usdt']),
      atRiskUsdt: _asDouble(json['at_risk_usdt']),
      lockedProfitUsdt: _asDouble(json['locked_profit_usdt']),
      potentialProfitTp1Usdt: _asDouble(json['potential_profit_tp1_usdt']),
      potentialProfitTp2Usdt: _asDouble(json['potential_profit_tp2_usdt']),
      riskRewardRatio: _asDouble(json['risk_reward_ratio']),
      distanceToTp1Pct: _asDouble(json['distance_to_tp1_pct']),
      distanceToTp2Pct: _asDouble(json['distance_to_tp2_pct']),
      distanceToSlPct: _asDouble(json['distance_to_sl_pct']),
      rangeProgressPct: _asDouble(json['range_progress_pct'], 50.0).clamp(0.0, 100.0),
      entryMarkerPct: _asDouble(json['entry_marker_pct'], 35.0).clamp(0.0, 100.0),
      breakEvenEnabled: json['break_even_enabled'] == true,
      breakEvenTriggered: json['break_even_triggered'] == true,
      breakEvenTriggerPrice: _asDouble(json['break_even_trigger_price'], entry),
      distanceToBePct: _asDouble(json['distance_to_be_pct']),
      trailingStopEnabled: json['trailing_stop_enabled'] == true,
      trailingStopPct: _asDouble(json['trailing_stop_pct'], 1.2),
      trailingStopCandidate: _asDouble(json['trailing_stop_candidate']),
      maxRunupPct: _asDouble(json['max_runup_pct']),
      maxDrawdownPct: _asDouble(json['max_drawdown_pct']),
      drawdownFromPeakPct: _asDouble(json['drawdown_from_peak_pct']),
      elapsedSeconds: _asInt(json['elapsed_seconds']),
      elapsedHuman: (json['elapsed_human'] ?? '').toString(),
      change24hPct: _asDouble(json['change_24h_pct']),
      high24h: _asDouble(json['high_24h']),
      low24h: _asDouble(json['low_24h']),
      quoteVolume24h: _asDouble(json['quote_volume_24h']),
      bidPrice: _asDouble(json['bid_price']),
      askPrice: _asDouble(json['ask_price']),
      spreadPct: _asDouble(json['spread_pct']),
      createdAt: (json['created_at'] ?? '').toString(),
      updatedAt: (json['updated_at'] ?? '').toString(),
    );
  }
}

class GuardExecutionLog {
  final String symbol;
  final String reason;
  final double exitPrice;
  final double entryPrice;
  final double pnlPct;
  final double pnlUsdt;
  final double quantity;
  final String time;

  const GuardExecutionLog({
    required this.symbol,
    required this.reason,
    required this.exitPrice,
    required this.entryPrice,
    required this.pnlPct,
    required this.pnlUsdt,
    required this.quantity,
    required this.time,
  });

  factory GuardExecutionLog.fromJson(Map<String, dynamic> json) {
    final entry = _asDouble(json['entry_price']);
    final exit = _asDouble(json['exit_price']);
    final qty = _asDouble(json['quantity']);
    return GuardExecutionLog(
      symbol: (json['symbol'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      exitPrice: exit,
      entryPrice: entry,
      pnlPct: _asDouble(json['pnl_pct']),
      pnlUsdt: _asDouble(json['pnl_usdt'], (exit - entry) * qty),
      quantity: qty,
      time: (json['time'] ?? '').toString(),
    );
  }
}

class PositionGuardStatus {
  final bool guardEnabled;
  final bool isRunning;
  final double checkIntervalSec;
  final String? lastCheckAt;
  final GuardPortfolioSummary summary;
  final List<GuardedPosition> positions;
  final List<GuardExecutionLog> recentLogs;

  const PositionGuardStatus({
    required this.guardEnabled,
    required this.isRunning,
    required this.checkIntervalSec,
    required this.lastCheckAt,
    required this.summary,
    required this.positions,
    required this.recentLogs,
  });

  factory PositionGuardStatus.fromJson(Map<String, dynamic> json) {
    final rawPos = (json['positions'] as List<dynamic>?) ?? const [];
    final rawLogs = (json['recent_logs'] as List<dynamic>?) ?? const [];
    final rawSummary = (json['summary'] as Map<String, dynamic>?) ?? const {};

    return PositionGuardStatus(
      guardEnabled: json['guard_enabled'] == true,
      isRunning: json['is_running'] == true,
      checkIntervalSec: _asDouble(json['check_interval_sec'], 4.0),
      lastCheckAt: json['last_check_at']?.toString(),
      summary: GuardPortfolioSummary.fromJson(rawSummary),
      positions: rawPos
          .map((e) => GuardedPosition.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      recentLogs: rawLogs
          .map((e) => GuardExecutionLog.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}