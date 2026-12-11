import 'package:flutter/material.dart';

import '../../models/coin_report.dart';
import '../../models/spot_signal.dart';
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
    Color mainColor = const Color.fromARGB(255, 243, 192, 91);
    IconData actionIcon = Icons.auto_awesome;

    if (adv.action == 'BUY_NOW' || adv.action == 'BUY_ZONE_READY') {
      mainColor = const Color(0xFF00E676);
      actionIcon = Icons.trending_up;
    } else if (adv.action.startsWith('WAIT_BUY')) {
      mainColor = const Color(0xFF00E5FF);
      actionIcon = Icons.hourglass_bottom;
    } else if (adv.action == 'SELL_NOW' || adv.action == 'WAIT_SELL_TARGET') {
      mainColor = const Color(0xFFFF5252);
      actionIcon = Icons.trending_down;
    }

    Color continuityColor = Colors.white70;
    IconData continuityIcon = Icons.sync;
    if (adv.continuityStatus == 'CONFIRMED' ||
        adv.continuityStatus == 'TRIGGERED') {
      continuityColor = const Color(0xFF00E676);
      continuityIcon = Icons.verified;
    } else if (adv.continuityStatus == 'INVALIDATED_UPDATED') {
      continuityColor = Colors.orangeAccent;
      continuityIcon = Icons.update;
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
              mainColor.withValues(alpha: 0.16),
              const Color.fromARGB(255, 19, 32, 49),
            ],
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: mainColor.withValues(alpha: 0.7),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: mainColor.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: mainColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(actionIcon, color: Colors.black, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        '★ ${adv.shortLabel}',
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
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
                  decoration: BoxDecoration(
                    color: continuityColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: continuityColor.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(continuityIcon, color: continuityColor, size: 15),
                      const SizedBox(width: 6),
                      Text(
                        adv.continuityLabel,
                        style: TextStyle(
                          color: continuityColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'دقة التوجيه: ${adv.confidencePct.toStringAsFixed(1)}%  |  تحديث: ${adv.updatedAt}',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              adv.headline,
              style: TextStyle(
                color: mainColor,
                fontSize: 15.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (adv.rationale.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                adv.rationale,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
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
                    'النقطة المستهدفة (★)',
                    '${formatCryptoPrice(adv.targetPrice)} (${distPct >= 0 ? '+' : ''}${distPct.toStringAsFixed(2)}%)',
                    mainColor,
                  ),
                ),
                InfoExplainBox(
                  title: 'حد إلغاء النصيحة (Invalidation Level)',
                  benefit: 'السعر الذي إذا تجاوزه السوق تتغير بنية الحركة ويُلغى السيناريو الحالي تلقائياً.',
                  howToUse: 'يُستخدم كمرجع أمان للتأكد من عدم التمسك بنصيحة تغيرت ظروفها.',
                  accentColor: Colors.orangeAccent,
                  child: _advisoryBadge(
                    'حد إلغاء النصيحة',
                    formatCryptoPrice(adv.invalidationPrice),
                    Colors.orangeAccent,
                  ),
                ),
                if (canQuickBuy)
                  ElevatedButton.icon(
                    onPressed: () => onBuyPressed(reportToSpotSignal(report)),
                    icon: const Icon(Icons.bolt, size: 18),
                    label: const Text('تنفيذ النصيحة الآن (شراء)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00E676),
                      foregroundColor: Colors.black,
                      textStyle: const TextStyle(fontWeight: FontWeight.bold),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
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

  Widget _advisoryBadge(String title, String value, Color valueColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF121622),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
