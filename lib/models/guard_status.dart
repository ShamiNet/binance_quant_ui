double? _finite(dynamic v) {
  final n = v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');
  return n != null && n.isFinite ? n : null;
}

double _asDouble(dynamic v, [double fallback = 0.0]) => _finite(v) ?? fallback;
double? _positive(dynamic v) {
  final n = _finite(v);
  return n != null && n > 0 ? n : null;
}

const _percent = 10.0 * 10;
double? _sum(Iterable<double?> values) => values.any((v) => v == null)
    ? null
    : values.fold<double>(0, (a, v) => a + v!);

extension GuardNumberText on double? {
  String fixed(int digits) => this?.toStringAsFixed(digits) ?? 'غير متاح';
  String money({bool signed = false}) {
    final value = this;
    if (value == null) return 'غير متاح';
    final sign = value < 0
        ? '-'
        : signed
        ? '+'
        : '';
    return '$sign\$${value.abs().toStringAsFixed(2)}';
  }

  String percent({bool signed = false}) {
    final value = this;
    if (value == null) return 'غير متاح';
    return '${signed && value >= 0 ? '+' : ''}${value.toStringAsFixed(2)}%';
  }
}

int _asInt(dynamic v, [int fallback = 0]) => _finite(v)?.toInt() ?? fallback;

class GuardPortfolioSummary {
  final int activeCount;
  final double totalInvestedUsdt;
  final double? totalCurrentValueUsdt;
  final double? totalUnrealizedPnlUsdt;
  final double? totalUnrealizedPnlPct;
  final double totalAtRiskUsdt;
  final double totalLockedProfitUsdt;
  final double totalPotentialTp1Usdt;
  final int breakEvenProtectedCount;
  final int trailingActiveCount;
  final int? closedCount;
  final double? realizedPnlUsdt;
  final double? closedWinRatePct;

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
      totalCurrentValueUsdt: _finite(json['total_current_value_usdt']),
      totalUnrealizedPnlUsdt: _finite(json['total_unrealized_pnl_usdt']),
      totalUnrealizedPnlPct: _finite(json['total_unrealized_pnl_pct']),
      totalAtRiskUsdt: _asDouble(json['total_at_risk_usdt']),
      totalLockedProfitUsdt: _asDouble(json['total_locked_profit_usdt']),
      totalPotentialTp1Usdt: _asDouble(json['total_potential_tp1_usdt']),
      breakEvenProtectedCount: _asInt(json['break_even_protected_count']),
      trailingActiveCount: _asInt(json['trailing_active_count']),
      closedCount: _finite(json['closed_count'])?.toInt(),
      realizedPnlUsdt: _finite(json['realized_pnl_usdt']),
      closedWinRatePct: _finite(json['closed_win_rate_pct']),
    );
  }
}

class GuardedPosition {
  final String lifecycleState;
  final String symbol;
  final String? timeframe;
  final int strategyRevision;
  final double quantity;
  final double entryPrice;
  final double initialStopLoss;
  final double stopLoss;
  final double takeProfit1;
  final double takeProfit2;
  final double? highestPrice;
  final double? lowestPrice;
  final double? lastPrice;
  final double entryValueUsdt;
  final double? currentValueUsdt;
  final double? unrealizedPnlUsdt;
  final double? unrealizedPnlPct;
  final double initialRiskUsdt;
  final double atRiskUsdt;
  final double lockedProfitUsdt;
  final double potentialProfitTp1Usdt;
  final double potentialProfitTp2Usdt;
  final double riskRewardRatio;
  final double? distanceToTp1Pct;
  final double? distanceToTp2Pct;
  final double? distanceToSlPct;
  final double? rangeProgressPct;
  final double entryMarkerPct;
  final bool breakEvenEnabled;
  final bool breakEvenTriggered;
  final double breakEvenTriggerPrice;
  final double? distanceToBePct;
  final bool trailingStopEnabled;
  final double trailingStopPct;
  final double? trailingStopCandidate;
  final double? maxRunupPct;
  final double? maxDrawdownPct;
  final double? drawdownFromPeakPct;
  final int? elapsedSeconds;
  final String elapsedHuman;
  final double? change24hPct;
  final double? high24h;
  final double? low24h;
  final double? quoteVolume24h;
  final double? bidPrice;
  final double? askPrice;
  final double? spreadPct;
  final String createdAt;
  final String updatedAt;

  const GuardedPosition({
    this.lifecycleState = 'ACTIVE',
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
    final qty = _positive(json['quantity']) ?? 0;
    final last = _positive(json['last_price']);
    final entryVal = _asDouble(json['entry_value_usdt'], qty * entry);
    final currVal =
        _finite(json['current_value_usdt']) ??
        (last == null ? null : qty * last);
    final sl = _asDouble(json['stop_loss']);
    final initialSl = _asDouble(json['initial_stop_loss'], sl);
    final tp1 = _asDouble(json['take_profit_1']);
    final tp2 = _asDouble(json['take_profit_2']);
    final risk = ((entry - initialSl) * qty).clamp(0.0, double.infinity);
    final pnl =
        _finite(json['unrealized_pnl_usdt']) ??
        (currVal == null ? null : currVal - entryVal);
    final highest = _positive(json['highest_price']);
    final be = entry + (tp1 - entry) / 2;
    double? distance(double price) =>
        last == null ? null : (price - last) / last * _percent;
    double? metric(String key, double? fallback) =>
        _finite(json[key]) ?? fallback;

    return GuardedPosition(
      lifecycleState: json['status']?.toString() ?? 'ACTIVE',
      symbol: (json['symbol'] ?? '').toString(),
      timeframe: json['timeframe']?.toString(),
      strategyRevision: _asInt(json['strategy_revision']),
      quantity: qty,
      entryPrice: entry,
      initialStopLoss: _asDouble(
        json['initial_stop_loss'],
        _asDouble(json['stop_loss']),
      ),
      stopLoss: _asDouble(json['stop_loss']),
      takeProfit1: _asDouble(json['take_profit_1']),
      takeProfit2: _asDouble(json['take_profit_2']),
      highestPrice: highest,
      lowestPrice: _positive(json['lowest_price']),
      lastPrice: last,
      entryValueUsdt: entryVal,
      currentValueUsdt: currVal,
      unrealizedPnlUsdt: pnl,
      unrealizedPnlPct: metric(
        'unrealized_pnl_pct',
        pnl == null || entryVal <= 0 ? null : pnl / entryVal * _percent,
      ),
      initialRiskUsdt: metric('initial_risk_usdt', risk)!,
      atRiskUsdt: metric(
        'at_risk_usdt',
        ((entry - sl) * qty).clamp(0.0, double.infinity),
      )!,
      lockedProfitUsdt: metric(
        'locked_profit_usdt',
        ((sl - entry) * qty).clamp(0.0, double.infinity),
      )!,
      potentialProfitTp1Usdt: metric(
        'potential_profit_tp1_usdt',
        (tp1 - entry) * qty,
      )!,
      potentialProfitTp2Usdt: metric(
        'potential_profit_tp2_usdt',
        (tp2 - entry) * qty,
      )!,
      riskRewardRatio: metric(
        'risk_reward_ratio',
        risk > 0 ? (tp1 - entry) * qty / risk : 0,
      )!,
      distanceToTp1Pct: metric('distance_to_tp1_pct', distance(tp1)),
      distanceToTp2Pct: metric('distance_to_tp2_pct', distance(tp2)),
      distanceToSlPct: metric(
        'distance_to_sl_pct',
        last == null ? null : (last - sl) / last * _percent,
      ),
      rangeProgressPct: metric(
        'range_progress_pct',
        last == null || tp1 <= sl ? null : (last - sl) / (tp1 - sl) * _percent,
      )?.clamp(0.0, _percent),
      entryMarkerPct:
          (_finite(json['entry_marker_pct']) ??
                  (tp1 > sl ? (entry - sl) / (tp1 - sl) * _percent : 0))
              .clamp(0.0, _percent),
      breakEvenEnabled: json['break_even_enabled'] == true,
      breakEvenTriggered: json['break_even_triggered'] == true,
      breakEvenTriggerPrice: metric('break_even_trigger_price', be)!,
      distanceToBePct: metric('distance_to_be_pct', distance(be)),
      trailingStopEnabled: json['trailing_stop_enabled'] == true,
      trailingStopPct: _asDouble(json['trailing_stop_pct'], 1.2),
      trailingStopCandidate: metric(
        'trailing_stop_candidate',
        highest == null
            ? null
            : highest *
                  (1 - _asDouble(json['trailing_stop_pct'], 1.2) / _percent),
      ),
      maxRunupPct: metric(
        'max_runup_pct',
        entry > 0 && highest != null
            ? (highest - entry) / entry * _percent
            : null,
      ),
      maxDrawdownPct: _finite(json['max_drawdown_pct']),
      drawdownFromPeakPct: metric(
        'drawdown_from_peak_pct',
        last == null || highest == null
            ? null
            : (highest - last) / highest * _percent,
      ),
      elapsedSeconds: _finite(json['elapsed_seconds'])?.toInt(),
      elapsedHuman: (json['elapsed_human'] ?? '').toString(),
      change24hPct: _finite(json['change_24h_pct']),
      high24h: _finite(json['high_24h']),
      low24h: _finite(json['low_24h']),
      quoteVolume24h: _finite(json['quote_volume_24h']),
      bidPrice: _finite(json['bid_price']),
      askPrice: _finite(json['ask_price']),
      spreadPct: _finite(json['spread_pct']),
      createdAt: (json['created_at'] ?? '').toString(),
      updatedAt: (json['updated_at'] ?? '').toString(),
    );
  }
}

class GuardExecutionLog {
  final Map<String, dynamic> evidence;
  final String symbol;
  final String reason;
  final double exitPrice;
  final double entryPrice;
  final double pnlPct;
  final double pnlUsdt;
  final double quantity;
  final String time;

  const GuardExecutionLog({
    this.evidence = const {},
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
    final qty = _positive(json['quantity']) ?? 0;
    return GuardExecutionLog(
      evidence: Map<String, dynamic>.unmodifiable(json),
      symbol: (json['symbol'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      exitPrice: exit,
      entryPrice: entry,
      pnlPct: _asDouble(
        json['pnl_pct'],
        entry > 0 ? (exit - entry) / entry * _percent : 0,
      ),
      pnlUsdt: _asDouble(json['pnl_usdt'], (exit - entry) * qty),
      quantity: qty,
      time: (json['time'] ?? '').toString(),
    );
  }
}

class PositionGuardStatus {
  final bool guardEnabled;
  final bool isRunning;
  final double? checkIntervalSec;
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

    final positions = rawPos
        .map(
          (e) => GuardedPosition.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
    final logs = rawLogs
        .map(
          (e) =>
              GuardExecutionLog.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
    final invested = positions.fold<double>(0, (a, p) => a + p.entryValueUsdt);
    final pnl = _sum(positions.map((p) => p.unrealizedPnlUsdt));
    final derived = <String, dynamic>{
      'active_count': positions.length,
      'total_invested_usdt': invested,
      'total_current_value_usdt': _sum(
        positions.map((p) => p.currentValueUsdt),
      ),
      'total_unrealized_pnl_usdt': pnl,
      'total_unrealized_pnl_pct': pnl == null || invested <= 0
          ? null
          : pnl / invested * _percent,
      'total_at_risk_usdt': _sum(positions.map((p) => p.atRiskUsdt)),
      'total_locked_profit_usdt': _sum(
        positions.map((p) => p.lockedProfitUsdt),
      ),
      'total_potential_tp1_usdt': _sum(
        positions.map((p) => p.potentialProfitTp1Usdt),
      ),
      'break_even_protected_count': positions
          .where((p) => p.stopLoss >= p.entryPrice)
          .length,
      'trailing_active_count': positions
          .where((p) => p.trailingStopEnabled)
          .length,
    };
    for (final item in rawSummary.entries) {
      if (_finite(item.value) != null) derived[item.key] = item.value;
    }
    return PositionGuardStatus(
      guardEnabled: json['guard_enabled'] == true,
      isRunning: json['is_running'] == true,
      checkIntervalSec: _positive(json['check_interval_sec']),
      lastCheckAt: json['last_check_at']?.toString(),
      summary: GuardPortfolioSummary.fromJson(derived),
      positions: positions,
      recentLogs: logs,
    );
  }
}
