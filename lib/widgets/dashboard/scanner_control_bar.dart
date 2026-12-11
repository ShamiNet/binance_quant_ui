import 'package:flutter/material.dart';

import '../../quant_theme.dart';
import '../info_explain_box.dart';

class ScannerControlBar extends StatelessWidget {
  final String selectedTimeframe;
  final List<String> timeframes;
  final int topCoins;
  final bool useAutoThreshold;
  final double minAiConfidence;
  final bool notifyTelegram;
  final bool isScanning;
  final bool isServerOnline;
  final Future<void> Function(String newTimeframe) onTimeframeChanged;
  final ValueChanged<int> onTopCoinsChanged;
  final Future<void> Function(bool enabled) onAutoThresholdChanged;
  final ValueChanged<double> onMinConfidenceChanged;
  final ValueChanged<bool> onNotifyTelegramChanged;
  final VoidCallback onStartScanPressed;

  const ScannerControlBar({
    super.key,
    required this.selectedTimeframe,
    required this.timeframes,
    required this.topCoins,
    required this.useAutoThreshold,
    required this.minAiConfidence,
    required this.notifyTelegram,
    required this.isScanning,
    required this.isServerOnline,
    required this.onTimeframeChanged,
    required this.onTopCoinsChanged,
    required this.onAutoThresholdChanged,
    required this.onMinConfidenceChanged,
    required this.onNotifyTelegramChanged,
    required this.onStartScanPressed,
  });

  @override
  Widget build(BuildContext context) {
    return InfoExplainBox(
      title: 'لوحة تحكم الماسح الفوري المباشر (Market Scanner)',
      benefit:
          'تفحص عشرات العملات الأعلى سيولة في بايننس دفعة واحدة وتستبعد القمم والعملات ذات الضغط البيعي.',
      howToUse:
          'اختر الفريم الزمني وعدد العملات ثم اضغط (بدء فحص السوق) للحصول على أفضل الفرص الجاهزة.',
      accentColor: QuantTheme.amber,
      showHelpIcon: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: QuantTheme.glassCardDecoration(radius: 14),
        child: Wrap(
          spacing: 14,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            InfoExplainBox(
              title: 'الفريم الزمني للفحص (Timeframe)',
              benefit: 'يحدد مدة كل شمعة يابانية أثناء فحص السوق.',
              howToUse:
                  'للمبتدئين: فريم 1h أو 4h يعطي إشارات أكثر هدوءاً وموثوقية من الفريمات السريعة.',
              accentColor: QuantTheme.amber,
              child: _controlBox(
                icon: Icons.schedule_rounded,
                iconColor: QuantTheme.amber,
                label: 'الفريم:',
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedTimeframe,
                    isDense: true,
                    dropdownColor: QuantTheme.raised,
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: QuantTheme.muted,
                      size: 18,
                    ),
                    style: QuantTheme.tabularNumberStyle(
                      color: QuantTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                    items: timeframes
                        .map(
                          (tf) => DropdownMenuItem(value: tf, child: Text(tf)),
                        )
                        .toList(),
                    onChanged: (val) async {
                      if (val != null) {
                        await onTimeframeChanged(val);
                      }
                    },
                  ),
                ),
              ),
            ),
            InfoExplainBox(
              title: 'نطاق العملات الأعلى سيولة',
              benefit:
                  'يختار أكبر العملات من حيث حجم التداول اليومي لتجنب العملات الضعيفة أو المتلاعب بها.',
              howToUse:
                  '35 عملة هو الخيار المتوازن بين سرعة الفحص وتغطية أهم الفرص في السوق.',
              accentColor: QuantTheme.cyan,
              child: _controlBox(
                icon: Icons.bar_chart_rounded,
                iconColor: QuantTheme.cyan,
                label: 'النطاق:',
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: topCoins,
                    isDense: true,
                    dropdownColor: QuantTheme.raised,
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: QuantTheme.muted,
                      size: 18,
                    ),
                    style: QuantTheme.tabularNumberStyle(
                      color: QuantTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                    items: [15, 25, 35, 50]
                        .map(
                          (n) => DropdownMenuItem(
                            value: n,
                            child: Text('أعلى $n عملة'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) onTopCoinsChanged(val);
                    },
                  ),
                ),
              ),
            ),
            InfoExplainBox(
              title: 'عتبة ثقة الذكاء الاصطناعي (AI Threshold)',
              benefit:
                  'الحد الأدنى لدرجة ثقة نموذج AI المطلوبة لقبول الإشارة وعرضها لك.',
              howToUse:
                  'اترك الخيار التلقائي مفعلاً ليختار النظام العتبة المثلى المحسوبة لكل فريم.',
              accentColor: QuantTheme.emerald,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: QuantTheme.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: useAutoThreshold
                        ? QuantTheme.emerald.withValues(alpha: 0.45)
                        : QuantTheme.line,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () async {
                        await onAutoThresholdChanged(!useAutoThreshold);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              useAutoThreshold
                                  ? Icons.auto_awesome_rounded
                                  : Icons.tune_rounded,
                              size: 16,
                              color: useAutoThreshold
                                  ? QuantTheme.emerald
                                  : QuantTheme.amber,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              useAutoThreshold
                                  ? 'عتبة AI المثلى (تلقائي): ${minAiConfidence.toStringAsFixed(1)}%'
                                  : 'عتبة AI يدوية: ${minAiConfidence.toInt()}%',
                              style: QuantTheme.tabularNumberStyle(
                                color: useAutoThreshold
                                    ? QuantTheme.emerald
                                    : QuantTheme.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!useAutoThreshold) ...[
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 135,
                        height: 24,
                        child: Slider(
                          value: minAiConfidence,
                          min: 30,
                          max: 80,
                          divisions: 10,
                          onChanged: onMinConfidenceChanged,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            InfoExplainBox(
              title: 'إشعارات تيليجرام الفورية',
              benefit:
                  'يرسل تفاصيل أي فرصة شراء مكتشفة إلى بوت تيليجرام الخاص بك فوراً.',
              howToUse:
                  'فعّله لمتابعة الفرص على هاتفك دون الحاجة للبقاء أمام الشاشة.',
              accentColor: QuantTheme.cyan,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => onNotifyTelegramChanged(!notifyTelegram),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: notifyTelegram
                        ? QuantTheme.cyan.withValues(alpha: 0.12)
                        : QuantTheme.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: notifyTelegram
                          ? QuantTheme.cyan.withValues(alpha: 0.5)
                          : QuantTheme.line,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        notifyTelegram
                            ? Icons.send_rounded
                            : Icons.notifications_off_outlined,
                        size: 16,
                        color: notifyTelegram
                            ? QuantTheme.cyan
                            : QuantTheme.muted,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'تنبيه تيليجرام',
                        style: TextStyle(
                          color: notifyTelegram
                              ? QuantTheme.cyan
                              : QuantTheme.muted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            InfoExplainBox(
              title: 'زر بدء فحص السوق',
              benefit:
                  'يشغّل التحليل الفني والذكاء الاصطناعي وفلتر القمم ودفتر الأوامر على السوق الآن.',
              howToUse:
                  'اضغط وانتظر بضع ثوانٍ؛ ستظهر لك فقط العملات التي اجتازت جميع الفلاتر بنجاح.',
              accentColor: QuantTheme.emerald,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: (!isScanning && isServerOnline)
                      ? [
                          BoxShadow(
                            color: QuantTheme.amber.withValues(alpha: 0.25),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: ElevatedButton.icon(
                  onPressed: (isScanning || !isServerOnline)
                      ? null
                      : onStartScanPressed,
                  icon: isScanning
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: QuantTheme.background,
                          ),
                        )
                      : const Icon(Icons.radar_rounded, size: 19),
                  label: Text(
                    isScanning ? 'جاري فحص السوق...' : 'بدء فحص السوق',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _controlBox({
    required IconData icon,
    required Color iconColor,
    required String label,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: QuantTheme.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: QuantTheme.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: QuantTheme.muted,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 8),
          child,
        ],
      ),
    );
  }
}