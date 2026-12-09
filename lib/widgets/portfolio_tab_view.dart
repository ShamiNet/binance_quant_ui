
import 'package:flutter/material.dart';
import '../models/portfolio_holding.dart';
import '../models/trade_record.dart';

class PortfolioTabView extends StatelessWidget {
  final bool isLoadingPortfolio;
  final PortfolioSummary? portfolio;
  final TradeLedgerSummary? tradeLedger;
  final VoidCallback onRefreshPressed;
  final void Function(PortfolioHolding holding) onSellPressed;

  const PortfolioTabView({
    super.key,
    required this.isLoadingPortfolio,
    required this.portfolio,
    required this.tradeLedger,
    required this.onRefreshPressed,
    required this.onSellPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoadingPortfolio && portfolio == null) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFF0B90B)),
      );
    }

    final summary = portfolio;
    if (summary == null) {
      return const Center(
        child: Text(
          'تعذر تحميل بيانات المحفظة. تأكد من اتصال الخادم.',
          style: TextStyle(color: Colors.white54, fontSize: 16),
        ),
      );
    }

    final ledger = tradeLedger;
    final totalPnl = ledger?.totalRealizedPnlUsdt ?? 0.0;
    final pnlColor = totalPnl > 0
        ? const Color(0xFF00E676)
        : totalPnl < 0
            ? Colors.redAccent
            : Colors.white70;
    final pnlPrefix = totalPnl > 0 ? '+' : '';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF151C2B),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF28344B)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _portfolioStatCard(
                    'إجمالي قيمة المحفظة',
                    '${summary.totalPortfolioUsdt.toStringAsFixed(2)} USDT',
                    const Color(0xFFF0B90B),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _portfolioStatCard(
                    'السيولة النقدية (USDT)',
                    '${summary.usdtAvailable.toStringAsFixed(2)} USDT',
                    Colors.greenAccent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _portfolioStatCard(
                    'قيمة العملات المفتوحة',
                    '${summary.assetsValueUsdt.toStringAsFixed(2)} USDT',
                    Colors.cyanAccent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _portfolioStatCard(
                    'صافي الربح/الخسارة (PnL)',
                    '$pnlPrefix${totalPnl.toStringAsFixed(2)} USDT (${ledger?.winRatePct.toStringAsFixed(0) ?? 0}% نجاح)',
                    pnlColor,
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1F2B42),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                  onPressed: isLoadingPortfolio ? null : onRefreshPressed,
                  icon: const Icon(Icons.sync, size: 18),
                  label: const Text('تحديث الأسعار'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'العملات المفتوحة في المحفظة',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (summary.holdings.isEmpty)
            _emptyBox('لا توجد عملات مشتراة حالياً في محفظة Testnet.')
          else
            ...summary.holdings.map((item) => _buildHoldingCard(item)),
          const SizedBox(height: 22),
          Row(
            children: [
              const Text(
                'سجل الصفقات المنفذة والأرباح المحققة',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 10),
              if (ledger != null)
                Text(
                  '(${ledger.totalOrders} أمر | ${ledger.closedTrades} صفقة مغلقة)',
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (ledger == null || ledger.trades.isEmpty)
            _emptyBox(
              'لم يتم تنفيذ أي صفقات عبر المنصة بعد. ستظهر هنا تفاصيل الشراء والبيع وصافي الربح تلقائياً.',
            )
          else
            ...ledger.trades.map((trade) => _buildTradeRow(trade)),
        ],
      ),
    );
  }

  Widget _buildHoldingCard(PortfolioHolding item) {
    return Card(
      color: const Color(0xFF151C2B),
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFF28344B)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.cyanAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                item.symbol,
                style: const TextStyle(
                  color: Colors.cyanAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 24),
            _metricItem('الكمية المتاحة', '${item.freeQty} ${item.asset}', Colors.white),
            const SizedBox(width: 28),
            _metricItem('السعر اللحظي', '${item.currentPrice} USDT', Colors.amberAccent),
            const SizedBox(width: 28),
            _metricItem(
              'القيمة الحالية',
              '${item.valueUsdt.toStringAsFixed(2)} USDT',
              const Color(0xFF00E676),
            ),
            const Spacer(),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orangeAccent,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              ),
              onPressed: () => onSellPressed(item),
              icon: const Icon(Icons.sell, size: 18),
              label: const Text(
                'بيع فوري (Testnet)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTradeRow(ExecutedTradeRecord trade) {
    final isBuy = trade.side == 'BUY';
    final sideColor = isBuy ? const Color(0xFF00E676) : Colors.orangeAccent;
    final tradePnl = trade.realizedPnlUsdt;
    final tradePnlPct = trade.realizedPnlPct;

    return Card(
      color: const Color(0xFF151C2B),
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFF253047)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: sideColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                isBuy ? 'شراء BUY' : 'بيع SELL',
                style: TextStyle(color: sideColor, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
            const SizedBox(width: 14),
            SizedBox(
              width: 110,
              child: Text(
                trade.symbol,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
            _metricItem('الكمية', '${trade.quantity}', Colors.white70),
            const SizedBox(width: 24),
            _metricItem('سعر التنفيذ', '${trade.price} USDT', Colors.amberAccent),
            const SizedBox(width: 24),
            _metricItem('الإجمالي', '${trade.usdtAmount.toStringAsFixed(2)} USDT', Colors.white),
            const Spacer(),
            if (!isBuy && tradePnl != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: (tradePnl >= 0 ? Colors.green : Colors.red).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: tradePnl >= 0 ? Colors.greenAccent : Colors.redAccent,
                  ),
                ),
                child: Text(
                  'الربح/الخسارة: ${tradePnl >= 0 ? '+' : ''}${tradePnl.toStringAsFixed(2)} USDT (${tradePnlPct != null ? '${tradePnlPct >= 0 ? '+' : ''}${tradePnlPct.toStringAsFixed(2)}%' : ''})',
                  style: TextStyle(
                    color: tradePnl >= 0 ? Colors.greenAccent : Colors.redAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              )
            else
              Text('#${trade.orderId}', style: const TextStyle(color: Colors.white38, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _emptyBox(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF151C2B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF28344B)),
      ),
      child: Center(
        child: Text(text, style: const TextStyle(color: Colors.white54, fontSize: 14)),
      ),
    );
  }

  Widget _portfolioStatCard(String title, String value, Color accentColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF101622),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF253047)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white60, fontSize: 12)),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(color: accentColor, fontSize: 17, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _metricItem(String label, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        const SizedBox(height: 3),
        Text(value, style: TextStyle(color: valueColor, fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }
}