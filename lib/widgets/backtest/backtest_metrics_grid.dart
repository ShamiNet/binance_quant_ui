import 'package:flutter/material.dart';

import '../../models/backtest_result.dart';
import '../../quant_theme.dart';

class BacktestMetricsGrid extends StatelessWidget {
  final PortfolioBacktestResult result;

  const BacktestMetricsGrid({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final isPositive = result.netProfitUsdt >= 0;
    final pnlColor = isPositive ? QuantTheme.emerald : QuantTheme.crimson;
    String metric(String key, {String unit = ''}) {
      final value = result.performanceSummary[key];
      return value is num && value.isFinite
          ? '${value.toStringAsFixed(2)}$unit'
          : 'غير معرّف';
    }

    final cards = <Widget>[
      _metricCard(
        title: 'صافي الربح / الخسارة',
        value:
            '${isPositive ? "+" : ""}${result.netProfitUsdt.toStringAsFixed(2)} \$ (${result.netProfitPct.toStringAsFixed(2)}%)',
        color: pnlColor,
        icon: isPositive
            ? Icons.trending_up_rounded
            : Icons.trending_down_rounded,
      ),
      _metricCard(
        title: 'معامل شارب (Sharpe)',
        value: result.performanceSummary.containsKey('sharpe_ratio')
            ? metric('sharpe_ratio')
            : result.sharpeRatio.toStringAsFixed(2),
        color: QuantTheme.amber,
        icon: Icons.speed_rounded,
      ),
      _metricCard(
        title: 'أقصى تراجع (Max DD)',
        value: '${result.maxDrawdownPct.toStringAsFixed(2)}%',
        color: QuantTheme.crimson,
        icon: Icons.south_east_rounded,
      ),
      _metricCard(
        title: 'نسبة النجاح (Win Rate)',
        value: result.totalTrades == 0
            ? 'غير معرّف (0 صفقة)'
            : '${result.winRatePct.toStringAsFixed(1)}% (${result.totalTrades} صفقة)',
        color: QuantTheme.cyan,
        icon: Icons.check_circle_outline_rounded,
      ),
      _metricCard(
        title: 'معامل الربح (Profit Factor)',
        value: result.profitFactor?.toStringAsFixed(2) ?? 'غير معرّف',
        color: QuantTheme.violet,
        icon: Icons.balance_rounded,
      ),
      _metricCard(
        title: 'Sortino',
        value: metric('sortino_ratio'),
        color: QuantTheme.amber,
        icon: Icons.speed_rounded,
      ),
      _metricCard(
        title: 'متوسط نتيجة الصفقة (Expectancy)',
        value: metric('expectancy_usdt', unit: ' USDT'),
        color: QuantTheme.cyan,
        icon: Icons.calculate_outlined,
      ),
      _metricCard(
        title: 'إجمالي العمولات',
        value: metric('total_fees', unit: ' USDT'),
        color: QuantTheme.muted,
        icon: Icons.receipt_long_outlined,
      ),
      _metricCard(
        title: 'تكلفة الانزلاق',
        value: metric('total_slippage_cost', unit: ' USDT'),
        color: QuantTheme.muted,
        icon: Icons.swap_vert_rounded,
      ),
      _metricCard(
        title: 'متوسط العائد المحقق إلى المخاطرة',
        value: metric('realized_r_multiple'),
        color: QuantTheme.cyan,
        icon: Icons.balance_rounded,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (result.totalTrades < 30)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              'عينة أقل من 30 صفقة؛ الأرقام وصفية ولا تثبت ربحية الاستراتيجية.',
            ),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1060
                ? 5
                : constraints.maxWidth >= 680
                ? 3
                : constraints.maxWidth >= 440
                ? 2
                : 1;
            const spacing = 10.0;
            final itemWidth =
                (constraints.maxWidth - (columns - 1) * spacing) / columns;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final card in cards)
                  SizedBox(width: itemWidth, child: card),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: QuantTheme.glassCardDecoration(radius: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: QuantTheme.amber.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.pie_chart_outline_rounded,
                      color: QuantTheme.amber,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Text(
                    'تفصيل الأداء حسب العملة',
                    style: TextStyle(
                      color: QuantTheme.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...result.perSymbol.map((s) {
                final c = s.netProfitUsdt >= 0
                    ? QuantTheme.emerald
                    : QuantTheme.crimson;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: QuantTheme.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: c.withValues(alpha: 0.28)),
                  ),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: QuantTheme.raised,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: QuantTheme.line),
                        ),
                        child: Text(
                          s.symbol,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: QuantTheme.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Text(
                        'الصفقات: ${s.totalTrades}  |  النجاح: ${s.winRatePct.toStringAsFixed(1)}%',
                        style: QuantTheme.tabularNumberStyle(
                          color: QuantTheme.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                      Text(
                        'Sharpe: ${s.sharpeRatio.toStringAsFixed(2)}',
                        style: QuantTheme.tabularNumberStyle(
                          color: QuantTheme.amber,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: QuantTheme.pillBadgeDecoration(
                          c,
                          radius: 7,
                          fillAlpha: 0.14,
                        ),
                        child: Text(
                          '${s.netProfitUsdt >= 0 ? "+" : ""}${s.netProfitUsdt.toStringAsFixed(2)} \$ (${s.netProfitPct.toStringAsFixed(2)}%)',
                          textDirection: TextDirection.ltr,
                          style: QuantTheme.tabularNumberStyle(
                            color: c,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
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

  Widget _metricCard({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: QuantTheme.glassCardDecoration(
        borderColor: color.withValues(alpha: 0.32),
        radius: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: QuantTheme.muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            textDirection: TextDirection.ltr,
            style: QuantTheme.tabularNumberStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
