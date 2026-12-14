import 'package:flutter/material.dart';

import '../../models/trade_record.dart';
import '../../quant_theme.dart';
import '../info_explain_box.dart';
import '../inspection/inspection_formatters.dart';

class TradeLedgerTable extends StatelessWidget {
  final TradeLedgerSummary? ledger;

  const TradeLedgerTable({super.key, required this.ledger});

  @override
  Widget build(BuildContext context) {
    final trades = ledger?.trades ?? [];
    final realizedPositive = (ledger?.totalRealizedPnlUsdt ?? 0.0) >= 0;
    final realizedColor = realizedPositive
        ? QuantTheme.emerald
        : QuantTheme.crimson;

    return InfoExplainBox(
      title: 'سجل الصفقات المنفذة (Trade Ledger)',
      benefit: 'يوثق كل عملية شراء أو بيع قمت بتنفيذها مع السعر والكمية وصافي الربح أو الخسارة المحققة.',
      howToUse: 'راجعه باستمرار لتقييم دقة قراراتك ونسبة صفقاتك الرابحة.',
      accentColor: QuantTheme.cyan,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: QuantTheme.glassCardDecoration(radius: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: QuantTheme.cyan.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: QuantTheme.cyan.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Icon(
                        Icons.receipt_long_rounded,
                        color: QuantTheme.cyan,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'سجل الصفقات المنفذة (Trade Ledger)',
                      style: TextStyle(
                        color: QuantTheme.textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                if (ledger != null)
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: QuantTheme.pillBadgeDecoration(
                          QuantTheme.amber,
                          radius: 9,
                        ),
                        child: Text(
                          'نسبة الفوز: ${ledger!.winRatePct.toStringAsFixed(1)}%',
                          style: QuantTheme.tabularNumberStyle(
                            color: QuantTheme.amber,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: QuantTheme.pillBadgeDecoration(
                          realizedColor,
                          radius: 9,
                          fillAlpha: 0.14,
                        ),
                        child: Text(
                          'صافي الربح المحقق: \$${ledger!.totalRealizedPnlUsdt.toStringAsFixed(2)}',
                          style: QuantTheme.tabularNumberStyle(
                            color: realizedColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (trades.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: BoxDecoration(
                  color: QuantTheme.background,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: QuantTheme.line),
                ),
                child: const Center(
                  child: Text(
                    'لا توجد صفقات مسجلة في السجل بعد.',
                    style: TextStyle(color: QuantTheme.muted, fontSize: 13),
                  ),
                ),
              )
            else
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
                        constraints: BoxConstraints(
                          minWidth: constraints.maxWidth,
                        ),
                        child: DataTable(
                          columnSpacing: 26,
                          headingRowHeight: 44,
                          dataRowMinHeight: 44,
                          dataRowMaxHeight: 50,
                          headingRowColor: WidgetStateProperty.all(
                            QuantTheme.raised,
                          ),
                          headingTextStyle: const TextStyle(
                            color: QuantTheme.muted,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                          dataTextStyle: QuantTheme.tabularNumberStyle(
                            color: QuantTheme.textPrimary,
                            fontSize: 13,
                          ),
                          columns: const [
                            DataColumn(label: Text('دليل الدخول')),
                            DataColumn(label: Text('التوقيت (UTC)')),
                            DataColumn(label: Text('العملة')),
                            DataColumn(label: Text('نوع العملية')),
                            DataColumn(label: Text('سعر التنفيذ')),
                            DataColumn(label: Text('الكمية')),
                            DataColumn(label: Text('الإجمالي (USDT)')),
                          ],
                          rows: trades.take(25).map((t) {
                            final isBuy = t.side.toUpperCase() == 'BUY';
                            final sideColor = isBuy
                                ? QuantTheme.emerald
                                : QuantTheme.crimson;
                            return DataRow(
                              cells: [
                                DataCell(
                                  TextButton(
                                    onPressed: () => showDialog<void>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text(
                                          'دليل الدخول المحفوظ',
                                        ),
                                        content: SelectableText(
                                          'أمر التنفيذ: ${t.orderId}\nتوقيت UTC: ${t.timestampUtc}\nمعرف الدليل: ${t.entryAuditId ?? "غير متاح"}\nالحالة: ${t.entryAuditStatus ?? "لا توجد لقطة تاريخية محفوظة"}\n${t.entryAudit ?? "لا يُستعاض عن الدليل المفقود بالتحليل الحالي."}',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context),
                                            child: const Text('إغلاق'),
                                          ),
                                        ],
                                      ),
                                    ),
                                    child: Text(
                                      t.entryAuditId == null
                                          ? 'غير متاح'
                                          : 'عرض الدليل',
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    t.timestampUtc,
                                    textDirection: TextDirection.ltr,
                                    style: QuantTheme.tabularNumberStyle(
                                      color: QuantTheme.muted,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    t.symbol,
                                    textDirection: TextDirection.ltr,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: QuantTheme.textPrimary,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: QuantTheme.pillBadgeDecoration(
                                      sideColor,
                                      radius: 7,
                                      fillAlpha: 0.14,
                                    ),
                                    child: Text(
                                      isBuy ? 'شراء (BUY)' : 'بيع (SELL)',
                                      style: TextStyle(
                                        color: sideColor,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    '\$${formatCryptoPrice(t.price)}',
                                    textDirection: TextDirection.ltr,
                                    style: QuantTheme.tabularNumberStyle(
                                      color: QuantTheme.textSecondary,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    t.quantity.toStringAsFixed(5),
                                    textDirection: TextDirection.ltr,
                                    style: QuantTheme.tabularNumberStyle(
                                      color: QuantTheme.textSecondary,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    '\$${t.usdtAmount.toStringAsFixed(2)}',
                                    textDirection: TextDirection.ltr,
                                    style: QuantTheme.tabularNumberStyle(
                                      color: QuantTheme.textPrimary,
                                      fontWeight: FontWeight.w700,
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
      ),
    );
  }
}
