import 'package:flutter/material.dart';

import '../models/spot_signal.dart';
import 'info_explain_box.dart';

class SignalsTabView extends StatelessWidget {
  final List<SpotSignal> signals;
  final String emptyText;
  final void Function(SpotSignal signal) onBuyPressed;

  const SignalsTabView({
    super.key,
    required this.signals,
    required this.emptyText,
    required this.onBuyPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (signals.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: InfoExplainBox(
            title: 'قائمة الفرص والإشارات (Signals List)',
            benefit: 'تعرض هنا جميع العملات التي اجتازت فلاتر التحليل الفني والذكاء الاصطناعي بنجاح.',
            howToUse: 'اضغط على زر (بدء فحص السوق) بالأعلى؛ وإذا كانت القائمة فارغة فهذا يعني أن النظام يحميك من الدخول في سوق غير مستقر.',
            accentColor: Colors.amberAccent,
            child: Container(
              width: 460,
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.all(36),
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 19, 32, 49),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color.fromARGB(255, 43, 65, 85),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.cyanAccent.withValues(alpha: .08),
                    ),
                    child: const Icon(
                      Icons.radar,
                      size: 42,
                      color: Color.fromARGB(255, 67, 211, 218),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'رادار الفرص',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    emptyText,
                    style: const TextStyle(
                      color: Color.fromARGB(255, 157, 177, 195),
                      fontSize: 14,
                      height: 1.8,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: signals.length,
      itemBuilder: (context, index) {
        final sig = signals[index];
        return InfoExplainBox(
          title: 'بطاقة فرصة تداول (${sig.symbol} - ${sig.timeframe})',
          benefit: 'تلخص فرصة شراء مكتملة الشروط مع خطة جاهزة للدخول ووقف الخسارة وجني الأرباح.',
          howToUse: 'راجع نسبة ثقة AI ونسبة العائد إلى المخاطرة، ثم اضغط (شراء فوري) لفتح حاسبة حجم الصفقة.',
          accentColor: const Color(0xFF00E676),
          showHelpIcon: true,
          child: Card(
            color: const Color.fromARGB(255, 19, 32, 49),
            margin: const EdgeInsets.only(bottom: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color.fromARGB(255, 43, 65, 85)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InfoExplainBox(
                        title: 'العملة والإطار الزمني (${sig.symbol})',
                        benefit: 'يحدد زوج التداول والفريم الزمني الذي ظهرت عليه الإشارة.',
                        howToUse: 'تأكد من أن الفريم يناسب أسلوب تداولك (1h و 4h أكثر استقراراً للمبتدئين).',
                        accentColor: const Color(0xFF00E676),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00C853)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${sig.symbol}  •  ${sig.timeframe}',
                            style: const TextStyle(
                              color: Color(0xFF00E676),
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (sig.aiConfidencePct != null)
                        InfoExplainBox(
                          title:
                              'درجة ثقة الذكاء الاصطناعي (${sig.aiConfidencePct!.toStringAsFixed(1)}%)',
                          benefit: 'تقدير نموذج LightGBM لاحتمالية نجاح الصفقة وبلوغ الهدف قبل وقف الخسارة.',
                          howToUse: 'كلما زادت النسبة فوق 60% دلّ ذلك على توافق أقوى مع الأنماط التاريخية الرابحة.',
                          accentColor: Colors.cyanAccent,
                          child: Chip(
                            backgroundColor: const Color(0xFF1F2B42),
                            label: Text(
                              'ثقة AI: ${sig.aiConfidencePct!.toStringAsFixed(1)}%',
                              style: const TextStyle(
                                color: Colors.cyanAccent,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      const Spacer(),
                      InfoExplainBox(
                        title: 'زر الشراء الفوري المحمي (Testnet)',
                        benefit: 'يفتح نافذة تأكيد الشراء المزودة بحاسبة المخاطر وتفعيل الحماية الآلية.',
                        howToUse: 'اضغط لاختيار نسبة المخاطرة المناسبة وتنفيذ الصفقة على حساب التجربة بأمان.',
                        accentColor: const Color(0xFF00C853),
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00C853),
                            foregroundColor: Colors.black,
                          ),
                          onPressed: () => onBuyPressed(sig),
                          icon: const Icon(
                            Icons.shopping_cart_checkout,
                            size: 18,
                          ),
                          label: const Text(
                            'شراء فوري (Testnet)',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 24,
                    runSpacing: 8,
                    children: [
                      InfoExplainBox(
                        title: 'سعر الدخول (Entry Price)',
                        benefit: 'السعر المرجعي لحظة رصد الإشارة.',
                        howToUse: 'إذا ارتفع السعر كثيراً عن هذا الرقم، تجنب ملاحقته وانتظر فرصة أخرى.',
                        accentColor: Colors.white,
                        child: _metricItem(
                          'سعر الدخول',
                          '${sig.entryPrice} USDT',
                          Colors.white,
                        ),
                      ),
                      InfoExplainBox(
                        title: 'وقف الخسارة (Stop Loss)',
                        benefit: 'أقصى حد للخسارة المسموح به إذا انعكس السوق عكس التوقع.',
                        howToUse: 'يغلق مراقب الصفقات الصفقة تلقائياً عند هذا السعر لحماية رأس مالك.',
                        accentColor: Colors.redAccent,
                        child: _metricItem(
                          'وقف الخسارة (SL)',
                          '${sig.stopLoss.toStringAsFixed(4)} (-${sig.riskPct.toStringAsFixed(2)}%)',
                          Colors.redAccent,
                        ),
                      ),
                      InfoExplainBox(
                        title: 'الهدف الأول (Take Profit 1)',
                        benefit: 'نقطة جني الأرباح الأولى المحسوبة بنسبة عائد أعلى من المخاطرة.',
                        howToUse: 'عند بلوغ منتصف الطريق إليه يؤمّن النظام نقطة الدخول، وعند وصوله يجني الربح آلياً.',
                        accentColor: Colors.greenAccent,
                        child: _metricItem(
                          'الهدف الأول (TP1)',
                          '${sig.takeProfit1.toStringAsFixed(4)} (+${sig.rewardPct.toStringAsFixed(2)}%)',
                          Colors.greenAccent,
                        ),
                      ),
                      InfoExplainBox(
                        title: 'الهدف الثاني (Take Profit 2)',
                        benefit:
                            'الهدف الممتد في حال استمرار موجة الصعود القوية.',
                        howToUse: 'يستفيد منه الوقف المتحرك (Trailing Stop) لمضاعفة الربح في الاتجاهات القوية.',
                        accentColor: Colors.tealAccent,
                        child: _metricItem(
                          'الهدف الثاني (TP2)',
                          sig.takeProfit2.toStringAsFixed(4),
                          Colors.tealAccent,
                        ),
                      ),
                      InfoExplainBox(
                        title: 'مؤشر القوة النسبية RSI (14)',
                        benefit: 'يقيس زخم الشراء ويؤكد أن العملة ليست في منطقة تشبع شرائي خطرة.',
                        howToUse:
                            'القيم بين 45 و 68 تعني صعوداً متوازناً وصحياً.',
                        accentColor: Colors.amberAccent,
                        child: _metricItem(
                          'RSI (14)',
                          sig.rsi14.toStringAsFixed(1),
                          Colors.amberAccent,
                        ),
                      ),
                      InfoExplainBox(
                        title: 'نسبة السيولة (Volume Ratio)',
                        benefit: 'تقارن حجم التداول الحالي بمتوسط آخر 20 شمعة.',
                        howToUse: 'أكبر من 1.0x يعني وجود سيولة حقيقية تدعم صعود السعر.',
                        accentColor: Colors.lightBlueAccent,
                        child: _metricItem(
                          'السيولة',
                          '${sig.volumeRatio.toStringAsFixed(2)}x',
                          Colors.lightBlueAccent,
                        ),
                      ),
                    ],
                  ),
                  if (sig.reasons.isNotEmpty) ...[
                    const Divider(
                      color: Color.fromARGB(255, 43, 65, 85),
                      height: 22,
                    ),
                    InfoExplainBox(
                      title: 'أسباب قبول الإشارة (Technical & AI Reasons)',
                      benefit: 'توضح بالتفصيل الشروط الفنية والكمية التي تحققت في هذه العملة.',
                      howToUse: 'اقرأها لتفهم لماذا رشّح النظام هذه العملة وتتعلم قراءة السوق تدريجياً.',
                      accentColor: Colors.amberAccent,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: sig.reasons
                            .map(
                              (r) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF101622),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '• $r',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _metricItem(String label, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}
