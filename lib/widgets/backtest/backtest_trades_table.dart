import 'package:flutter/material.dart';

import '../../models/backtest_result.dart';
import '../../quant_theme.dart';

class BacktestTradesTable extends StatelessWidget {
  final List<BacktestTradeItem> trades;

  const BacktestTradesTable({super.key, required this.trades});

  @override
  Widget build(BuildContext context) {
    if (trades.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: QuantTheme.glassCardDecoration(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: QuantTheme.cyan.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.list_alt_rounded,
                      color: QuantTheme.cyan,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Text(
                    'سجل صفقات الاختبار الرجعي التفصيلي (نقاط الدخول والخروج)',
                    style: TextStyle(
                      color: QuantTheme.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: QuantTheme.pillBadgeDecoration(QuantTheme.amber),
                child: Text(
                  'الصفقات المعروضة: ${trades.length}',
                  style: QuantTheme.tabularNumberStyle(
                    color: QuantTheme.amber,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: QuantTheme.background.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: QuantTheme.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: DataTable(
                      headingRowHeight: 42,
                      dataRowMinHeight: 40,
                      dataRowMaxHeight: 46,
                      columnSpacing: 22,
                      headingRowColor: WidgetStateProperty.all(
                        QuantTheme.raised,
                      ),
                      headingTextStyle: const TextStyle(
                        color: QuantTheme.amber,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                      dataTextStyle: QuantTheme.tabularNumberStyle(
                        color: QuantTheme.textSecondary,
                        fontSize: 12.5,
                      ),
                      columns: const [
                        DataColumn(label: Text('العملة')),
                        DataColumn(label: Text('وقت الدخول')),
                        DataColumn(label: Text('سعر الدخول')),
                        DataColumn(label: Text('وقت الخروج')),
                        DataColumn(label: Text('سعر الخروج')),
                        DataColumn(label: Text('سبب الإغلاق')),
                        DataColumn(label: Text('الربح / الخسارة')),
                      ],
                      rows: trades.map((t) {
                        final win = t.pnlUsdt >= 0;
                        final pnlColor =
                            win ? QuantTheme.emerald : QuantTheme.crimson;
                        final reasonColor =
                            win ? QuantTheme.cyan : QuantTheme.amber;

                        return DataRow(
                          cells: [
                            DataCell(
                              Text(
                                t.symbol,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  color: QuantTheme.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                t.entryTime,
                                textDirection: TextDirection.ltr,
                                style: QuantTheme.tabularNumberStyle(
                                  color: QuantTheme.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                t.entryPrice.toStringAsFixed(4),
                                textDirection: TextDirection.ltr,
                              ),
                            ),
                            DataCell(
                              Text(
                                t.exitTime,
                                textDirection: TextDirection.ltr,
                                style: QuantTheme.tabularNumberStyle(
                                  color: QuantTheme.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                t.exitPrice.toStringAsFixed(4),
                                textDirection: TextDirection.ltr,
                              ),
                            ),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: QuantTheme.pillBadgeDecoration(
                                  reasonColor,
                                  radius: 6,
                                  fillAlpha: 0.12,
                                ),
                                child: Text(
                                  t.exitReason,
                                  style: TextStyle(
                                    color: reasonColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                '${win ? "+" : ""}${t.pnlUsdt.toStringAsFixed(2)} \$ (${t.pnlPct.toStringAsFixed(2)}%)',
                                textDirection: TextDirection.ltr,
                                style: QuantTheme.tabularNumberStyle(
                                  color: pnlColor,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}