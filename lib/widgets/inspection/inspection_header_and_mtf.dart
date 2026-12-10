import 'package:flutter/material.dart';

import '../../models/coin_report.dart';
import '../info_explain_box.dart';
import 'inspection_formatters.dart';

class InspectionHeaderSignalCard extends StatelessWidget {
  final CoinInspectionReport report;

  const InspectionHeaderSignalCard({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final r = report;
    Color sigColor = Colors.grey;
    String sigLabel = 'انتظار (HOLD)';
    String sigBenefit = 'السوق في حالة ترقب ولم تتوفر شروط دخول مكتملة بعد.';
    String sigHowTo =
        'انتظر ارتفاع ثقة AI فوق العتبة مع دعم إجماع الفريمات MTF.';

    if (r.signal == 'BUY') {
      sigColor = const Color(0xFF00E676);
      sigLabel = 'إشارة شراء (BUY)';
      sigBenefit =
          'توافق نموذج الذكاء الاصطناعي مع الاتجاه الصاعد واجتياز فلتر القمم.';
      sigHowTo =
          'يمكن تنفيذ صفقة شراء مع الالتزام بسعر الدخول ووقف الخسارة SL.';
    } else if (r.signal.startsWith('SELL')) {
      sigColor = const Color(0xFFFF5252);
      sigLabel = 'إشارة خروج (${r.signal})';
      sigBenefit = 'انتهاء موجة الصعود أو تحقق الهدف/وقف الخسارة.';
      sigHowTo = 'أغلق الصفقة المفتوحة لحماية الأرباح أو تقليل الخسائر.';
    } else if (r.signal == 'FILTERED') {
      sigColor = Colors.orangeAccent;
      sigLabel = 'محظور عند القمة (FILTERED)';
      sigBenefit =
          'رصد النظام منطقة قمة سعرية أو مقاومة وحمى حسابك من الشراء المتأخر.';
      sigHowTo = 'تجنب الشراء الفوري وانتظر تراجع السعر إلى منطقة دعم أو قاع.';
    } else if (r.signal == 'BOTTOM') {
      sigColor = const Color(0xFF00E5FF);
      sigLabel = 'منطقة قاع ارتدادي (BOTTOM)';
      sigBenefit =
          'السعر عند دعم سفلي أو تشبع بيعي/انحراف إيجابي يرجّح الارتداد.';
      sigHowTo =
          'راقب ظهور شمعة خضراء مؤكدة وارتفاع ثقة AI لبدء الشراء التدريجي.';
    }

    return InfoExplainBox(
      title: 'بطاقة القرار والمستويات السعرية (${r.symbol})',
      benefit: 'تلخص القرار اللحظي للنظام مع مستويات الدخول ووقف الخسارة وجني الأرباح المحسوبة بـ ATR.',
      howToUse: 'مرّر الماوس على أي رقم (دخول، SL، TP1، TP2، ثقة AI) لمعرفة دوره في إدارة الصفقة.',
      accentColor: sigColor,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1F2E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: sigColor.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      r.symbol,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        r.timeframe,
                        style: const TextStyle(
                          color: Colors.amber,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '\$${formatCryptoPrice(r.price)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 24),
            InfoExplainBox(
              title: 'حالة الإشارة: $sigLabel',
              benefit: sigBenefit,
              howToUse: sigHowTo,
              accentColor: sigColor,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: sigColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: sigColor),
                ),
                child: Text(
                  sigLabel,
                  style: TextStyle(
                    color: sigColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const Spacer(),
            InfoExplainBox(
              title: 'سعر الدخول المقترح (Entry)',
              benefit:
                  'السعر المثالي لفتح الصفقة الفورية بناءً على الإغلاق الحالي.',
              howToUse: 'قارنه بالسعر اللحظي لتجنب الدخول بفارق سعري كبير.',
              accentColor: Colors.blueAccent,
              child: _priceChip('دخول', r.entryPrice, Colors.blueAccent),
            ),
            const SizedBox(width: 8),
            InfoExplainBox(
              title: 'وقف الخسارة الذكي (Stop Loss)',
              benefit: 'يحمي رأس مالك من الهبوط المفاجئ ويُحسب ديناميكياً بمعامل التذبذب ATR.',
              howToUse: 'يُستخدم لحساب حجم الصفقة تلقائياً، ويرفعه مراقب الصفقات إلى Break-Even عند الربح.',
              accentColor: Colors.redAccent,
              child: _priceChip('وقف خسارة SL', r.stopLoss, Colors.redAccent),
            ),
            const SizedBox(width: 8),
            InfoExplainBox(
              title: 'الهدف الأول (Take Profit 1)',
              benefit: 'هدف جني الأرباح الأساسي بنسبة عائد إلى مخاطرة مدروسة.',
              howToUse: 'عند بلوغ منتصف المسافة إليه يؤمّن النظام نقطة الدخول، وعند لمسه يبيع تلقائياً.',
              accentColor: Colors.greenAccent,
              child: _priceChip('هدف TP1', r.takeProfit1, Colors.greenAccent),
            ),
            const SizedBox(width: 8),
            InfoExplainBox(
              title: 'الهدف الثاني الممتد (Take Profit 2)',
              benefit: 'هدف استثماري للموجات الصاعدة القوية المدعومة بإجماع الفريمات.',
              howToUse: 'مناسب في حال تفعيل الوقف المتحرك Trailing Stop لملاحقة الصعود.',
              accentColor: Colors.tealAccent,
              child: _priceChip('هدف TP2', r.takeProfit2, Colors.tealAccent),
            ),
            const SizedBox(width: 14),
            InfoExplainBox(
              title: 'ثقة الذكاء الاصطناعي مقابل العتبة',
              benefit: 'تقارن درجة ثقة النموذج الحالية بالحد الأدنى المطلوب لاعتماد الصفقة.',
              howToUse: 'إشارات الشراء المعتمدة تكون فيها ثقة AI مساوية أو أعلى من العتبة.',
              accentColor: Colors.greenAccent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'ثقة AI: ${r.aiConfidence.toStringAsFixed(1)}%',
                    style: TextStyle(
                      color: r.aiConfidence >= r.aiThreshold
                          ? Colors.greenAccent
                          : Colors.white70,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    'العتبة: ${r.aiThreshold.toStringAsFixed(0)}%',
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _priceChip(String label, double price, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF121622),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(color: color, fontSize: 11)),
          const SizedBox(height: 2),
          Text(
            formatCryptoPrice(price),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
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
    Color barColor = Colors.amber;
    if (mtf.consensusPct >= 65) {
      barColor = const Color(0xFF00E676);
    } else if (mtf.consensusPct <= 38) {
      barColor = const Color(0xFFFF5252);
    }

    const orderedTfs = ['1m', '15m', '1h', '4h'];

    return InfoExplainBox(
      title: 'مؤشر إجماع الفريمات المتعددة (Multi-Timeframe Consensus)',
      benefit: 'يحلل اتجاه وزخم العملة عبر 4 أطر زمنية معاً (1m, 15m, 1h, 4h) لتقليل الدخول عكس الاتجاه العام.',
      howToUse: 'إذا كانت النسبة فوق 60% فالاتجاه العام داعم للشراء؛ وإذا كانت تحت 38% فالسوق هابط ويفضل التريث.',
      accentColor: barColor,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF181D2B),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: barColor.withValues(alpha: 0.45)),
        ),
        child: Row(
          children: [
            Icon(Icons.layers, color: barColor, size: 20),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'إجماع الفريمات (MTF): ',
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '${mtf.consensusPct.toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: barColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                Text(
                  mtf.summaryAr,
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
            const SizedBox(width: 16),
            SizedBox(
              width: 120,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (mtf.consensusPct / 100.0).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: Colors.white12,
                  valueColor: AlwaysStoppedAnimation<Color>(barColor),
                ),
              ),
            ),
            const Spacer(),
            Wrap(
              spacing: 8,
              children: orderedTfs.map((tf) {
                final item = mtf.frames[tf];
                final bias = item?.bias ?? 'NEUTRAL';
                final rsiVal = item?.rsi ?? 50.0;

                Color tfColor = Colors.amber;
                IconData icon = Icons.remove;
                String biasText = 'محايد';
                if (bias == 'BULLISH') {
                  tfColor = const Color(0xFF00E676);
                  icon = Icons.arrow_upward;
                  biasText = 'صاعد';
                } else if (bias == 'BEARISH') {
                  tfColor = const Color(0xFFFF5252);
                  icon = Icons.arrow_downward;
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
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: tfColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: tfColor.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tf,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(icon, color: tfColor, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          'RSI ${rsiVal.toStringAsFixed(0)}',
                          style: TextStyle(color: tfColor, fontSize: 11),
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
