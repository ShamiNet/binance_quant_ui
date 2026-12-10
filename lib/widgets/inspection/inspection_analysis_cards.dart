import 'package:flutter/material.dart';

import '../../models/coin_report.dart';
import '../info_explain_box.dart';
import 'inspection_formatters.dart';

Widget buildInspectionMetricBadge(
  String title,
  String value,
  Color valueColor,
) {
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

class InspectionOrderFlowCard extends StatelessWidget {
  final OrderFlowData flow;

  const InspectionOrderFlowCard({super.key, required this.flow});

  @override
  Widget build(BuildContext context) {
    final bidFlex = (flow.bidSharePct.round()).clamp(5, 95);
    final askFlex = (100 - bidFlex).clamp(5, 95);

    Color flowColor = Colors.amberAccent;
    if (flow.flowBias.contains('BUY')) {
      flowColor = const Color(0xFF00E676);
    } else if (flow.flowBias.contains('SELL')) {
      flowColor = const Color(0xFFFF5252);
    }

    final deltaPositive = flow.netDeltaUsdt >= 0;

    return InfoExplainBox(
      title: 'قسم عمق السيولة وتدفق الأوامر (Order Book & Volume Delta)',
      benefit: 'يكشف ميزان القوى اللحظي بين طلبات الشراء (Bids) وعروض البيع (Asks) وجدران السيولة.',
      howToUse: 'تفوق شريط الشراء الأخضر مع صافي دلتا موجب يؤكد وجود سيولة حقيقية تدفع السعر للصعود.',
      accentColor: Colors.cyanAccent,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1F2E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.waterfall_chart,
                  color: Colors.cyanAccent,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'عمق السيولة وتدفق الأوامر (Order Book & Volume Delta)',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: flowColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: flowColor.withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    flow.flowLabelAr,
                    style: TextStyle(
                      color: flowColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'طلبات الشراء (Bids): ${flow.bidSharePct.toStringAsFixed(1)}% (${formatCompactUsdt(flow.bidUsdt)})',
                  style: const TextStyle(
                    color: Color(0xFF00E676),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                Text(
                  'عروض البيع (Asks): ${flow.askSharePct.toStringAsFixed(1)}% (${formatCompactUsdt(flow.askUsdt)})',
                  style: const TextStyle(
                    color: Color(0xFFFF5252),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 10,
                child: Row(
                  children: [
                    Expanded(
                      flex: bidFlex,
                      child: Container(color: const Color(0xFF00C853)),
                    ),
                    Expanded(
                      flex: askFlex,
                      child: Container(color: const Color(0xFFFF5252)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                InfoExplainBox(
                  title: 'نسبة Bid/Ask',
                  benefit:
                      'نسبة سيولة المشترين إلى البائعين في أول 20 مستوى سعري.',
                  howToUse: 'أكبر من 1.2x يعني تفوق طلبات الشراء، وأقل من 0.8x يعني ضغطاً بيعياً.',
                  accentColor: flow.bidAskRatio >= 1.0
                      ? Colors.greenAccent
                      : Colors.redAccent,
                  child: buildInspectionMetricBadge(
                    'نسبة Bid/Ask',
                    '${flow.bidAskRatio.toStringAsFixed(2)}x',
                    flow.bidAskRatio >= 1.0
                        ? Colors.greenAccent
                        : Colors.redAccent,
                  ),
                ),
                InfoExplainBox(
                  title: 'صافي دلتا الحجم (Volume Delta)',
                  benefit: 'الفرق الصافي بين سيولة الشراء وسيولة البيع خلال آخر 15 شمعة.',
                  howToUse: 'القيمة الموجبة باللون الأخضر تؤكد تجميع السيولة.',
                  accentColor: deltaPositive
                      ? Colors.greenAccent
                      : Colors.redAccent,
                  child: buildInspectionMetricBadge(
                    'صافي دلتا الحجم (15 شمعة)',
                    '${formatCompactUsdt(flow.netDeltaUsdt)} (${flow.volumeDeltaPct.toStringAsFixed(1)}%)',
                    deltaPositive ? Colors.greenAccent : Colors.redAccent,
                  ),
                ),
                InfoExplainBox(
                  title: 'السبريد (Spread)',
                  benefit: 'الفارق السعري بين أعلى طلب شراء وأقل عرض بيع.',
                  howToUse:
                      'كلما كان أقل من 0.05% دلّ على سيولة عالية وتنفيذ سلس.',
                  accentColor: Colors.white70,
                  child: buildInspectionMetricBadge(
                    'السبريد (Spread)',
                    '${flow.spreadPct.toStringAsFixed(4)}%',
                    Colors.white70,
                  ),
                ),
                if (flow.bidWallPrice > 0)
                  InfoExplainBox(
                    title: 'أقوى جدار شراء (Bid Wall)',
                    benefit: 'أكبر تكتل أوامر شراء معلقة يعمل كحاجز دعم يمنع هبوط السعر.',
                    howToUse: 'يمكن وضع وقف الخسارة SL أسفل هذا المستوى بقليل.',
                    accentColor: const Color(0xFF00E676),
                    child: buildInspectionMetricBadge(
                      'أقوى جدار شراء',
                      '${formatCryptoPrice(flow.bidWallPrice)} (${formatCompactUsdt(flow.bidWallUsdt)})',
                      const Color(0xFF00E676),
                    ),
                  ),
                if (flow.askWallPrice > 0)
                  InfoExplainBox(
                    title: 'أقوى جدار بيع (Ask Wall)',
                    benefit: 'أكبر تكتل أوامر بيع معلقة يعمل كمقاومة قد تعيق الصعود مؤقتاً.',
                    howToUse: 'يفضل جني الأرباح TP1 قبل الوصول إلى هذا السعر.',
                    accentColor: const Color(0xFFFF5252),
                    child: buildInspectionMetricBadge(
                      'أقوى جدار بيع',
                      '${formatCryptoPrice(flow.askWallPrice)} (${formatCompactUsdt(flow.askWallUsdt)})',
                      const Color(0xFFFF5252),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class InspectionExpertFiltersCard extends StatelessWidget {
  final CoinInspectionReport report;

  const InspectionExpertFiltersCard({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final filters = report.expertFilters;
    final bool blocked = filters['anti_top_blocked'] == true;
    final List<dynamic> reasons = filters['anti_top_reasons'] is List
        ? filters['anti_top_reasons']
        : [];
    final bool bottomDetected = filters['bottom_detected'] == true;
    final List<dynamic> bottomReasons = filters['bottom_reasons'] is List
        ? filters['bottom_reasons']
        : [];
    final String regimeAr = (filters['market_regime_ar'] ?? 'غير محدد')
        .toString();
    final bool hasDiv = filters['bearish_divergence'] == true;
    final bool hasBullDiv = filters['bullish_divergence'] == true;

    return InfoExplainBox(
      title: 'قسم فلاتر الخبراء وحماية القمم والقيعان',
      benefit: 'يقيّم بيئة السوق ويكشف الانحرافات السعرية ومناطق القمم والقيعان قبل اتخاذ القرار.',
      howToUse: 'تأكد من أن مسار الدخول آمن أو أن السعر يرتد من قاع موثق قبل فتح الصفقة.',
      accentColor: Colors.orangeAccent,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1F2E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'فلاتر الخبراء وحماية القمم والقيعان (Quant Filters)',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  'بيئة السوق: ',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
                Text(
                  regimeAr,
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Text(
                  'انحراف RSI: ',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
                Text(
                  hasDiv
                      ? 'سلبي (تحذير قمة)'
                      : (hasBullDiv ? 'إيجابي (دعم قاع)' : 'سليم (متوازن)'),
                  style: TextStyle(
                    color: hasDiv
                        ? Colors.redAccent
                        : (hasBullDiv
                              ? const Color(0xFF00E5FF)
                              : Colors.greenAccent),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: blocked
                    ? Colors.red.withValues(alpha: 0.14)
                    : (bottomDetected
                          ? const Color(0xFF00E5FF).withValues(alpha: 0.12)
                          : Colors.green.withValues(alpha: 0.12)),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: blocked
                      ? Colors.redAccent
                      : (bottomDetected
                            ? const Color(0xFF00E5FF)
                            : Colors.greenAccent),
                ),
              ),
              child: blocked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '✕ حظر الدخول عند القمة نشط:',
                          style: TextStyle(
                            color: Colors.redAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ...reasons.map(
                          (reason) => Text(
                            '• $reason',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    )
                  : (bottomDetected
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '◆ تم رصد منطقة قاع ارتدادي (Bottom):',
                                style: TextStyle(
                                  color: Color(0xFF00E5FF),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              ...bottomReasons.map(
                                (reason) => Text(
                                  '• $reason',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : const Text(
                            'مسار الدخول آمن — لا توجد إشارات تشبع أو قمة سعرية',
                            style: TextStyle(
                              color: Colors.greenAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          )),
            ),
          ],
        ),
      ),
    );
  }
}

class InspectionIndicatorsCard extends StatelessWidget {
  final CoinInspectionReport report;

  const InspectionIndicatorsCard({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final ind = report.indicators;
    final bt = report.backtest;

    return InfoExplainBox(
      title: 'قسم المؤشرات الفنية والاختبار التاريخي السريع',
      benefit: 'يعرض القيم الرقمية الدقيقة للمؤشرات ونتائج محاكاة الاستراتيجية على آخر 160 شمعة.',
      howToUse: 'إذا كانت نسبة النجاح فوق 55% وصافي العائد موجباً فهذا يعزز موثوقية الإشارات على هذا الفريم.',
      accentColor: Colors.purpleAccent,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1F2E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'المؤشرات الفنية والاختبار التاريخي السريع',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                InfoExplainBox(
                  title: 'مؤشر RSI (14)',
                  benefit: 'يقيس تشبع الشراء والبيع على آخر 14 شمعة.',
                  howToUse:
                      'أقل من 35 منطقة قاع، وأعلى من 72 منطقة تشبع شرائي.',
                  accentColor: Colors.cyanAccent,
                  child: buildInspectionMetricBadge(
                    'RSI (14)',
                    '${ind['rsi'] ?? 50}',
                    Colors.cyanAccent,
                  ),
                ),
                InfoExplainBox(
                  title: 'المتوسط المتحرك EMA 20',
                  benefit: 'متوسط إغلاق آخر 20 شمعة بوزن أعلى للشموع الحديثة.',
                  howToUse: 'يعمل كخط دعم أول في الاتجاه الصاعد.',
                  accentColor: Colors.amberAccent,
                  child: buildInspectionMetricBadge(
                    'EMA 20',
                    formatCryptoPrice((ind['ema20'] ?? 0).toDouble()),
                    Colors.amberAccent,
                  ),
                ),
                InfoExplainBox(
                  title: 'المتوسط المتحرك EMA 50',
                  benefit: 'متوسط إغلاق آخر 50 شمعة لتحديد الاتجاه العام.',
                  howToUse: 'الصعود فوقه يؤكد قوة الاتجاه.',
                  accentColor: Colors.purpleAccent,
                  child: buildInspectionMetricBadge(
                    'EMA 50',
                    formatCryptoPrice((ind['ema50'] ?? 0).toDouble()),
                    Colors.purpleAccent,
                  ),
                ),
                InfoExplainBox(
                  title: 'نسبة حجم التداول (Volume Ratio)',
                  benefit: 'تقارن سيولة الشمعة الحالية بمتوسط آخر 20 شمعة.',
                  howToUse: 'أكبر من 1.2x يعني دخول سيولة نشطة تدعم الحركة.',
                  accentColor: Colors.white,
                  child: buildInspectionMetricBadge(
                    'نسبة الحجم',
                    '${ind['vol_ratio'] ?? 1.0}x',
                    Colors.white,
                  ),
                ),
                InfoExplainBox(
                  title: 'نتائج المحاكاة التاريخية (Backtest)',
                  benefit: 'تختبر أداء النموذج والفلاتر على الشموع السابقة لنفس العملة.',
                  howToUse: 'تساعدك في تقييم مدى ملاءمة العملة والفريم الحالي للاستراتيجية.',
                  accentColor: bt.netPnlPct >= 0
                      ? Colors.greenAccent
                      : Colors.redAccent,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      buildInspectionMetricBadge(
                        'صفقات المحاكاة',
                        '${bt.totalTrades}',
                        Colors.white70,
                      ),
                      const SizedBox(width: 8),
                      buildInspectionMetricBadge(
                        'نسبة النجاح',
                        '${bt.winRate.toStringAsFixed(1)}%',
                        bt.winRate >= 55 ? Colors.greenAccent : Colors.amber,
                      ),
                      const SizedBox(width: 8),
                      buildInspectionMetricBadge(
                        'صافي العائد',
                        '${bt.netPnlPct >= 0 ? '+' : ''}${bt.netPnlPct.toStringAsFixed(2)}%',
                        bt.netPnlPct >= 0
                            ? Colors.greenAccent
                            : Colors.redAccent,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
