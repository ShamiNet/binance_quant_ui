import 'package:flutter/material.dart';

import '../../models/coin_report.dart';
import '../../models/spot_signal.dart';
import '../../quant_theme.dart';
import '../info_explain_box.dart';
import 'inspection_formatters.dart';

class TradeAdvisoryBanner extends StatelessWidget {
  final CoinInspectionReport report;
  final bool isServerOnline;
  final ValueChanged<SpotSignal> onBuyPressed;

  const TradeAdvisoryBanner({
    super.key,
    required this.report,
    required this.isServerOnline,
    required this.onBuyPressed,
  });

  @override
  Widget build(BuildContext context) {
    final adv = report.advisory;
    final pendingZone = adv.action == 'BUY_ZONE_READY';
    Color mainColor = QuantTheme.amber;
    IconData actionIcon = Icons.auto_awesome_rounded;

    if (adv.action == 'BUY_NOW') {
      mainColor = QuantTheme.emerald;
      actionIcon = Icons.trending_up_rounded;
    } else if (pendingZone || adv.action.startsWith('WAIT_BUY')) {
      mainColor = QuantTheme.cyan;
      actionIcon = Icons.hourglass_bottom_rounded;
    } else if (adv.action == 'SELL_NOW' || adv.action == 'WAIT_SELL_TARGET') {
      mainColor = QuantTheme.crimson;
      actionIcon = Icons.trending_down_rounded;
    }

    Color continuityColor = QuantTheme.textSecondary;
    IconData continuityIcon = Icons.sync_rounded;
    if (adv.continuityStatus == 'CONFIRMED' ||
        adv.continuityStatus == 'TRIGGERED') {
      continuityColor = QuantTheme.emerald;
      continuityIcon = Icons.verified_rounded;
    } else if (adv.continuityStatus == 'INVALIDATED_UPDATED') {
      continuityColor = QuantTheme.amber;
      continuityIcon = Icons.update_rounded;
    }

    final distPct = report.price > 0
        ? ((adv.targetPrice - report.price) / report.price) * 100.0
        : 0.0;
    final canQuickBuy =
        isServerOnline &&
        (adv.action == 'BUY_NOW' || adv.action == 'BUY_ZONE_READY');

    return InfoExplainBox(
      title: 'المستشار الدلالي المستمر (AI & Technical Live Advisory)',
      benefit: 'يدمج التحليل الفني (EMA، RSI، القمم والقيعان، عمق السيولة) مع الذكاء الاصطناعي لتحديد نقطة الشراء أو البيع الدقيقة وتأكيدها أو إلغائها لحظياً.',
      howToUse: 'إذا طلب المستشار الانتظار إلى نقطة محددة، راقب شارة (★) على الشارت وتأكد من استمرار شارة (تم تأكيد النصيحة باستمرار) قبل الدخول.',
      accentColor: mainColor,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              mainColor.withValues(alpha: 0.14),
              QuantTheme.surfaceGlass,
            ],
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: mainColor.withValues(alpha: 0.58),
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: mainColor.withValues(alpha: 0.1),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 9,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: mainColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(actionIcon, color: QuantTheme.background, size: 15),
                      const SizedBox(width: 6),
                      Text(
                        pendingZone
                            ? 'منطقة شراء محتملة — تنتظر التأكيد'
                            : '★ ${adv.shortLabel}',
                        style: const TextStyle(
                          color: QuantTheme.background,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: QuantTheme.pillBadgeDecoration(
                    continuityColor,
                    radius: 8,
                    fillAlpha: 0.13,
                    borderAlpha: 0.45,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(continuityIcon, color: continuityColor, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        adv.continuityLabel,
                        style: TextStyle(
                          color: continuityColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: QuantTheme.background.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: QuantTheme.line),
                  ),
                  child: Text(
                    'درجة شروط المستشار: ${adv.confidencePct.toStringAsFixed(1)}%  |  تحديث: ${adv.updatedAt}',
                    style: QuantTheme.tabularNumberStyle(
                      color: QuantTheme.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              pendingZone
                  ? 'منطقة شراء محتملة — تنتظر التأكيد. ${adv.headline}'
                  : adv.headline,
              style: TextStyle(
                color: mainColor,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                height: 1.35,
              ),
            ),
            if (adv.rationale.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                adv.rationale,
                style: const TextStyle(
                  color: QuantTheme.textSecondary,
                  fontSize: 12.5,
                  height: 1.48,
                ),
              ),
            ],
            const SizedBox(height: 11),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                InfoExplainBox(
                  title: 'النقطة المستهدفة للنصيحة (Target Point)',
                  benefit: 'السعر الدقيق الذي يوصي المستشار بالشراء أو البيع عنده، ويظهر بعلامة (★) على الشارت.',
                  howToUse:
                      'انتظر وصول السعر إلى هذا المستوى مع بقاء النصيحة مؤكدة.',
                  accentColor: mainColor,
                  child: _advisoryBadge(
                    title: 'النقطة المستهدفة (★)',
                    value:
                        '${formatCryptoPrice(adv.targetPrice)} (${distPct >= 0 ? '+' : ''}${distPct.toStringAsFixed(2)}%)',
                    valueColor: mainColor,
                    icon: Icons.my_location_rounded,
                  ),
                ),
                InfoExplainBox(
                  title: 'حد إلغاء النصيحة (Invalidation Level)',
                  benefit: 'السعر الذي إذا تجاوزه السوق تتغير بنية الحركة ويُلغى السيناريو الحالي تلقائياً.',
                  howToUse: 'يُستخدم كمرجع أمان للتأكد من عدم التمسك بنصيحة تغيرت ظروفها.',
                  accentColor: QuantTheme.amber,
                  child: _advisoryBadge(
                    title: 'حد إلغاء النصيحة',
                    value: formatCryptoPrice(adv.invalidationPrice),
                    valueColor: QuantTheme.amber,
                    icon: Icons.gpp_maybe_outlined,
                  ),
                ),
                if (canQuickBuy)
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: QuantTheme.emerald.withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: () => onBuyPressed(reportToSpotSignal(report)),
                      icon: const Icon(Icons.bolt_rounded, size: 18),
                      label: Text(
                        pendingZone
                            ? 'شراء يدوي قبل التأكيد'
                            : 'مراجعة شراء التوصية',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: QuantTheme.emerald,
                        foregroundColor: QuantTheme.background,
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _advisoryBadge({
    required String title,
    required String value,
    required Color valueColor,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: QuantTheme.background.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: valueColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 12, color: QuantTheme.muted),
              const SizedBox(width: 5),
              Text(
                title,
                style: const TextStyle(
                  color: QuantTheme.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            textDirection: TextDirection.ltr,
            style: QuantTheme.tabularNumberStyle(
              color: valueColor,
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}
