import 'package:flutter/material.dart';

import '../../models/portfolio_holding.dart';
import '../../quant_theme.dart';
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
    final cards = <Widget>[
      InfoExplainBox(
        title: 'الرصيد المتاح (USDT)',
        benefit: 'هو الدولار الرقمي النقدي الحر الجاهز للشراء الفوري.',
        howToUse:
            'يُستخدم لحساب حجم الصفقة الآمن دون المخاطرة بكل رأس المال.',
        accentColor: QuantTheme.emerald,
        showHelpIcon: true,
        child: _summaryCard(
          title: 'الرصيد المتاح (USDT)',
          value: summary != null
              ? '\$${summary!.usdtAvailable.toStringAsFixed(2)}'
              : '--',
          icon: Icons.payments_outlined,
          color: QuantTheme.emerald,
        ),
      ),
      InfoExplainBox(
        title: 'قيمة العملات المملوكة',
        benefit:
            'إجمالي القيمة السوقية الحالية لجميع العملات الرقمية في محفظتك.',
        howToUse: 'تتغير لحظياً حسب أسعار السوق في بايننس.',
        accentColor: QuantTheme.cyan,
        showHelpIcon: true,
        child: _summaryCard(
          title: 'قيمة العملات (Assets)',
          value: summary != null
              ? '\$${summary!.assetsValueUsdt.toStringAsFixed(2)}'
              : '--',
          icon: Icons.pie_chart_outline_rounded,
          color: QuantTheme.cyan,
        ),
      ),
      InfoExplainBox(
        title: 'إجمالي قيمة المحفظة',
        benefit:
            'مجموع الكاش المتاح (USDT) مضافاً إليه قيمة جميع العملات المملوكة.',
        howToUse: 'يعطيك الصورة الكاملة لصافي قيمة حسابك التجريبي.',
        accentColor: QuantTheme.amber,
        showHelpIcon: true,
        child: _summaryCard(
          title: 'إجمالي المحفظة',
          value: summary != null
              ? '\$${summary!.totalPortfolioUsdt.toStringAsFixed(2)}'
              : '--',
          icon: Icons.account_balance_wallet_outlined,
          color: QuantTheme.amber,
        ),
      ),
      InfoExplainBox(
        title: 'تحديث ومزامنة المحفظة',
        benefit:
            'يجلب أحدث الأرصدة والأسعار الفورية من حساب Binance Testnet.',
        howToUse: 'اضغط لتحديث الأرصدة بعد أي عملية شراء أو بيع.',
        accentColor: QuantTheme.cyan,
        child: Container(
          height: 92,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
          decoration: QuantTheme.glassCardDecoration(radius: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: QuantTheme.raised,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: QuantTheme.line),
                ),
                child: const Icon(
                  Icons.toll_rounded,
                  color: QuantTheme.textSecondary,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'عدد الأصول',
                      style: TextStyle(
                        color: QuantTheme.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      summary != null ? '${summary!.holdings.length}' : '0',
                      style: QuantTheme.tabularNumberStyle(
                        color: QuantTheme.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: onRefreshAll,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('تحديث'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: QuantTheme.cyan,
                  backgroundColor: QuantTheme.cyan.withValues(alpha: 0.1),
                  side: BorderSide(
                    color: QuantTheme.cyan.withValues(alpha: 0.45),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 980
            ? 4
            : constraints.maxWidth >= 560
                ? 2
                : 1;
        const spacing = 12.0;
        final itemWidth =
            (constraints.maxWidth - (columns - 1) * spacing) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final card in cards) SizedBox(width: itemWidth, child: card),
          ],
        );
      },
    );
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      height: 92,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      decoration: QuantTheme.glassCardDecoration(
        borderColor: color.withValues(alpha: 0.32),
        radius: 14,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  color.withValues(alpha: 0.22),
                  color.withValues(alpha: 0.06),
                ],
              ),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: color.withValues(alpha: 0.35)),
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
                  style: const TextStyle(
                    color: QuantTheme.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  textDirection: TextDirection.ltr,
                  style: QuantTheme.tabularNumberStyle(
                    color: color,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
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