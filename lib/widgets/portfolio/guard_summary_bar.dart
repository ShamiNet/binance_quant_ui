import 'package:flutter/material.dart';

import '../../models/guard_status.dart';
import '../../quant_theme.dart';

class GuardSummaryBar extends StatelessWidget {
  final GuardPortfolioSummary summary;

  const GuardSummaryBar({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final pnlPos = summary.totalUnrealizedPnlUsdt >= 0;
    final pnlColor = pnlPos ? QuantTheme.emerald : QuantTheme.crimson;
    final hasLocked = summary.totalLockedProfitUsdt > 0;

    final cards = <Widget>[
      _kpiCard(
        icon: Icons.account_balance_wallet_outlined,
        accent: QuantTheme.cyan,
        label: 'القيمة المراقبة الحالية',
        primary: '\$${summary.totalCurrentValueUsdt.toStringAsFixed(2)}',
        secondary: 'رأس المال: \$${summary.totalInvestedUsdt.toStringAsFixed(2)}',
      ),
      _kpiCard(
        icon: pnlPos ? Icons.trending_up_rounded : Icons.trending_down_rounded,
        accent: pnlColor,
        label: 'الربح / الخسارة العائمة',
        primary:
            '${pnlPos ? '+' : ''}\$${summary.totalUnrealizedPnlUsdt.toStringAsFixed(2)}',
        secondary:
            '${pnlPos ? '+' : ''}${summary.totalUnrealizedPnlPct.toStringAsFixed(2)}%',
      ),
      _kpiCard(
        icon: hasLocked ? Icons.verified_user_outlined : Icons.shield_outlined,
        accent: hasLocked ? QuantTheme.emerald : QuantTheme.amber,
        label: hasLocked ? 'الربح المؤمّن بالوقف' : 'المخاطرة النشطة عند SL',
        primary: hasLocked
            ? '+\$${summary.totalLockedProfitUsdt.toStringAsFixed(2)}'
            : '\$${summary.totalAtRiskUsdt.toStringAsFixed(2)}',
        secondary:
            'BE مؤمّن: ${summary.breakEvenProtectedCount}  |  Trailing: ${summary.trailingActiveCount}',
      ),
      _kpiCard(
        icon: Icons.flag_outlined,
        accent: QuantTheme.violet,
        label: 'الربح المستهدف (TP1)',
        primary: '+\$${summary.totalPotentialTp1Usdt.toStringAsFixed(2)}',
        secondary: summary.closedCount > 0
            ? 'مغلقة: ${summary.closedCount} (${summary.closedWinRatePct.toStringAsFixed(0)}% فوز)'
            : 'في انتظار تحقق الأهداف',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 920
            ? 4
            : constraints.maxWidth >= 520
                ? 2
                : 1;
        const spacing = 10.0;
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

  Widget _kpiCard({
    required IconData icon,
    required Color accent,
    required String label,
    required String primary,
    required String secondary,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: QuantTheme.background,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: QuantTheme.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  primary,
                  textDirection: TextDirection.ltr,
                  style: QuantTheme.tabularNumberStyle(
                    color: accent,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  secondary,
                  style: QuantTheme.tabularNumberStyle(
                    color: QuantTheme.textSecondary,
                    fontSize: 11,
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