import 'package:flutter/material.dart';

import '../../models/coin_report.dart';
import '../../models/spot_signal.dart';
import '../info_explain_box.dart';
import 'inspection_formatters.dart';

class InspectionTopControlBar extends StatelessWidget {
  final TextEditingController symbolController;
  final String selectedTimeframe;
  final bool isAutoRefresh;
  final DateTime? lastUpdatedAt;
  final bool isInspecting;
  final bool isTrainingAi;
  final bool isServerOnline;
  final CoinInspectionReport? report;
  final ValueChanged<bool> onAutoRefreshChanged;
  final Future<dynamic> Function() onTrainAiPressed;
  final Future<dynamic> Function([String? customSymbol]) onInspectPressed;
  final ValueChanged<SpotSignal> onBuyPressed;

  const InspectionTopControlBar({
    super.key,
    required this.symbolController,
    required this.selectedTimeframe,
    required this.isAutoRefresh,
    required this.lastUpdatedAt,
    required this.isInspecting,
    required this.isTrainingAi,
    required this.isServerOnline,
    required this.report,
    required this.onAutoRefreshChanged,
    required this.onTrainAiPressed,
    required this.onInspectPressed,
    required this.onBuyPressed,
  });

  static const List<String> _quickSymbols = [
    'BTC/USDT',
    'ETH/USDT',
    'SOL/USDT',
    'BNB/USDT',
    'XRP/USDT',
    'DOGE/USDT',
    'AVAX/USDT',
    'SUI/USDT',
  ];

  @override
  Widget build(BuildContext context) {
    final updateLabel = lastUpdatedAt != null
        ? '${lastUpdatedAt!.hour.toString().padLeft(2, '0')}:${lastUpdatedAt!.minute.toString().padLeft(2, '0')}:${lastUpdatedAt!.second.toString().padLeft(2, '0')}'
        : '--:--:--';

    return InfoExplainBox(
      title: 'شريط التحكم والفحص اللحظي',
      benefit: 'يتيح اختيار أي زوج عملات وفحصه فورياً أو تدريب نموذج الذكاء الاصطناعي على الفريم الحالي.',
      howToUse: 'اكتب رمز العملة أو اخترها من الأزرار السريعة، وفعّل التحديث اللحظي لمتابعة تغير الإشارات والنصيحة تلقائياً.',
      accentColor: Colors.blueAccent,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1F2E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 170,
                  child: TextField(
                    controller: symbolController,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: InputDecoration(
                      labelText: 'رمز العملة',
                      labelStyle: const TextStyle(color: Colors.white60),
                      isDense: true,
                      filled: true,
                      fillColor: const Color(0xFF121622),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onSubmitted: (val) {
                      final sym = val.trim().toUpperCase();
                      if (sym.isNotEmpty) {
                        onInspectPressed(sym);
                      }
                    },
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: (!isServerOnline || isInspecting)
                      ? null
                      : () => onInspectPressed(),
                  icon: const Icon(Icons.search, size: 18),
                  label: const Text('فحص الآن'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2962FF),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                  ),
                ),
                InfoExplainBox(
                  title: 'تدريب نموذج AI للفريم الحالي',
                  benefit: 'يسحب البيانات التاريخية لأعلى 10 عملات ويدرّب خوارزمية LightGBM و CatBoost و XGBoost على سلوك السعر الحديث.',
                  howToUse: 'اضغط لتحديث ذكاء النموذج عند تغير حركة السوق على فريمات 1m أو 15m أو 1h أو 4h.',
                  accentColor: Colors.amber,
                  child: OutlinedButton.icon(
                    onPressed: (!isServerOnline || isTrainingAi)
                        ? null
                        : () => onTrainAiPressed(),
                    icon: isTrainingAi
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.psychology,
                            size: 18,
                            color: Colors.amber,
                          ),
                    label: Text(
                      isTrainingAi
                          ? 'جاري تدريب AI...'
                          : 'تدريب AI لفريم ($selectedTimeframe)',
                      style: const TextStyle(color: Colors.amber),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.amber),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: isAutoRefresh,
                      activeThumbColor: const Color(0xFF00E676),
                      onChanged: onAutoRefreshChanged,
                    ),
                    Text(
                      isAutoRefresh
                          ? 'تحديث لحظي ($updateLabel)'
                          : 'تحديث متوقف',
                      style: TextStyle(
                        color: isAutoRefresh
                            ? Colors.greenAccent
                            : Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                if (report != null)
                  InfoExplainBox(
                    title: 'تنفيذ شراء ذكي (Testnet)',
                    benefit: 'يفتح حاسبة حجم المركز وفق نسبة المخاطرة ويفعّل الحماية الآلية في الخلفية.',
                    howToUse: 'اضغط لاختيار نسبة المخاطرة وتفعيل Break-Even و Trailing Stop تلقائياً.',
                    accentColor: const Color(0xFF00E676),
                    child: ElevatedButton.icon(
                      onPressed: !isServerOnline
                          ? null
                          : () => onBuyPressed(reportToSpotSignal(report!)),
                      icon: const Icon(Icons.shopping_cart_checkout, size: 18),
                      label: const Text('تنفيذ شراء (Testnet)'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00C853),
                        foregroundColor: Colors.black,
                        textStyle: const TextStyle(fontWeight: FontWeight.bold),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _quickSymbols.map((sym) {
                  final isSelected =
                      sym == symbolController.text.trim().toUpperCase();
                  return Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: ChoiceChip(
                      label: Text(sym),
                      selected: isSelected,
                      onSelected: (_) => onInspectPressed(sym),
                      selectedColor: const Color(0xFF2962FF),
                      backgroundColor: const Color(0xFF121622),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.white70,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class InspectionTimeframeBar extends StatelessWidget {
  final String selectedTimeframe;
  final Future<dynamic> Function(String newTimeframe) onTimeframeChanged;

  const InspectionTimeframeBar({
    super.key,
    required this.selectedTimeframe,
    required this.onTimeframeChanged,
  });

  static const List<String> _timeframes = [
    '1s',
    '5s',
    '15s',
    '30s',
    '1m',
    '5m',
    '15m',
    '1h',
    '4h',
    '1d',
  ];

  @override
  Widget build(BuildContext context) {
    return InfoExplainBox(
      title: 'شريط الأطر الزمنية (Timeframes)',
      benefit: 'يبدّل بين فريمات المضاربة السريعة بالثواني (1s-30s) وفريمات الاتجاه (1m-1d).',
      howToUse: 'استخدم 1h و 4h لتحديد الاتجاه العام، و 15m أو 5m لاقتناص نقطة الدخول الدقيقة.',
      accentColor: const Color.fromARGB(255, 243, 192, 91),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF161B26),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            const Text(
              'فريم الشارت:',
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _timeframes.map((tf) {
                    final active = tf == selectedTimeframe;
                    final isSec = tf.endsWith('s');
                    return Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: InkWell(
                        onTap: () => onTimeframeChanged(tf),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? const Color.fromARGB(255, 243, 192, 91)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            tf,
                            style: TextStyle(
                              color: active
                                  ? Colors.black
                                  : (isSec
                                        ? Colors.amberAccent
                                        : Colors.white70),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
