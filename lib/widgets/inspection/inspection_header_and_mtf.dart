import 'package:flutter/material.dart';

import '../../models/coin_report.dart';
import '../../quant_theme.dart';
import '../info_explain_box.dart';
import 'inspection_formatters.dart';

class InspectionHeaderSignalCard extends StatelessWidget {
  final CoinInspectionReport report;

  const InspectionHeaderSignalCard({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final r = report;
    Color sigColor = QuantTheme.muted;
    IconData sigIcon = Icons.hourglass_top_rounded;
    String sigLabel = 'انتظار (HOLD)';
    String sigBenefit = 'السوق في حالة ترقب ولم تتوفر شروط دخول مكتملة بعد.';
    String sigHowTo =
        'انتظر ارتفاع ثقة AI فوق العتبة مع دعم إجماع الفريمات MTF.';

    if (r.signal == 'BUY') {
      sigColor = QuantTheme.emerald;
      sigIcon = Icons.trending_up_rounded;
      sigLabel = 'إشارة شراء (BUY)';
      sigBenefit =
          'توافق نموذج الذكاء الاصطناعي مع الاتجاه الصاعد واجتياز فلتر القمم.';
      sigHowTo =
          'يمكن تنفيذ صفقة شراء مع الالتزام بسعر الدخول ووقف الخسارة SL.';
    } else if (r.signal.startsWith('SELL')) {
      sigColor = QuantTheme.crimson;
      sigIcon = Icons.trending_down_rounded;
      sigLabel = 'إشارة خروج (${r.signal})';
      sigBenefit = 'انتهاء موجة الصعود أو تحقق الهدف/وقف الخسارة.';
      sigHowTo = 'أغلق الصفقة المفتوحة لحماية الأرباح أو تقليل الخسائر.';
    } else if (r.signal == 'FILTERED') {
      sigColor = QuantTheme.amber;
      sigIcon = Icons.block_rounded;
      sigLabel = 'محظور عند القمة (FILTERED)';
      sigBenefit =
          'رصد النظام منطقة قمة سعرية أو مقاومة وحمى حسابك من الشراء المتأخر.';
      sigHowTo = 'تجنب الشراء الفوري وانتظر تراجع السعر إلى منطقة دعم أو قاع.';
    } else if (r.signal == 'BOTTOM') {
      sigColor = QuantTheme.cyan;
      sigIcon = Icons.south_east_rounded;
      sigLabel = 'منطقة قاع ارتدادي (BOTTOM)';
      sigBenefit =
          'السعر عند دعم سفلي أو تشبع بيعي/انحراف إيجابي يرجّح الارتداد.';
      sigHowTo =
          'راقب ظهور شمعة خضراء مؤكدة وارتفاع ثقة AI لبدء الشراء التدريجي.';
    }

    final aiPassed = r.aiConfidence >= r.aiThreshold;
    final aiAccent = aiPassed ? QuantTheme.emerald : QuantTheme.cyan;

    return InfoExplainBox(
      title: 'بطاقة القرار والمستويات السعرية (${r.symbol})',
      benefit: 'تلخص القرار اللحظي للنظام مع مستويات الدخول ووقف الخسارة وجني الأرباح المحسوبة بـ ATR.',
      howToUse: 'مرّر الماوس على أي رقم (دخول، SL، TP1، TP2، ثقة AI) لمعرفة دوره في إدارة الصفقة.',
      accentColor: sigColor,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: QuantTheme.glassCardDecoration(
          borderColor: sigColor.withValues(alpha: 0.48),
          glow: r.signal == 'BUY' || r.signal == 'BOTTOM',
          radius: 14,
        ),
        child: Wrap(
          spacing: 14,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          r.symbol,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: QuantTheme.textPrimary,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: QuantTheme.pillBadgeDecoration(
                            QuantTheme.amber,
                            radius: 6,
                          ),
                          child: Text(
                            r.timeframe,
                            textDirection: TextDirection.ltr,
                            style: QuantTheme.tabularNumberStyle(
                              color: QuantTheme.amber,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'السعر المرجعي للتحليل',
                      style: TextStyle(
                        fontSize: 10,
                        color: QuantTheme.textSecondary,
                      ),
                    ),
                    Text(
                      '\$${formatCryptoPrice(r.price)}',
                      textDirection: TextDirection.ltr,
                      style: QuantTheme.tabularNumberStyle(
                        color: QuantTheme.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                InfoExplainBox(
                  title: 'حالة الإشارة: $sigLabel',
                  benefit: sigBenefit,
                  howToUse: sigHowTo,
                  accentColor: sigColor,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 9,
                    ),
                    decoration: QuantTheme.pillBadgeDecoration(
                      sigColor,
                      radius: 10,
                      fillAlpha: 0.14,
                      borderAlpha: 0.55,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(sigIcon, color: sigColor, size: 17),
                        const SizedBox(width: 7),
                        Text(
                          sigLabel,
                          style: TextStyle(
                            color: sigColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                InfoExplainBox(
                  title: 'سعر الدخول المقترح (Entry)',
                  benefit: 'السعر المثالي لفتح الصفقة الفورية بناءً على الإغلاق الحالي.',
                  howToUse: 'قارنه بالسعر اللحظي لتجنب الدخول بفارق سعري كبير.',
                  accentColor: QuantTheme.cyan,
                  child: _priceChip(
                    'دخول',
                    r.entryPrice,
                    QuantTheme.cyan,
                    Icons.login_rounded,
                  ),
                ),
                InfoExplainBox(
                  title: 'وقف الخسارة الذكي (Stop Loss)',
                  benefit: 'يحمي رأس مالك من الهبوط المفاجئ ويُحسب ديناميكياً بمعامل التذبذب ATR.',
                  howToUse: 'يُستخدم لحساب حجم الصفقة تلقائياً، ويرفعه مراقب الصفقات إلى Break-Even عند الربح.',
                  accentColor: QuantTheme.crimson,
                  child: _priceChip(
                    'وقف خسارة SL',
                    r.stopLoss,
                    QuantTheme.crimson,
                    Icons.shield_outlined,
                  ),
                ),
                InfoExplainBox(
                  title: 'الهدف الأول (Take Profit 1)',
                  benefit:
                      'هدف جني الأرباح الأساسي بنسبة عائد إلى مخاطرة مدروسة.',
                  howToUse: 'عند بلوغ منتصف المسافة إليه يؤمّن النظام نقطة الدخول، وعند لمسه يبيع تلقائياً.',
                  accentColor: QuantTheme.emerald,
                  child: _priceChip(
                    'هدف TP1',
                    r.takeProfit1,
                    QuantTheme.emerald,
                    Icons.flag_rounded,
                  ),
                ),
                InfoExplainBox(
                  title: 'الهدف الثاني الممتد (Take Profit 2)',
                  benefit: 'هدف استثماري للموجات الصاعدة القوية المدعومة بإجماع الفريمات.',
                  howToUse: 'مناسب في حال تفعيل الوقف المتحرك Trailing Stop لملاحقة الصعود.',
                  accentColor: QuantTheme.violet,
                  child: _priceChip(
                    'هدف TP2',
                    r.takeProfit2,
                    QuantTheme.violet,
                    Icons.rocket_launch_rounded,
                  ),
                ),
                InfoExplainBox(
                  title: 'ثقة الذكاء الاصطناعي مقابل العتبة',
                  benefit: 'تقارن درجة ثقة النموذج الحالية بالحد الأدنى المطلوب لاعتماد الصفقة.',
                  howToUse: 'إشارات الشراء المعتمدة تكون فيها ثقة AI مساوية أو أعلى من العتبة.',
                  accentColor: aiAccent,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: QuantTheme.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: aiAccent.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.psychology_rounded,
                              size: 14,
                              color: aiAccent,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'ثقة AI: ${r.aiConfidence.toStringAsFixed(1)}%',
                              style: QuantTheme.tabularNumberStyle(
                                color: aiAccent,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'العتبة: ${r.aiThreshold.toStringAsFixed(1)}%',
                          style: QuantTheme.tabularNumberStyle(
                            color: QuantTheme.muted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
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

  Widget _priceChip(String label, double price, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: QuantTheme.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            formatCryptoPrice(price),
            textDirection: TextDirection.ltr,
            style: QuantTheme.tabularNumberStyle(
              color: QuantTheme.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

class InspectionMtfConsensusBar extends StatelessWidget {
  final MtfConsensusData mtf;

  const InspectionMtfConsensusBar({super.key, required this.mtf});

  @override
  Widget build(BuildContext context) {
    Color barColor = QuantTheme.amber;
    if (mtf.consensusPct >= 65) {
      barColor = QuantTheme.emerald;
    } else if (mtf.consensusPct <= 38) {
      barColor = QuantTheme.crimson;
    }

    const orderedTfs = ['1m', '15m', '1h', '4h'];

    return InfoExplainBox(
      title: 'مؤشر إجماع الفريمات المتعددة (Multi-Timeframe Consensus)',
      benefit: 'يحلل اتجاه وزخم العملة عبر 4 أطر زمنية معاً (1m, 15m, 1h, 4h) لتقليل الدخول عكس الاتجاه العام.',
      howToUse: 'إذا كانت النسبة فوق 60% فالاتجاه العام داعم للشراء؛ وإذا كانت تحت 38% فالسوق هابط ويفضل التريث.',
      accentColor: barColor,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: QuantTheme.glassCardDecoration(
          borderColor: barColor.withValues(alpha: 0.42),
          radius: 13,
        ),
        child: Wrap(
          spacing: 14,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: barColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(Icons.layers_rounded, color: barColor, size: 19),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'إجماع الفريمات (MTF): ',
                          style: TextStyle(
                            color: QuantTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                        ),
                        Text(
                          '${mtf.consensusPct.toStringAsFixed(1)}%',
                          style: QuantTheme.tabularNumberStyle(
                            color: barColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      mtf.summaryAr,
                      style: const TextStyle(
                        color: QuantTheme.muted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                SizedBox(
                  width: 115,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (mtf.consensusPct / 100.0).clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: QuantTheme.background,
                      valueColor: AlwaysStoppedAnimation<Color>(barColor),
                    ),
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: orderedTfs.map((tf) {
                final item = mtf.frames[tf];
                final bias = item?.bias ?? 'NEUTRAL';
                final rsiVal = item?.rsi ?? 50.0;

                Color tfColor = QuantTheme.amber;
                IconData icon = Icons.remove_rounded;
                String biasText = 'محايد';
                if (bias == 'BULLISH') {
                  tfColor = QuantTheme.emerald;
                  icon = Icons.arrow_upward_rounded;
                  biasText = 'صاعد';
                } else if (bias == 'BEARISH') {
                  tfColor = QuantTheme.crimson;
                  icon = Icons.arrow_downward_rounded;
                  biasText = 'هابط';
                }

                return InfoExplainBox(
                  title: 'حالة فريم $tf ($biasText)',
                  benefit: 'يعرض اتجاه السعر وقيمة RSI على الإطار الزمني $tf.',
                  howToUse: 'توافق سهم الصعود الأخضر في 1h و 4h مع 15m يعطي أعلى موثوقية.',
                  accentColor: tfColor,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: tfColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: tfColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tf,
                          textDirection: TextDirection.ltr,
                          style: QuantTheme.tabularNumberStyle(
                            color: QuantTheme.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(icon, color: tfColor, size: 14),
                        const SizedBox(width: 5),
                        Text(
                          'RSI ${rsiVal.toStringAsFixed(0)}',
                          textDirection: TextDirection.ltr,
                          style: QuantTheme.tabularNumberStyle(
                            color: tfColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
