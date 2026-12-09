class PortfolioHolding {
  final String asset;
  final String symbol;
  final double totalQty;
  final double freeQty;
  final double currentPrice;
  final double valueUsdt;

  PortfolioHolding({
    required this.asset,
    required this.symbol,
    required this.totalQty,
    required this.freeQty,
    required this.currentPrice,
    required this.valueUsdt,
  });

  factory PortfolioHolding.fromJson(Map<String, dynamic> json) {
    return PortfolioHolding(
      asset: json['asset'] as String,
      symbol: json['symbol'] as String,
      totalQty: (json['total_qty'] as num).toDouble(),
      freeQty: (json['free_qty'] as num).toDouble(),
      currentPrice: (json['current_price'] as num).toDouble(),
      valueUsdt: (json['value_usdt'] as num).toDouble(),
    );
  }
}

class PortfolioSummary {
  final double usdtAvailable;
  final double assetsValueUsdt;
  final double totalPortfolioUsdt;
  final List<PortfolioHolding> holdings;

  PortfolioSummary({
    required this.usdtAvailable,
    required this.assetsValueUsdt,
    required this.totalPortfolioUsdt,
    required this.holdings,
  });

  factory PortfolioSummary.fromJson(Map<String, dynamic> json) {
    final list = json['holdings'] as List<dynamic>? ?? [];
    return PortfolioSummary(
      usdtAvailable: (json['usdt_available'] as num).toDouble(),
      assetsValueUsdt: (json['assets_value_usdt'] as num).toDouble(),
      totalPortfolioUsdt: (json['total_portfolio_usdt'] as num).toDouble(),
      holdings: list
          .map((e) => PortfolioHolding.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}