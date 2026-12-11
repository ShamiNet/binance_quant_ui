import 'package:flutter/material.dart';

import '../../models/backtest_result.dart';
import '../../quant_theme.dart';
import 'equity_curve_chart.dart';

class WalkForwardResults extends StatelessWidget {
  final Map<String, dynamic> result;

  const WalkForwardResults({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final folds = (result['folds'] as List?) ?? [];
    final points = ((result['equity_curve'] as List?) ?? [])
        .map((p) => EquityPoint.fromJson(Map<String, dynamic>.from(p)))
        .toList();
    final netProfit = (result['net_profit_usdt'] as num?)?.toDouble() ?? 0.0;
    final profitColor =
        netProfit >= 0 ? QuantTheme.emerald : QuantTheme.crimson;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Divider(height: 1),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: QuantTheme.pillBadgeDecoration(
                QuantTheme.cyan,
                radius: 8,
              ),
              child: Text(
                '${result['symbol']} • ${result['timeframe']} • نوافذ الاختبار: ${result['tested_folds']}',
                style: QuantTheme.tabularNumberStyle(
                  color: QuantTheme.cyan,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
            ),
            _statPill(
              'رأس المال النهائي',
              '${result['final_capital']} USDT',
              QuantTheme.textPrimary,
            ),
            _statPill(
              'الربح الصافي',
              '${result['net_profit_usdt']} USDT',
              profitColor,
            ),
            _statPill(
              'التراجع',
              '${result['max_drawdown_pct']}%',
              QuantTheme.crimson,
            ),
            _statPill(
              'Sharpe',
              '${result['sharpe_ratio']}',
              QuantTheme.amber,
            ),
            _statPill(
              'الصفقات',
              '${result['total_trades']}',
              QuantTheme.violet,
            ),
          ],
        ),
        if (points.length > 1) ...[
          const SizedBox(height: 12),
          EquityCurveChart(
            points: points,
            initialCapital:
                (result['initial_capital'] as num?)?.toDouble() ?? 0.0,
          ),
        ],
        if (folds.isNotEmpty) ...[
          const SizedBox(height: 12),
          ...folds.map((raw) {
            final fold = Map<String, dynamic>.from(raw);
            final foldPnl =
                (fold['net_profit_usdt'] as num?)?.toDouble() ?? 0.0;
            final foldColor =
                foldPnl >= 0 ? QuantTheme.emerald : QuantTheme.crimson;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              decoration: BoxDecoration(
                color: QuantTheme.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: foldColor.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'نافذة ${fold['fold']}  |  ${fold['test_start']} إلى ${fold['test_end']}',
                        style: QuantTheme.tabularNumberStyle(
                          color: QuantTheme.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: QuantTheme.pillBadgeDecoration(
                          foldColor,
                          radius: 6,
                        ),
                        child: Text(
                          'نتيجة الاختبار: ${fold['net_profit_usdt']} USDT',
                          style: QuantTheme.tabularNumberStyle(
                            color: foldColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'معاملات مختارة: ${fold['selected_params']}',
                    style: QuantTheme.tabularNumberStyle(
                      color: QuantTheme.muted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: QuantTheme.amber.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: QuantTheme.amber.withValues(alpha: 0.35),
            ),
          ),
          child: const Text(
            'تُغلق المراكز عند حدود النوافذ. النتائج تتضمن العمولة والانزلاق ولا تضمن أداءً مستقبلياً.',
            style: TextStyle(
              color: QuantTheme.amber,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _statPill(String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: QuantTheme.background,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(color: QuantTheme.muted, fontSize: 11.5),
          ),
          Text(
            value,
            textDirection: TextDirection.ltr,
            style: QuantTheme.tabularNumberStyle(
              color: accent,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}