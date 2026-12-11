import 'package:flutter/material.dart';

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
      benefit: 'تفحص عشرات العملات الأعلى سيولة في بايننس دفعة واحدة وتستبعد القمم والعملات ذات الضغط البيعي.',
      howToUse: 'اختر الفريم الزمني وعدد العملات ثم اضغط (بدء فحص السوق) للحصول على أفضل الفرص الجاهزة.',
      accentColor: const Color.fromARGB(255, 243, 192, 91),
      showHelpIcon: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 19, 32, 49),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color.fromARGB(255, 43, 65, 85)),
        ),
        child: Wrap(
          spacing: 20,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            InfoExplainBox(
              title: 'الفريم الزمني للفحص (Timeframe)',
              benefit: 'يحدد مدة كل شمعة يابانية أثناء فحص السوق.',
              howToUse: 'للمبتدئين: فريم 1h أو 4h يعطي إشارات أكثر هدوءاً وموثوقية من الفريمات السريعة.',
              accentColor: Colors.amberAccent,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'الفريم الزمني:',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(width: 8),
                  DropdownButton<String>(
                    value: selectedTimeframe,
                    dropdownColor: const Color.fromARGB(255, 25, 42, 61),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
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
                ],
              ),
            ),
            InfoExplainBox(
              title: 'نطاق العملات الأعلى سيولة',
              benefit: 'يختار أكبر العملات من حيث حجم التداول اليومي لتجنب العملات الضعيفة أو المتلاعب بها.',
              howToUse: '35 عملة هو الخيار المتوازن بين سرعة الفحص وتغطية أهم الفرص في السوق.',
              accentColor: Colors.cyanAccent,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'أعلى العملات سيولة:',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(width: 8),
                  DropdownButton<int>(
                    value: topCoins,
                    dropdownColor: const Color.fromARGB(255, 25, 42, 61),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    items: [15, 25, 35, 50]
                        .map(
                          (n) => DropdownMenuItem(
                            value: n,
                            child: Text('$n عملة'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) onTopCoinsChanged(val);
                    },
                  ),
                ],
              ),
            ),
            InfoExplainBox(
              title: 'عتبة ثقة الذكاء الاصطناعي (AI Threshold)',
              benefit: 'الحد الأدنى لدرجة ثقة نموذج AI المطلوبة لقبول الإشارة وعرضها لك.',
              howToUse: 'اترك الخيار التلقائي مفعلاً ليختار النظام العتبة المثلى المحسوبة لكل فريم.',
              accentColor: Colors.tealAccent,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: useAutoThreshold,
                    activeColor: Colors.tealAccent,
                    checkColor: Colors.black,
                    onChanged: (val) async {
                      await onAutoThresholdChanged(val ?? true);
                    },
                  ),
                  Text(
                    useAutoThreshold
                        ? 'عتبة AI المثلى (تلقائي): ${minAiConfidence.toStringAsFixed(1)}%'
                        : 'الحد الأدنى لثقة AI: ${minAiConfidence.toInt()}%',
                    style: TextStyle(
                      color: useAutoThreshold
                          ? Colors.tealAccent
                          : Colors.white70,
                      fontWeight: useAutoThreshold
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  if (!useAutoThreshold)
                    SizedBox(
                      width: 140,
                      child: Slider(
                        value: minAiConfidence,
                        min: 30,
                        max: 80,
                        divisions: 10,
                        activeColor: const Color.fromARGB(255, 243, 192, 91),
                        onChanged: onMinConfidenceChanged,
                      ),
                    ),
                ],
              ),
            ),
            InfoExplainBox(
              title: 'إشعارات تيليجرام الفورية',
              benefit: 'يرسل تفاصيل أي فرصة شراء مكتشفة إلى بوت تيليجرام الخاص بك فوراً.',
              howToUse: 'فعّله لمتابعة الفرص على هاتفك دون الحاجة للبقاء أمام الشاشة.',
              accentColor: Colors.lightBlueAccent,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: notifyTelegram,
                    activeColor: const Color.fromARGB(255, 243, 192, 91),
                    onChanged: (val) => onNotifyTelegramChanged(val ?? true),
                  ),
                  const Text(
                    'إرسال لتيليجرام',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            InfoExplainBox(
              title: 'زر بدء فحص السوق',
              benefit: 'يشغّل التحليل الفني والذكاء الاصطناعي وفلتر القمم ودفتر الأوامر على السوق الآن.',
              howToUse: 'اضغط وانتظر بضع ثوانٍ؛ ستظهر لك فقط العملات التي اجتازت جميع الفلاتر بنجاح.',
              accentColor: const Color(0xFF00E676),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 243, 192, 91),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: (isScanning || !isServerOnline)
                    ? null
                    : onStartScanPressed,
                icon: isScanning
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.black,
                        ),
                      )
                    : const Icon(Icons.search),
                label: Text(
                  isScanning ? 'جاري فحص السوق...' : 'بدء فحص السوق',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
