import 'package:flutter/material.dart';
import '../../models/backtest_result.dart';

class BacktestTradesTable extends StatelessWidget {
  final List<BacktestTradeItem> trades;

  const BacktestTradesTable({super.key, required this.trades});

  @override
  Widget build(BuildContext context) {
    if (trades.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 19, 32, 49),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'سجل صفقات الاختبار الرجعي التفصيلي (نقاط الدخول والخروج)',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
              ),
              Text('عدد الصفقات المعروضة: ${trades.length}', style: const TextStyle(color: Colors.white54, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 36,
              dataRowMinHeight: 34,
              dataRowMaxHeight: 40,
              columnSpacing: 22,
              headingTextStyle: const TextStyle(color: Color.fromARGB(255, 243, 192, 91), fontWeight: FontWeight.bold, fontSize: 12),
              dataTextStyle: const TextStyle(color: Colors.white70, fontSize: 12),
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
                final pnlColor = win ? const Color(0xFF0ECB81) : const Color(0xFFF6465D);
                return DataRow(cells: [
                  DataCell(Text(t.symbol, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                  DataCell(Text(t.entryTime)),
                  DataCell(Text(t.entryPrice.toStringAsFixed(4))),
                  DataCell(Text(t.exitTime)),
                  DataCell(Text(t.exitPrice.toStringAsFixed(4))),
                  DataCell(Text(t.exitReason, style: TextStyle(color: win ? Colors.cyanAccent : Colors.orangeAccent))),
                  DataCell(Text(
                    '${win ? "+" : ""}${t.pnlUsdt.toStringAsFixed(2)} \$ (${t.pnlPct.toStringAsFixed(2)}%)',
                    style: TextStyle(color: pnlColor, fontWeight: FontWeight.bold),
                  )),
                ]);
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}