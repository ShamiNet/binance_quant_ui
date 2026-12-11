import 'package:flutter/material.dart';

import '../models/spot_signal.dart';
import '../quant_theme.dart';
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
          padding: const EdgeInsets.all(24),
          child: InfoExplainBox(
            title: 'قائمة الفرص والإشارات (Signals List)',
            benefit:
                'تعرض هنا جميع العملات التي اجتازت فلاتر التحليل الفني والذكاء الاصطناعي بنجاح.',
            howToUse:
                'اضغط على زر (بدء فحص السوق) بالأعلى؛ وإذا كانت القائمة فارغة فهذا يعني أن النظام يحميك من الدخول في سوق غير مستقر.',
            accentColor: QuantTheme.amber,
            child: Container(
              width: 470,
              padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 38),
              decoration: QuantTheme.glassCardDecoration(radius: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: QuantTheme.cyan.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            QuantTheme.cyan.withValues(alpha: 0.22),
                            QuantTheme.cyan.withValues(alpha: 0.04),
                          ],
                        ),
                        border: Border.all(
                          color: QuantTheme.cyan.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Icon(
                        Icons.radar_rounded,
                        size: 40,
                        color: QuantTheme.cyan,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'رادار الفرص الذكي',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: QuantTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    emptyText,
                    style: const TextStyle(
                      color: QuantTheme.muted,
                      fontSize: 13.5,
                      height: 1.75,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: QuantTheme.pillBadgeDecoration(
                      QuantTheme.cyan,
                      fillAlpha: 0.08,
                      borderAlpha: 0.28,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          size: 14,
                          color: QuantTheme.cyan,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'تصفية آلية للقمم والسيولة الضعيفة',
                          style: TextStyle(
                            color: QuantTheme.cyan,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      itemCount: signals.length,
      itemBuilder: (context, index) {
        final sig = signals[index];
        final rrRatio = sig.riskPct > 0 ? (sig.rewardPct / sig.riskPct) : 0.0;
        final aiPct = sig.aiConfidencePct;
        final aiColor = aiPct == null
            ? QuantTheme.cyan
            : aiPct >= 65
                ? QuantTheme.emerald
                : aiPct >= 50
                    ? QuantTheme.cyan
                    : QuantTheme.amber;

        return InfoExplainBox(
          title: 'بطاقة فرصة تداول (${sig.symbol} - ${sig.timeframe})',
          benefit:
              'تلخص فرصة شراء مكتملة الشروط مع خطة جاهزة للدخول ووقف الخسارة وجني الأرباح.',
          howToUse:
              'راجع نسبة ثقة AI ونسبة العائد إلى المخاطرة، ثم اضغط (شراء فوري) لفتح حاسبة حجم الصفقة.',
          accentColor: QuantTheme.emerald,
          showHelpIcon: true,
          child: Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: QuantTheme.glassCardDecoration(
              borderColor: QuantTheme.emerald.withValues(alpha: 0.35),
              radius: 15,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            InfoExplainBox(
                              title: 'العملة والإطار الزمني (${sig.symbol})',
                              benefit:
                                  'يحدد زوج التداول والفريم الزمني الذي ظهرت عليه الإشارة.',
                              howToUse:
                                  'تأكد من أن الفريم يناسب أسلوب تداولك (1h و 4h أكثر استقراراً للمبتدئين).',
                              accentColor: QuantTheme.emerald,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: QuantTheme.pillBadgeDecoration(
                                  QuantTheme.emerald,
                                  radius: 10,
                                  fillAlpha: 0.14,
                                  borderAlpha: 0.45,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.trending_up_rounded,
                                      size: 17,
                                      color: QuantTheme.emerald,
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      sig.symbol,
                                      style: const TextStyle(
                                        color: QuantTheme.textPrimary,
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: QuantTheme.background,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        sig.timeframe,
                                        style: QuantTheme.tabularNumberStyle(
                                          color: QuantTheme.emerald,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (aiPct != null)
                              InfoExplainBox(
                                title:
                                    'درجة ثقة الذكاء الاصطناعي (${aiPct.toStringAsFixed(1)}%)',
                                benefit:
                                    'تقدير نموذج LightGBM لاحتمالية نجاح الصفقة وبلوغ الهدف قبل وقف الخسارة.',
                                howToUse:
                                    'كلما زادت النسبة فوق 60% دلّ ذلك على توافق أقوى مع الأنماط التاريخية الرابحة.',
                                accentColor: aiColor,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: QuantTheme.pillBadgeDecoration(
                                    aiColor,
                                    radius: 10,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.psychology_rounded,
                                        size: 15,
                                        color: aiColor,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        'ثقة AI: ${aiPct.toStringAsFixed(1)}%',
                                        style: QuantTheme.tabularNumberStyle(
                                          color: aiColor,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            if (rrRatio > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: QuantTheme.pillBadgeDecoration(
                                  QuantTheme.amber,
                                  radius: 10,
                                  fillAlpha: 0.1,
                                  borderAlpha: 0.35,
                                ),
                                child: Text(
                                  'R:R 1:${rrRatio.toStringAsFixed(2)}',
                                  textDirection: TextDirection.ltr,
                                  style: QuantTheme.tabularNumberStyle(
                                    color: QuantTheme.amber,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            if (sig.candleTime.isNotEmpty)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.access_time_rounded,
                                    size: 13.5,
                                    color: QuantTheme.muted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    sig.candleTime,
                                    textDirection: TextDirection.ltr,
                                    style: QuantTheme.tabularNumberStyle(
                                      color: QuantTheme.muted,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      InfoExplainBox(
                        title: 'زر الشراء الفوري المحمي (Testnet)',
                        benefit:
                            'يفتح نافذة تأكيد الشراء المزودة بحاسبة المخاطر وتفعيل الحماية الآلية.',
                        howToUse:
                            'اضغط لاختيار نسبة المخاطرة المناسبة وتنفيذ الصفقة على حساب التجربة بأمان.',
                        accentColor: QuantTheme.emerald,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    QuantTheme.emerald.withValues(alpha: 0.22),
                                blurRadius: 12,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: QuantTheme.emerald,
                              foregroundColor: QuantTheme.background,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 13,
                              ),
                            ),
                            onPressed: () => onBuyPressed(sig),
                            icon: const Icon(
                              Icons.shopping_cart_checkout_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'شراء فوري (Testnet)',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      InfoExplainBox(
                        title: 'سعر الدخول (Entry Price)',
                        benefit: 'السعر المرجعي لحظة رصد الإشارة.',
                        howToUse:
                            'إذا ارتفع السعر كثيراً عن هذا الرقم، تجنب ملاحقته وانتظر فرصة أخرى.',
                        accentColor: QuantTheme.textPrimary,
                        child: _metricTile(
                          label: 'سعر الدخول',
                          value: '${_fmtPrice(sig.entryPrice)} USDT',
                          accent: QuantTheme.textPrimary,
                          icon: Icons.login_rounded,
                        ),
                      ),
                      InfoExplainBox(
                        title: 'وقف الخسارة (Stop Loss)',
                        benefit:
                            'أقصى حد للخسارة المسموح به إذا انعكس السوق عكس التوقع.',
                        howToUse:
                            'يغلق مراقب الصفقات الصفقة تلقائياً عند هذا السعر لحماية رأس مالك.',
                        accentColor: QuantTheme.crimson,
                        child: _metricTile(
                          label: 'وقف الخسارة (SL)',
                          value:
                              '${_fmtPrice(sig.stopLoss)} (-${sig.riskPct.toStringAsFixed(2)}%)',
                          accent: QuantTheme.crimson,
                          icon: Icons.shield_outlined,
                        ),
                      ),
                      InfoExplainBox(
                        title: 'الهدف الأول (Take Profit 1)',
                        benefit:
                            'نقطة جني الأرباح الأولى المحسوبة بنسبة عائد أعلى من المخاطرة.',
                        howToUse:
                            'عند بلوغ منتصف الطريق إليه يؤمّن النظام نقطة الدخول، وعند وصوله يجني الربح آلياً.',
                        accentColor: QuantTheme.emerald,
                        child: _metricTile(
                          label: 'الهدف الأول (TP1)',
                          value:
                              '${_fmtPrice(sig.takeProfit1)} (+${sig.rewardPct.toStringAsFixed(2)}%)',
                          accent: QuantTheme.emerald,
                          icon: Icons.flag_rounded,
                        ),
                      ),
                      InfoExplainBox(
                        title: 'الهدف الثاني (Take Profit 2)',
                        benefit:
                            'الهدف الممتد في حال استمرار موجة الصعود القوية.',
                        howToUse:
                            'يستفيد منه الوقف المتحرك (Trailing Stop) لمضاعفة الربح في الاتجاهات القوية.',
                        accentColor: QuantTheme.cyan,
                        child: _metricTile(
                          label: 'الهدف الثاني (TP2)',
                          value: _fmtPrice(sig.takeProfit2),
                          accent: QuantTheme.cyan,
                          icon: Icons.rocket_launch_rounded,
                        ),
                      ),
                      InfoExplainBox(
                        title: 'مؤشر القوة النسبية RSI (14)',
                        benefit:
                            'يقيس زخم الشراء ويؤكد أن العملة ليست في منطقة تشبع شرائي خطرة.',
                        howToUse:
                            'القيم بين 45 و 68 تعني صعوداً متوازناً وصحياً.',
                        accentColor: QuantTheme.amber,
                        child: _metricTile(
                          label: 'RSI (14)',
                          value: sig.rsi14.toStringAsFixed(1),
                          accent: QuantTheme.amber,
                          icon: Icons.speed_rounded,
                        ),
                      ),
                      InfoExplainBox(
                        title: 'نسبة السيولة (Volume Ratio)',
                        benefit:
                            'تقارن حجم التداول الحالي بمتوسط آخر 20 شمعة.',
                        howToUse:
                            'أكبر من 1.0x يعني وجود سيولة حقيقية تدعم صعود السعر.',
                        accentColor: QuantTheme.violet,
                        child: _metricTile(
                          label: 'السيولة',
                          value: '${sig.volumeRatio.toStringAsFixed(2)}x',
                          accent: QuantTheme.violet,
                          icon: Icons.bar_chart_rounded,
                        ),
                      ),
                    ],
                  ),
                  if (sig.reasons.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1),
                    ),
                    InfoExplainBox(
                      title: 'أسباب قبول الإشارة (Technical & AI Reasons)',
                      benefit:
                          'توضح بالتفصيل الشروط الفنية والكمية التي تحققت في هذه العملة.',
                      howToUse:
                          'اقرأها لتفهم لماذا رشّح النظام هذه العملة وتتعلم قراءة السوق تدريجياً.',
                      accentColor: QuantTheme.amber,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 7,
                        children: sig.reasons
                            .map(
                              (r) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: QuantTheme.background,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: QuantTheme.line),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        color: QuantTheme.amber,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Flexible(
                                      child: Text(
                                        r,
                                        style: const TextStyle(
                                          color: QuantTheme.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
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

  Widget _metricTile({
    required String label,
    required String value,
    required Color accent,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: QuantTheme.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: QuantTheme.muted),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  color: QuantTheme.muted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: QuantTheme.tabularNumberStyle(
              color: accent,
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }

  String _fmtPrice(double p) {
    if (p >= 1000) return p.toStringAsFixed(2);
    if (p >= 1) return p.toStringAsFixed(4);
    if (p >= 0.01) return p.toStringAsFixed(5);
    return p.toStringAsFixed(7);
  }
}