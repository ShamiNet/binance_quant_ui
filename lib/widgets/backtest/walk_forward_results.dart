import 'package:flutter/material.dart';

import '../../models/backtest_result.dart';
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text(
          '${result['symbol']} • ${result['timeframe']} • نوافذ الاختبار: ${result['tested_folds']}',
        ),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            Text('رأس المال النهائي: ${result['final_capital']} USDT'),
            Text('الربح الصافي: ${result['net_profit_usdt']} USDT'),
            Text('التراجع: ${result['max_drawdown_pct']}%'),
            Text('Sharpe: ${result['sharpe_ratio']}'),
            Text('الصفقات: ${result['total_trades']}'),
          ],
        ),
        if (points.length > 1)
          EquityCurveChart(
            points: points,
            initialCapital: (result['initial_capital'] as num).toDouble(),
          ),
        ...folds.map((raw) {
          final fold = Map<String, dynamic>.from(raw);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              'نافذة ${fold['fold']} | ${fold['test_start']} إلى ${fold['test_end']}\n'
              'نتيجة الاختبار: ${fold['net_profit_usdt']} USDT | معاملات مختارة: ${fold['selected_params']}',
            ),
          );
        }),
        const Text(
          'تُغلق المراكز عند حدود النوافذ. النتائج تتضمن العمولة والانزلاق ولا تضمن أداءً مستقبلياً.',
          style: TextStyle(color: Colors.amber, fontSize: 12),
        ),
      ],
    );
  }
}
