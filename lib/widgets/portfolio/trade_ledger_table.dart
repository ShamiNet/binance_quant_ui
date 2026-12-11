import 'package:flutter/material.dart';

import '../../models/trade_record.dart';
import '../info_explain_box.dart';
import '../inspection/inspection_formatters.dart';

class TradeLedgerTable extends StatelessWidget {
  final TradeLedgerSummary? ledger;

  const TradeLedgerTable({super.key, required this.ledger});

  @override
  Widget build(BuildContext context) {
    final trades = ledger?.trades ?? [];
    return InfoExplainBox(
      title: 'سجل الصفقات المنفذة (Trade Ledger)',
      benefit: 'يوثق كل عملية شراء أو بيع قمت بتنفيذها مع السعر والكمية وصافي الربح أو الخسارة المحققة.',
      howToUse: 'راجعه باستمرار لتقييم دقة قراراتك ونسبة صفقاتك الرابحة.',
      accentColor: Colors.cyanAccent,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 19, 32, 49),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.receipt_long,
                  color: Colors.cyanAccent,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'سجل الصفقات المنفذة (Trade Ledger)',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (ledger != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'نسبة الفوز: ${ledger!.winRatePct.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (ledger!.totalRealizedPnlUsdt >= 0
                                  ? Colors.green
                                  : Colors.red)
                              .withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'صافي الربح المحقق: \$${ledger!.totalRealizedPnlUsdt.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: ledger!.totalRealizedPnlUsdt >= 0
                            ? Colors.greenAccent
                            : Colors.redAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            if (trades.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'لا توجد صفقات مسجلة في السجل بعد.',
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: constraints.maxWidth,
                      ),
                      child: DataTable(
                        columnSpacing: 26,
                        headingRowColor: WidgetStateProperty.all(
                          const Color(0xFF101624),
                        ),
                        headingTextStyle: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                        dataTextStyle: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                        columns: const [
                          DataColumn(label: Text('التوقيت (UTC)')),
                          DataColumn(label: Text('العملة')),
                          DataColumn(label: Text('نوع العملية')),
                          DataColumn(label: Text('سعر التنفيذ')),
                          DataColumn(label: Text('الكمية')),
                          DataColumn(label: Text('الإجمالي (USDT)')),
                        ],
                        rows: trades.take(25).map((t) {
                          final isBuy = t.side.toUpperCase() == 'BUY';
                          return DataRow(
                            cells: [
                              DataCell(Text(t.timestampUtc)),
                              DataCell(
                                Text(
                                  t.symbol,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (isBuy ? Colors.green : Colors.red)
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isBuy ? 'شراء (BUY)' : 'بيع (SELL)',
                                    style: TextStyle(
                                      color: isBuy
                                          ? Colors.greenAccent
                                          : Colors.redAccent,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(Text('\$${formatCryptoPrice(t.price)}')),
                              DataCell(Text(t.quantity.toStringAsFixed(5))),
                              DataCell(
                                Text('\$${t.usdtAmount.toStringAsFixed(2)}'),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
