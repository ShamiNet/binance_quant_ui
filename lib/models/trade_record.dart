class ExecutedTradeRecord {
  final int id;
  final String orderId;
  final String symbol;
  final String side;
  final double quantity;
  final double price;
  final double usdtAmount;
  final double? realizedPnlUsdt;
  final double? realizedPnlPct;
  final String timestampUtc;
  final String? entryAuditId;
  final String? entryAuditStatus;
  final Map<String, dynamic>? entryAudit;

  ExecutedTradeRecord({
    required this.id,
    required this.orderId,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.usdtAmount,
    required this.realizedPnlUsdt,
    required this.realizedPnlPct,
    required this.timestampUtc,
    this.entryAuditId,
    this.entryAuditStatus,
    this.entryAudit,
  });

  factory ExecutedTradeRecord.fromJson(Map<String, dynamic> json) {
    return ExecutedTradeRecord(
      id: (json['id'] as num).toInt(),
      orderId: json['order_id'].toString(),
      symbol: json['symbol'] as String,
      side: json['side'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      price: (json['price'] as num).toDouble(),
      usdtAmount: (json['usdt_amount'] as num).toDouble(),
      realizedPnlUsdt: (json['realized_pnl_usdt'] as num?)?.toDouble(),
      realizedPnlPct: (json['realized_pnl_pct'] as num?)?.toDouble(),
      timestampUtc: json['timestamp_utc'] as String,
      entryAuditId:
          json['entry_audit_id']?.toString() ??
          (json['entry_audit'] is Map
              ? json['entry_audit']['id']?.toString()
              : null),
      entryAuditStatus:
          json['entry_audit_status']?.toString() ??
          (json['entry_audit'] is Map
              ? json['entry_audit']['status']?.toString()
              : null),
      entryAudit: json['entry_audit'] is Map
          ? Map<String, dynamic>.from(json['entry_audit'])
          : null,
    );
  }
}

class TradeLedgerSummary {
  final int totalOrders;
  final int closedTrades;
  final int winningTrades;
  final double winRatePct;
  final double totalRealizedPnlUsdt;
  final List<ExecutedTradeRecord> trades;

  TradeLedgerSummary({
    required this.totalOrders,
    required this.closedTrades,
    required this.winningTrades,
    required this.winRatePct,
    required this.totalRealizedPnlUsdt,
    required this.trades,
  });

  factory TradeLedgerSummary.fromJson(Map<String, dynamic> json) {
    final rawTrades = json['trades'] as List<dynamic>? ?? const [];
    return TradeLedgerSummary(
      totalOrders: (json['total_orders'] as num?)?.toInt() ?? 0,
      closedTrades: (json['closed_trades'] as num?)?.toInt() ?? 0,
      winningTrades: (json['winning_trades'] as num?)?.toInt() ?? 0,
      winRatePct: (json['win_rate_pct'] as num?)?.toDouble() ?? 0.0,
      totalRealizedPnlUsdt:
          (json['total_realized_pnl_usdt'] as num?)?.toDouble() ?? 0.0,
      trades: rawTrades
          .map(
            (item) =>
                ExecutedTradeRecord.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}
