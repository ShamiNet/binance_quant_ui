import 'package:flutter/material.dart';
import '../../models/backtest_result.dart';

class BacktestMetricsGrid extends StatelessWidget {
  final PortfolioBacktestResult result;

  const BacktestMetricsGrid({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final isPositive = result.netProfitUsdt >= 0;
    final pnlColor = isPositive ? const Color(0xFF0ECB81) : const Color(0xFFF6465D);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _metricCard(
              'صافي الربح / الخسارة',
              '${isPositive ? "+" : ""}${result.netProfitUsdt.toStringAsFixed(2)} \$ (${result.netProfitPct.toStringAsFixed(2)}%)',
              pnlColor,
            ),
            _metricCard('معامل شارب (Sharpe)', result.sharpeRatio.toStringAsFixed(2), const Color.fromARGB(255, 243, 192, 91)),
            _metricCard('أقصى تراجع (Max DD)', '${result.maxDrawdownPct.toStringAsFixed(2)}%', const Color(0xFFF6465D)),
            _metricCard('نسبة النجاح (Win Rate)', '${result.winRatePct.toStringAsFixed(1)}% (${result.totalTrades} صفقة)', Colors.cyanAccent),
            _metricCard('معامل الربح (Profit Factor)', result.profitFactor.toStringAsFixed(2), Colors.white),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color.fromARGB(255, 19, 32, 49),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('تفصيل الأداء حسب العملة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              ...result.perSymbol.map((s) {
                final c = s.netProfitUsdt >= 0 ? const Color(0xFF0ECB81) : const Color(0xFFF6465D);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(s.symbol, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      Text('الصفقات: ${s.totalTrades} | النجاح: ${s.winRatePct.toStringAsFixed(1)}%', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      Text('Sharpe: ${s.sharpeRatio.toStringAsFixed(2)}', style: const TextStyle(color: Color.fromARGB(255, 243, 192, 91), fontSize: 12)),
                      Text('${s.netProfitUsdt >= 0 ? "+" : ""}${s.netProfitUsdt.toStringAsFixed(2)} \$', style: TextStyle(color: c, fontWeight: FontWeight.bold)),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metricCard(String title, String value, Color color) {
    return Container(
      width: 215,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 19, 32, 49),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white60, fontSize: 11)),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
  }
}