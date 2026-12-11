import 'package:flutter/material.dart';

import '../../models/portfolio_holding.dart';
import '../info_explain_box.dart';

class PortfolioSummaryRow extends StatelessWidget {
  final PortfolioSummary? summary;
  final Future<void> Function() onRefreshAll;

  const PortfolioSummaryRow({
    super.key,
    required this.summary,
    required this.onRefreshAll,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: InfoExplainBox(
            title: 'الرصيد المتاح (USDT)',
            benefit: 'هو الدولار الرقمي النقدي الحر الجاهز للشراء الفوري.',
            howToUse:
                'يُستخدم لحساب حجم الصفقة الآمن دون المخاطرة بكل رأس المال.',
            accentColor: const Color(0xFF00E676),
            showHelpIcon: true,
            child: _summaryCard(
              title: 'الرصيد المتاح (USDT)',
              value: summary != null
                  ? '\$${summary!.usdtAvailable.toStringAsFixed(2)}'
                  : '--',
              icon: Icons.payments_outlined,
              color: const Color(0xFF00E676),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InfoExplainBox(
            title: 'قيمة العملات المملوكة',
            benefit: 'إجمالي القيمة السوقية الحالية لجميع العملات الرقمية في محفظتك.',
            howToUse: 'تتغير لحظياً حسب أسعار السوق في بايننس.',
            accentColor: Colors.cyanAccent,
            showHelpIcon: true,
            child: _summaryCard(
              title: 'قيمة العملات (Assets)',
              value: summary != null
                  ? '\$${summary!.assetsValueUsdt.toStringAsFixed(2)}'
                  : '--',
              icon: Icons.pie_chart_outline,
              color: Colors.cyanAccent,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InfoExplainBox(
            title: 'إجمالي قيمة المحفظة',
            benefit: 'مجموع الكاش المتاح (USDT) مضافاً إليه قيمة جميع العملات المملوكة.',
            howToUse: 'يعطيك الصورة الكاملة لصافي قيمة حسابك التجريبي.',
            accentColor: const Color.fromARGB(255, 243, 192, 91),
            showHelpIcon: true,
            child: _summaryCard(
              title: 'إجمالي المحفظة',
              value: summary != null
                  ? '\$${summary!.totalPortfolioUsdt.toStringAsFixed(2)}'
                  : '--',
              icon: Icons.account_balance_wallet_outlined,
              color: const Color.fromARGB(255, 243, 192, 91),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InfoExplainBox(
            title: 'تحديث ومزامنة المحفظة',
            benefit:
                'يجلب أحدث الأرصدة والأسعار الفورية من حساب Binance Testnet.',
            howToUse: 'اضغط لتحديث الأرصدة بعد أي عملية شراء أو بيع.',
            accentColor: const Color(0xFF2962FF),
            child: Container(
              height: 86,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 19, 32, 49),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'عدد الأصول',
                          style: TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          summary != null ? '${summary!.holdings.length}' : '0',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: onRefreshAll,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('تحديث'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2962FF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      height: 86,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 19, 32, 49),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
