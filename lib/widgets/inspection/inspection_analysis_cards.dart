import 'package:flutter/material.dart';

import '../../models/coin_report.dart';
import '../../quant_theme.dart';
import '../info_explain_box.dart';
import 'inspection_formatters.dart';

Widget buildInspectionMetricBadge(
  String title,
  String value,
  Color valueColor, {
  IconData? icon,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
    decoration: BoxDecoration(
      color: QuantTheme.background,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: valueColor.withValues(alpha: 0.28)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 12, color: QuantTheme.muted),
              const SizedBox(width: 4),
            ],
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

class InspectionOrderFlowCard extends StatelessWidget {
  final OrderFlowData flow;

  const InspectionOrderFlowCard({super.key, required this.flow});

  @override
  Widget build(BuildContext context) {
    final bidFlex = (flow.bidSharePct.round()).clamp(5, 95);
    final askFlex = (100 - bidFlex).clamp(5, 95);

    Color flowColor = QuantTheme.amber;
    if (flow.flowBias.contains('BUY')) {
      flowColor = QuantTheme.emerald;
    } else if (flow.flowBias.contains('SELL')) {
      flowColor = QuantTheme.crimson;
    }

    final deltaPositive = flow.netDeltaUsdt >= 0;

    return InfoExplainBox(
      title: 'قسم عمق السيولة وتدفق الأوامر (Order Book & Volume Delta)',
      benefit:
          'يكشف ميزان القوى اللحظي بين طلبات الشراء (Bids) وعروض البيع (Asks) وجدران السيولة.',
      howToUse:
          'تفوق شريط الشراء الأخضر مع صافي دلتا موجب يؤكد وجود سيولة حقيقية تدفع السعر للصعود.',
      accentColor: QuantTheme.cyan,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: QuantTheme.glassCardDecoration(radius: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: QuantTheme.cyan.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.waterfall_chart_rounded,
                    color: QuantTheme.cyan,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'عمق السيولة وتدفق الأوامر (Order Book & Volume Delta)',
                    style: TextStyle(
                      color: QuantTheme.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: QuantTheme.pillBadgeDecoration(
                    flowColor,
                    radius: 8,
                    fillAlpha: 0.14,
                    borderAlpha: 0.5,
                  ),
                  child: Text(
                    flow.flowLabelAr,
                    style: TextStyle(
                      color: flowColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'طلبات الشراء (Bids): ${flow.bidSharePct.toStringAsFixed(1)}% (${formatCompactUsdt(flow.bidUsdt)})',
                  style: QuantTheme.tabularNumberStyle(
                    color: QuantTheme.emerald,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                Text(
                  'عروض البيع (Asks): ${flow.askSharePct.toStringAsFixed(1)}% (${formatCompactUsdt(flow.askUsdt)})',
                  style: QuantTheme.tabularNumberStyle(
                    color: QuantTheme.crimson,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: QuantTheme.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: QuantTheme.line),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 10,
                  child: Row(
                    children: [
                      Expanded(
                        flex: bidFlex,
                        child: Container(color: QuantTheme.emerald),
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        flex: askFlex,
                        child: Container(color: QuantTheme.crimson),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                InfoExplainBox(
                  title: 'نسبة Bid/Ask',
                  benefit:
                      'نسبة سيولة المشترين إلى البائعين في أول 20 مستوى سعري.',
                  howToUse:
                      'أكبر من 1.2x يعني تفوق طلبات الشراء، وأقل من 0.8x يعني ضغطاً بيعياً.',
                  accentColor: flow.bidAskRatio >= 1.0
                      ? QuantTheme.emerald
                      : QuantTheme.crimson,
                  child: buildInspectionMetricBadge(
                    'نسبة Bid/Ask',
                    '${flow.bidAskRatio.toStringAsFixed(2)}x',
                    flow.bidAskRatio >= 1.0
                        ? QuantTheme.emerald
                        : QuantTheme.crimson,
                    icon: Icons.balance_rounded,
                  ),
                ),
                InfoExplainBox(
                  title: 'صافي دلتا الحجم (Volume Delta)',
                  benefit:
                      'الفرق الصافي بين سيولة الشراء وسيولة البيع خلال آخر 15 شمعة.',
                  howToUse:
                      'القيمة الموجبة باللون الأخضر تؤكد تجميع السيولة.',
                  accentColor: deltaPositive
                      ? QuantTheme.emerald
                      : QuantTheme.crimson,
                  child: buildInspectionMetricBadge(
                    'صافي دلتا الحجم (15 شمعة)',
                    '${formatCompactUsdt(flow.netDeltaUsdt)} (${flow.volumeDeltaPct.toStringAsFixed(1)}%)',
                    deltaPositive ? QuantTheme.emerald : QuantTheme.crimson,
                    icon: Icons.swap_vert_rounded,
                  ),
                ),
                InfoExplainBox(
                  title: 'السبريد (Spread)',
                  benefit: 'الفارق السعري بين أعلى طلب شراء وأقل عرض بيع.',
                  howToUse:
                      'كلما كان أقل من 0.05% دلّ على سيولة عالية وتنفيذ سلس.',
                  accentColor: QuantTheme.textSecondary,
                  child: buildInspectionMetricBadge(
                    'السبريد (Spread)',
                    '${flow.spreadPct.toStringAsFixed(4)}%',
                    QuantTheme.textSecondary,
                    icon: Icons.compress_rounded,
                  ),
                ),
                if (flow.bidWallPrice > 0)
                  InfoExplainBox(
                    title: 'أقوى جدار شراء (Bid Wall)',
                    benefit:
                        'أكبر تكتل أوامر شراء معلقة يعمل كحاجز دعم يمنع هبوط السعر.',
                    howToUse:
                        'يمكن وضع وقف الخسارة SL أسفل هذا المستوى بقليل.',
                    accentColor: QuantTheme.emerald,
                    child: buildInspectionMetricBadge(
                      'أقوى جدار شراء',
                      '${formatCryptoPrice(flow.bidWallPrice)} (${formatCompactUsdt(flow.bidWallUsdt)})',
                      QuantTheme.emerald,
                      icon: Icons.shield_outlined,
                    ),
                  ),
                if (flow.askWallPrice > 0)
                  InfoExplainBox(
                    title: 'أقوى جدار بيع (Ask Wall)',
                    benefit:
                        'أكبر تكتل أوامر بيع معلقة يعمل كمقاومة قد تعيق الصعود مؤقتاً.',
                    howToUse:
                        'يفضل جني الأرباح TP1 قبل الوصول إلى هذا السعر.',
                    accentColor: QuantTheme.crimson,
                    child: buildInspectionMetricBadge(
                      'أقوى جدار بيع',
                      '${formatCryptoPrice(flow.askWallPrice)} (${formatCompactUsdt(flow.askWallUsdt)})',
                      QuantTheme.crimson,
                      icon: Icons.block_rounded,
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

    final statusColor = blocked
        ? QuantTheme.crimson
        : (bottomDetected ? QuantTheme.cyan : QuantTheme.emerald);

    return InfoExplainBox(
      title: 'قسم فلاتر الخبراء وحماية القمم والقيعان',
      benefit:
          'يقيّم بيئة السوق ويكشف الانحرافات السعرية ومناطق القمم والقيعان قبل اتخاذ القرار.',
      howToUse:
          'تأكد من أن مسار الدخول آمن أو أن السعر يرتد من قاع موثق قبل فتح الصفقة.',
      accentColor: QuantTheme.amber,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: QuantTheme.glassCardDecoration(radius: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: QuantTheme.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.verified_user_outlined,
                    color: QuantTheme.amber,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text(
                    'فلاتر الخبراء وحماية القمم والقيعان (Quant Filters)',
                    style: TextStyle(
                      color: QuantTheme.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: QuantTheme.background,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: QuantTheme.line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'بيئة السوق: ',
                        style: TextStyle(
                          color: QuantTheme.muted,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        regimeAr,
                        style: const TextStyle(
                          color: QuantTheme.amber,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: QuantTheme.background,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: QuantTheme.line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'انحراف RSI: ',
                        style: TextStyle(
                          color: QuantTheme.muted,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        hasDiv
                            ? 'سلبي (تحذير قمة)'
                            : (hasBullDiv
                                  ? 'إيجابي (دعم قاع)'
                                  : 'سليم (متوازن)'),
                        style: TextStyle(
                          color: hasDiv
                              ? QuantTheme.crimson
                              : (hasBullDiv
                                    ? QuantTheme.cyan
                                    : QuantTheme.emerald),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: statusColor.withValues(alpha: 0.55),
                ),
              ),
              child: blocked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '✕ حظر الدخول عند القمة نشط:',
                          style: TextStyle(
                            color: QuantTheme.crimson,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 5),
                        ...reasons.map(
                          (reason) => Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              '• $reason',
                              style: const TextStyle(
                                color: QuantTheme.textSecondary,
                                fontSize: 11.5,
                              ),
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
                                  color: QuantTheme.cyan,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 5),
                              ...bottomReasons.map(
                                (reason) => Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    '• $reason',
                                    style: const TextStyle(
                                      color: QuantTheme.textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : const Row(
                            children: [
                              Icon(
                                Icons.check_circle_outline_rounded,
                                color: QuantTheme.emerald,
                                size: 17,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'مسار الدخول آمن — لا توجد إشارات تشبع أو قمة سعرية',
                                  style: TextStyle(
                                    color: QuantTheme.emerald,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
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
      benefit:
          'يعرض القيم الرقمية الدقيقة للمؤشرات ونتائج محاكاة الاستراتيجية على آخر 160 شمعة.',
      howToUse:
          'إذا كانت نسبة النجاح فوق 55% وصافي العائد موجباً فهذا يعزز موثوقية الإشارات على هذا الفريم.',
      accentColor: QuantTheme.violet,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: QuantTheme.glassCardDecoration(radius: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: QuantTheme.violet.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.analytics_outlined,
                    color: QuantTheme.violet,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text(
                    'المؤشرات الفنية والاختبار التاريخي السريع',
                    style: TextStyle(
                      color: QuantTheme.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: [
                InfoExplainBox(
                  title: 'مؤشر RSI (14)',
                  benefit: 'يقيس تشبع الشراء والبيع على آخر 14 شمعة.',
                  howToUse:
                      'أقل من 35 منطقة قاع، وأعلى من 72 منطقة تشبع شرائي.',
                  accentColor: QuantTheme.cyan,
                  child: buildInspectionMetricBadge(
                    'RSI (14)',
                    '${ind['rsi'] ?? 50}',
                    QuantTheme.cyan,
                    icon: Icons.speed_rounded,
                  ),
                ),
                InfoExplainBox(
                  title: 'المتوسط المتحرك EMA 20',
                  benefit: 'متوسط إغلاق آخر 20 شمعة بوزن أعلى للشموع الحديثة.',
                  howToUse: 'يعمل كخط دعم أول في الاتجاه الصاعد.',
                  accentColor: QuantTheme.amber,
                  child: buildInspectionMetricBadge(
                    'EMA 20',
                    formatCryptoPrice((ind['ema20'] ?? 0).toDouble()),
                    QuantTheme.amber,
                    icon: Icons.show_chart_rounded,
                  ),
                ),
                InfoExplainBox(
                  title: 'المتوسط المتحرك EMA 50',
                  benefit: 'متوسط إغلاق آخر 50 شمعة لتحديد الاتجاه العام.',
                  howToUse: 'الصعود فوقه يؤكد قوة الاتجاه.',
                  accentColor: QuantTheme.violet,
                  child: buildInspectionMetricBadge(
                    'EMA 50',
                    formatCryptoPrice((ind['ema50'] ?? 0).toDouble()),
                    QuantTheme.violet,
                    icon: Icons.timeline_rounded,
                  ),
                ),
                InfoExplainBox(
                  title: 'نسبة حجم التداول (Volume Ratio)',
                  benefit:
                      'تقارن سيولة الشمعة الحالية بمتوسط آخر 20 شمعة.',
                  howToUse: 'أكبر من 1.2x يعني دخول سيولة نشطة تدعم الحركة.',
                  accentColor: QuantTheme.textPrimary,
                  child: buildInspectionMetricBadge(
                    'نسبة الحجم',
                    '${ind['vol_ratio'] ?? 1.0}x',
                    QuantTheme.textPrimary,
                    icon: Icons.bar_chart_rounded,
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 11),
              child: Divider(height: 1),
            ),
            InfoExplainBox(
              title: 'نتائج المحاكاة التاريخية (Backtest)',
              benefit:
                  'تختبر أداء النموذج والفلاتر على الشموع السابقة لنفس العملة.',
              howToUse:
                  'تساعدك في تقييم مدى ملاءمة العملة والفريم الحالي للاستراتيجية.',
              accentColor: bt.netPnlPct >= 0
                  ? QuantTheme.emerald
                  : QuantTheme.crimson,
              child: Wrap(
                spacing: 9,
                runSpacing: 8,
                children: [
                  buildInspectionMetricBadge(
                    'صفقات المحاكاة',
                    '${bt.totalTrades}',
                    QuantTheme.textSecondary,
                    icon: Icons.repeat_rounded,
                  ),
                  buildInspectionMetricBadge(
                    'نسبة النجاح',
                    '${bt.winRate.toStringAsFixed(1)}%',
                    bt.winRate >= 55 ? QuantTheme.emerald : QuantTheme.amber,
                    icon: Icons.check_circle_outline_rounded,
                  ),
                  buildInspectionMetricBadge(
                    'صافي العائد',
                    '${bt.netPnlPct >= 0 ? '+' : ''}${bt.netPnlPct.toStringAsFixed(2)}%',
                    bt.netPnlPct >= 0 ? QuantTheme.emerald : QuantTheme.crimson,
                    icon: Icons.trending_up_rounded,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}