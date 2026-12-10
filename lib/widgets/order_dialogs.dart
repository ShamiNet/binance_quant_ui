import 'dart:async';
import 'package:flutter/material.dart';
import '../models/portfolio_holding.dart';
import '../models/spot_signal.dart';
import '../services/quant_api_service.dart';
import 'info_explain_box.dart';

Future<void> showBuyConfirmationDialog({
  required BuildContext context,
  required QuantApiService api,
  required SpotSignal signal,
  required VoidCallback onOrderSuccess,
}) async {
  final amountController = TextEditingController(text: '100.0');
  double selectedRiskPct = 1.5;
  double? availableUsdt;
  double? recommendedUsdt;
  double? actualRiskUsdt;
  bool isCalculatingSize = true;
  bool isSubmitting = false;
  bool enableBreakEven = true;
  bool enableTrailingStop = true;
  const double trailingPct = 1.2;
  String? errorMsg;

  Future<void> fetchSizing(StateSetter setState) async {
    setState(() {
      isCalculatingSize = true;
      errorMsg = null;
    });
    try {
      final entry = signal.entryPrice;
      final sl = signal.stopLoss > 0 && signal.stopLoss < entry
          ? signal.stopLoss
          : entry * 0.985;
      final sizing = await api.calculatePositionSize(
        symbol: signal.symbol,
        entryPrice: entry,
        stopLoss: sl,
        riskPct: selectedRiskPct,
      );
      availableUsdt = (sizing['account_balance_usdt'] as num?)?.toDouble();
      recommendedUsdt = (sizing['recommended_usdt'] as num?)?.toDouble();
      actualRiskUsdt = (sizing['actual_risk_usdt'] as num?)?.toDouble();
      if (recommendedUsdt != null && recommendedUsdt! > 0) {
        amountController.text = recommendedUsdt!.toStringAsFixed(2);
      }
    } catch (_) {
      // في حال تعذر الحساب نحتفظ بالقيمة اليدوية
    } finally {
      setState(() => isCalculatingSize = false);
    }
  }

  bool initialized = false;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setState) {
          if (!initialized) {
            initialized = true;
            Future.microtask(() => fetchSizing(setState));
          }

          final entry = signal.entryPrice;
          final sl = signal.stopLoss > 0 ? signal.stopLoss : entry * 0.985;
          final tp1 = signal.takeProfit1 > 0 ? signal.takeProfit1 : entry * 1.025;
          final aiConf = signal.aiConfidencePct ?? 0.0;

          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: const Color(0xFF161D2C),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFF2B3750)),
              ),
              title: Row(
                children: [
                  const Icon(Icons.shield_outlined, color: Color(0xFF00E676)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'تنفيذ شراء فوري وإدارة المخاطر (${signal.symbol})',
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InfoExplainBox(
                        title: 'ملخص مستويات الصفقة (${signal.symbol})',
                        benefit:
                            'يعرض سعر الدخول المرجعي، حد وقف الخسارة لحماية رأس المال، والهدف الأول لجني الأرباح.',
                        howToUse:
                            'تأكد من أن المسافة إلى الهدف TP1 أكبر من المسافة إلى وقف الخسارة SL قبل الشراء.',
                        accentColor: Colors.blueAccent,
                        showHelpIcon: true,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF101522),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _miniTarget(
                                'الدخول',
                                entry.toStringAsFixed(4),
                                Colors.blueAccent,
                              ),
                              _miniTarget(
                                'وقف SL',
                                sl.toStringAsFixed(4),
                                Colors.redAccent,
                              ),
                              _miniTarget(
                                'هدف TP1',
                                tp1.toStringAsFixed(4),
                                Colors.greenAccent,
                              ),
                              _miniTarget(
                                'ثقة AI',
                                '${aiConf.toStringAsFixed(1)}%',
                                Colors.amberAccent,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      InfoExplainBox(
                        title: 'حاسبة حجم المركز الذكية (Position Sizing)',
                        benefit:
                            'تحسب لك المبلغ المناسب للشراء بحيث إذا ضرب السعر وقف الخسارة لا تخسر إلا النسبة المحددة فقط من محفظتك.',
                        howToUse:
                            'للمبتدئين: اختر نسبة مخاطرة بين 1.0% و 1.5% لحماية حسابك من التقلبات الحادة.',
                        accentColor: Colors.cyanAccent,
                        showHelpIcon: true,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1C2538),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.cyanAccent.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.calculate,
                                    color: Colors.cyanAccent,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  const Text(
                                    'حاسبة حجم المركز الذكية (Position Sizing)',
                                    style: TextStyle(
                                      color: Colors.cyanAccent,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (isCalculatingSize)
                                    const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (availableUsdt != null)
                                Text(
                                  'الرصيد المتاح: ${availableUsdt!.toStringAsFixed(2)} USDT | أقصى خسارة محتملة عند SL: ~\$${(actualRiskUsdt ?? 0).toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Text(
                                    'نسبة المخاطرة:',
                                    style: TextStyle(
                                      color: Colors.white60,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ...[1.0, 1.5, 2.0, 3.0].map((r) {
                                    final selected =
                                        (selectedRiskPct - r).abs() < 0.01;
                                    return Padding(
                                      padding: const EdgeInsets.only(left: 6),
                                      child: ChoiceChip(
                                        label: Text('${r.toStringAsFixed(1)}%'),
                                        selected: selected,
                                        onSelected: (_) {
                                          selectedRiskPct = r;
                                          fetchSizing(setState);
                                        },
                                        selectedColor: Colors.cyanAccent,
                                        backgroundColor:
                                            const Color(0xFF101522),
                                        labelStyle: TextStyle(
                                          color: selected
                                              ? Colors.black
                                              : Colors.white70,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      InfoExplainBox(
                        title: 'مبلغ الشراء الفعلي (USDT)',
                        benefit:
                            'المبلغ الإجمالي بالدولار الرقمي الذي سيتم شراء العملة به الآن.',
                        howToUse:
                            'يُملأ تلقائياً من الحاسبة أعلاه، ويمكنك تعديله يدوياً بما لا يتجاوز رصيدك المتاح.',
                        accentColor: const Color(0xFFF0B90B),
                        child: TextField(
                          controller: amountController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          decoration: InputDecoration(
                            labelText: 'مبلغ الشراء الفعلي (USDT)',
                            labelStyle: const TextStyle(color: Colors.white70),
                            filled: true,
                            fillColor: const Color(0xFF101522),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            suffixText: 'USDT',
                            suffixStyle: const TextStyle(
                              color: Color(0xFFF0B90B),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF101522),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          children: [
                            InfoExplainBox(
                              title: 'تأمين نقطة الدخول (Break-Even)',
                              benefit:
                                  'عندما يرتفع السعر ويحقق نصف المسافة نحو الهدف TP1، يرفع النظام وقف الخسارة تلقائياً إلى سعر شرائك.',
                              howToUse:
                                  'يُوصى بإبقائه مفعلاً حتى لا تتحول الصفقة الرابحة إلى خسارة إذا تراجع السوق فجأة.',
                              accentColor: const Color(0xFF00E676),
                              child: CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                activeColor: const Color(0xFF00E676),
                                checkColor: Colors.black,
                                title: const Text(
                                  'تفعيل تأمين نقطة الدخول تلقائياً (Break-Even)',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                                subtitle: const Text(
                                  'ينقل SL إلى سعر الدخول عند بلوغ 50% من الهدف TP1',
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 11,
                                  ),
                                ),
                                value: enableBreakEven,
                                onChanged: (v) =>
                                    setState(() => enableBreakEven = v ?? true),
                              ),
                            ),
                            InfoExplainBox(
                              title: 'الوقف المتحرك الذكي (Trailing Stop)',
                              benefit:
                                  'يرفع مستوى الحماية تدريجياً خلف السعر كلما واصل الصعود، ويبيع تلقائياً إذا هبط السعر بنسبة ${trailingPct.toStringAsFixed(1)}% من أعلى قمة وصلها.',
                              howToUse:
                                  'يساعدك على اقتناص أكبر قدر ممكن من الموجة الصاعدة دون الحاجة لمراقبة الشاشة.',
                              accentColor: Colors.purpleAccent,
                              child: CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                activeColor: const Color(0xFF00E676),
                                checkColor: Colors.black,
                                title: Text(
                                  'تفعيل الوقف المتحرك (Trailing Stop ${trailingPct.toStringAsFixed(1)}%)',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                                subtitle: const Text(
                                  'يلاحق القمم الصاعدة ويغلق الصفقة آلياً لحماية الأرباح',
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 11,
                                  ),
                                ),
                                value: enableTrailingStop,
                                onChanged: (v) => setState(
                                  () => enableTrailingStop = v ?? true,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (errorMsg != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          errorMsg!,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'إلغاء',
                    style: TextStyle(color: Colors.white60),
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00C853),
                    foregroundColor: Colors.black,
                    textStyle: const TextStyle(fontWeight: FontWeight.bold),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                  ),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final amount = double.tryParse(
                            amountController.text.trim(),
                          );
                          if (amount == null || amount <= 0) {
                            setState(
                              () => errorMsg =
                                  'أدخل مبلغ شراء صحيح أكبر من الصفر',
                            );
                            return;
                          }

                          setState(() {
                            isSubmitting = true;
                            errorMsg = null;
                          });

                          try {
                            final buyRes = await api.executeBuy(
                              symbol: signal.symbol,
                              usdtAmount: amount,
                            );

                            if (enableBreakEven || enableTrailingStop) {
                              final filledQty =
                                  (buyRes['quantity'] as num?)?.toDouble() ??
                                      (buyRes['executed_qty'] as num?)
                                          ?.toDouble() ??
                                      (buyRes['filled_qty'] as num?)
                                          ?.toDouble() ??
                                      (amount / entry);
                              final execPrice =
                                  (buyRes['price'] as num?)?.toDouble() ??
                                      (buyRes['avg_price'] as num?)
                                          ?.toDouble() ??
                                      entry;

                              if (filledQty > 0 && execPrice > 0) {
                                await api.registerGuardedPosition(
                                  symbol: signal.symbol,
                                  quantity: filledQty,
                                  entryPrice: execPrice,
                                  stopLoss: sl,
                                  takeProfit1: tp1,
                                  takeProfit2: signal.takeProfit2 > 0
                                      ? signal.takeProfit2
                                      : null,
                                  breakEvenEnabled: enableBreakEven,
                                  trailingStopEnabled: enableTrailingStop,
                                  trailingStopPct: trailingPct,
                                );
                              }
                            }

                            if (ctx.mounted) {
                              Navigator.of(ctx).pop();
                            }
                            onOrderSuccess();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: Colors.green.shade800,
                                  content: Text(
                                    'تم تنفيذ شراء ${signal.symbol} بمبلغ ${amount.toStringAsFixed(2)} USDT وتفعيل الحماية الآلية.',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            setState(() {
                              isSubmitting = false;
                              errorMsg = e.toString().replaceFirst(
                                    'Exception: ',
                                    '',
                                  );
                            });
                          }
                        },
                  icon: isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(
                    isSubmitting ? 'جاري التنفيذ...' : 'تأكيد الشراء الفوري',
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Future<void> showSellConfirmationDialog({
  required BuildContext context,
  required QuantApiService api,
  required PortfolioHolding holding,
  required VoidCallback onOrderSuccess,
}) async {
  final qtyController = TextEditingController(
    text: holding.freeQty.toStringAsFixed(6),
  );
  bool isSubmitting = false;
  String? errorMsg;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setState) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: const Color(0xFF161D2C),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFF2B3750)),
              ),
              title: Row(
                children: [
                  const Icon(Icons.sell_outlined, color: Colors.redAccent),
                  const SizedBox(width: 8),
                  Text(
                    'تأكيد بيع فوري (${holding.symbol})',
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الكمية المتاحة: ${holding.freeQty} ${holding.asset}',
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'القيمة التقديرية: \$${holding.valueUsdt.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 14),
                    InfoExplainBox(
                      title: 'كمية البيع الفوري (${holding.asset})',
                      benefit:
                          'تحدد عدد الوحدات التي تريد بيعها وتحويلها فوراً إلى رصيد USDT.',
                      howToUse:
                          'اترك الرقم الافتراضي لبيع كامل الكمية المتاحة، أو أدخل نصف الكمية لجني ربح جزئي.',
                      accentColor: Colors.redAccent,
                      child: TextField(
                        controller: qtyController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: InputDecoration(
                          labelText: 'الكمية المراد بيعها',
                          labelStyle: const TextStyle(color: Colors.white70),
                          filled: true,
                          fillColor: const Color(0xFF101522),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMsg!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'إلغاء',
                    style: TextStyle(color: Colors.white60),
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF5252),
                    foregroundColor: Colors.white,
                    textStyle: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final qty = double.tryParse(
                            qtyController.text.trim(),
                          );
                          if (qty == null || qty <= 0) {
                            setState(
                              () => errorMsg = 'أدخل كمية صحيحة للبيع',
                            );
                            return;
                          }
                          setState(() {
                            isSubmitting = true;
                            errorMsg = null;
                          });
                          try {
                            await api.executeSell(
                              symbol: holding.symbol,
                              quantity: qty,
                            );
                            await api.removeGuardedPosition(holding.symbol);
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            onOrderSuccess();
                          } catch (e) {
                            setState(() {
                              isSubmitting = false;
                              errorMsg = e.toString().replaceFirst(
                                    'Exception: ',
                                    '',
                                  );
                            });
                          }
                        },
                  icon: isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check),
                  label: Text(
                    isSubmitting ? 'جاري البيع...' : 'تأكيد البيع الفوري',
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Widget _miniTarget(String label, String val, Color color) {
  return Column(
    children: [
      Text(label, style: TextStyle(color: color, fontSize: 11)),
      const SizedBox(height: 3),
      Text(
        val,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    ],
  );
}