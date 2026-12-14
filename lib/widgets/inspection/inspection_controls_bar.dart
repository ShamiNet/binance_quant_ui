import 'package:flutter/material.dart';

import '../../models/coin_report.dart';
import '../../models/spot_signal.dart';
import '../../quant_theme.dart';
import '../info_explain_box.dart';
import 'inspection_formatters.dart';

class InspectionTopControlBar extends StatelessWidget {
  final VoidCallback? onDefaultsPressed;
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
    this.onDefaultsPressed,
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
    final currentSymbol = symbolController.text.trim().toUpperCase();

    return InfoExplainBox(
      title: 'شريط التحكم والفحص اللحظي',
      benefit: 'يتيح اختيار أي زوج عملات وفحصه فورياً أو تدريب نموذج الذكاء الاصطناعي على الفريم الحالي.',
      howToUse: 'اكتب رمز العملة أو اخترها من الأزرار السريعة، وفعّل التحديث اللحظي لمتابعة تغير الإشارات والنصيحة تلقائياً.',
      accentColor: QuantTheme.cyan,
      showHelpIcon: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: QuantTheme.glassCardDecoration(radius: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (onDefaultsPressed != null)
                  OutlinedButton.icon(
                    onPressed: onDefaultsPressed,
                    icon: const Icon(Icons.settings_outlined, size: 18),
                    label: const Text('إعدادات البداية'),
                  ),
                SizedBox(
                  width: 175,
                  child: TextField(
                    controller: symbolController,
                    textDirection: TextDirection.ltr,
                    style: QuantTheme.tabularNumberStyle(
                      color: QuantTheme.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'رمز العملة',
                      hintText: 'SOL/USDT',
                      prefixIcon: Icon(
                        Icons.currency_exchange_rounded,
                        size: 17,
                      ),
                      isDense: true,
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: QuantTheme.cyan,
                    foregroundColor: QuantTheme.background,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                  icon: isInspecting
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: QuantTheme.background,
                          ),
                        )
                      : const Icon(Icons.search_rounded, size: 18),
                  label: const Text(
                    'فحص الآن',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                InfoExplainBox(
                  title: 'تدريب نموذج AI للفريم الحالي',
                  benefit: 'يسحب البيانات التاريخية لأعلى 10 عملات ويدرّب خوارزمية LightGBM و CatBoost و XGBoost على سلوك السعر الحديث.',
                  howToUse: 'اضغط لتحديث ذكاء النموذج عند تغير حركة السوق على فريمات 1m أو 15m أو 1h أو 4h.',
                  accentColor: QuantTheme.amber,
                  child: OutlinedButton.icon(
                    onPressed: (!isServerOnline || isTrainingAi)
                        ? null
                        : () => onTrainAiPressed(),
                    icon: isTrainingAi
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: QuantTheme.amber,
                            ),
                          )
                        : const Icon(
                            Icons.psychology_rounded,
                            size: 18,
                            color: QuantTheme.amber,
                          ),
                    label: Text(
                      isTrainingAi
                          ? 'جاري تدريب AI...'
                          : 'تدريب AI لفريم ($selectedTimeframe)',
                      style: const TextStyle(
                        color: QuantTheme.amber,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: QuantTheme.amber.withValues(alpha: 0.08),
                      side: BorderSide(
                        color: QuantTheme.amber.withValues(alpha: 0.5),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: QuantTheme.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isAutoRefresh
                          ? QuantTheme.emerald.withValues(alpha: 0.45)
                          : QuantTheme.line,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 30,
                        child: Switch(
                          value: isAutoRefresh,
                          onChanged: onAutoRefreshChanged,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        isAutoRefresh
                            ? Icons.sensors_rounded
                            : Icons.pause_circle_outline_rounded,
                        size: 15,
                        color: isAutoRefresh
                            ? QuantTheme.emerald
                            : QuantTheme.muted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isAutoRefresh
                            ? 'تحديث لحظي ($updateLabel)'
                            : 'تحديث متوقف',
                        style: QuantTheme.tabularNumberStyle(
                          color: isAutoRefresh
                              ? QuantTheme.emerald
                              : QuantTheme.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (report != null)
                  InfoExplainBox(
                    title: 'تنفيذ شراء ذكي (Testnet)',
                    benefit: 'يفتح حاسبة حجم المركز وفق نسبة المخاطرة ويفعّل الحماية الآلية في الخلفية.',
                    howToUse: 'اضغط لاختيار نسبة المخاطرة وتفعيل Break-Even و Trailing Stop تلقائياً.',
                    accentColor: QuantTheme.emerald,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: isServerOnline
                            ? [
                                BoxShadow(
                                  color: QuantTheme.emerald.withValues(
                                    alpha: 0.22,
                                  ),
                                  blurRadius: 12,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: ElevatedButton.icon(
                        onPressed: !isServerOnline
                            ? null
                            : () => onBuyPressed(reportToSpotSignal(report!)),
                        icon: const Icon(
                          Icons.shopping_cart_checkout_rounded,
                          size: 18,
                        ),
                        label: const Text('تنفيذ شراء (Testnet)'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: QuantTheme.emerald,
                          foregroundColor: QuantTheme.background,
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text(
                  'وصول سريع:',
                  style: TextStyle(
                    color: QuantTheme.muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _quickSymbols.map((sym) {
                        final isSelected = sym == currentSymbol;
                        return Padding(
                          padding: const EdgeInsets.only(left: 7),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => onInspectPressed(sym),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? QuantTheme.cyan.withValues(alpha: 0.16)
                                    : QuantTheme.background,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected
                                      ? QuantTheme.cyan
                                      : QuantTheme.line,
                                ),
                              ),
                              child: Text(
                                sym,
                                textDirection: TextDirection.ltr,
                                style: QuantTheme.tabularNumberStyle(
                                  color: isSelected
                                      ? QuantTheme.cyan
                                      : QuantTheme.textSecondary,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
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
      accentColor: QuantTheme.amber,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: QuantTheme.glassCardDecoration(
          fillColor: QuantTheme.surfaceGlass,
          radius: 12,
        ),
        child: Row(
          children: [
            const Icon(
              Icons.candlestick_chart_rounded,
              size: 16,
              color: QuantTheme.amber,
            ),
            const SizedBox(width: 7),
            const Text(
              'فريم الشارت:',
              style: TextStyle(
                color: QuantTheme.muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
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
                        borderRadius: BorderRadius.circular(8),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? QuantTheme.amber
                                : QuantTheme.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: active
                                  ? QuantTheme.amber
                                  : isSec
                                  ? QuantTheme.amber.withValues(alpha: 0.28)
                                  : QuantTheme.line,
                            ),
                            boxShadow: active
                                ? [
                                    BoxShadow(
                                      color: QuantTheme.amber.withValues(
                                        alpha: 0.25,
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            tf,
                            textDirection: TextDirection.ltr,
                            style: QuantTheme.tabularNumberStyle(
                              color: active
                                  ? QuantTheme.background
                                  : isSec
                                  ? QuantTheme.amber
                                  : QuantTheme.textSecondary,
                              fontWeight: FontWeight.w800,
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
