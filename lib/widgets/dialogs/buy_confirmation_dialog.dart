import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/spot_signal.dart';
import '../../quant_theme.dart';
import '../../services/quant_api_service.dart';
import '../info_explain_box.dart';
import '../inspection/inspection_formatters.dart';

Future<void> showBuyConfirmationDialog({
  required BuildContext context,
  required QuantApiService api,
  required SpotSignal signal,
  required VoidCallback onOrderSuccess,
}) async {
  final presentedEntryContext = signal.captureEntryContext();
  final pendingZone =
      presentedEntryContext['advisory_action'] == 'BUY_ZONE_READY';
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

  final route = DialogRoute<void>(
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
          final tp1 = signal.takeProfit1 > 0
              ? signal.takeProfit1
              : entry * 1.025;
          final aiConf = signal.aiConfidencePct ?? 0.0;

          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: QuantTheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: QuantTheme.line),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: QuantTheme.emerald.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: QuantTheme.emerald.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Icon(
                      Icons.shield_outlined,
                      color: QuantTheme.emerald,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'تنفيذ شراء فوري وإدارة المخاطر (${signal.symbol})',
                      style: const TextStyle(
                        color: QuantTheme.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 490,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InfoExplainBox(
                        title: 'ملخص مستويات الصفقة (${signal.symbol})',
                        benefit: 'يعرض سعر الدخول المرجعي، حد وقف الخسارة لحماية رأس المال، والهدف الأول لجني الأرباح.',
                        howToUse: 'تأكد من أن المسافة إلى الهدف TP1 أكبر من المسافة إلى وقف الخسارة SL قبل الشراء.',
                        accentColor: QuantTheme.cyan,
                        showHelpIcon: true,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: QuantTheme.background,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: QuantTheme.line),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _miniTarget(
                                'الدخول',
                                formatCryptoPrice(entry),
                                QuantTheme.cyan,
                              ),
                              _miniTarget(
                                'وقف SL',
                                formatCryptoPrice(sl),
                                QuantTheme.crimson,
                              ),
                              _miniTarget(
                                'هدف TP1',
                                formatCryptoPrice(tp1),
                                QuantTheme.emerald,
                              ),
                              _miniTarget(
                                'ثقة AI',
                                '${aiConf.toStringAsFixed(1)}%',
                                QuantTheme.amber,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      InfoExplainBox(
                        title: 'حاسبة حجم المركز الذكية (Position Sizing)',
                        benefit: 'تحسب لك المبلغ المناسب للشراء بحيث إذا ضرب السعر وقف الخسارة لا تخسر إلا النسبة المحددة فقط من محفظتك.',
                        howToUse: 'للمبتدئين: اختر نسبة مخاطرة بين 1.0% و 1.5% لحماية حسابك من التقلبات الحادة.',
                        accentColor: QuantTheme.cyan,
                        showHelpIcon: true,
                        child: Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: QuantTheme.surfaceGlass,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: QuantTheme.cyan.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.calculate_rounded,
                                    color: QuantTheme.cyan,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 7),
                                  const Expanded(
                                    child: Text(
                                      'حاسبة حجم المركز الذكية (Position Sizing)',
                                      style: TextStyle(
                                        color: QuantTheme.cyan,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                  if (isCalculatingSize)
                                    const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: QuantTheme.cyan,
                                      ),
                                    ),
                                ],
                              ),
                              if (availableUsdt != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'الرصيد المتاح: ${availableUsdt!.toStringAsFixed(2)} USDT  |  أقصى خسارة محتملة عند SL: ~\$${(actualRiskUsdt ?? 0).toStringAsFixed(2)}',
                                  style: QuantTheme.tabularNumberStyle(
                                    color: QuantTheme.textSecondary,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 7,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  const Text(
                                    'نسبة المخاطرة:',
                                    style: TextStyle(
                                      color: QuantTheme.muted,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  ...[1.0, 1.5, 2.0, 3.0].map((r) {
                                    final selected =
                                        (selectedRiskPct - r).abs() < 0.01;
                                    return InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () {
                                        selectedRiskPct = r;
                                        fetchSizing(setState);
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 150,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? QuantTheme.cyan
                                              : QuantTheme.background,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: selected
                                                ? QuantTheme.cyan
                                                : QuantTheme.line,
                                          ),
                                        ),
                                        child: Text(
                                          '${r.toStringAsFixed(1)}%',
                                          textDirection: TextDirection.ltr,
                                          style: QuantTheme.tabularNumberStyle(
                                            color: selected
                                                ? QuantTheme.background
                                                : QuantTheme.textSecondary,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11.5,
                                          ),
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
                        benefit: 'المبلغ الإجمالي بالدولار الرقمي الذي سيتم شراء العملة به الآن.',
                        howToUse: 'يُملأ تلقائياً من الحاسبة أعلاه، ويمكنك تعديله يدوياً بما لا يتجاوز رصيدك المتاح.',
                        accentColor: QuantTheme.amber,
                        child: TextField(
                          controller: amountController,
                          textDirection: TextDirection.ltr,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: QuantTheme.tabularNumberStyle(
                            color: QuantTheme.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'مبلغ الشراء الفعلي (USDT)',
                            prefixIcon: Icon(
                              Icons.attach_money_rounded,
                              size: 19,
                            ),
                            suffixText: 'USDT',
                            suffixStyle: TextStyle(
                              color: QuantTheme.amber,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: QuantTheme.background,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: QuantTheme.line),
                        ),
                        child: Material(
                          type: MaterialType.transparency,
                          child: Column(
                            children: [
                              InfoExplainBox(
                                title: 'تأمين نقطة الدخول (Break-Even)',
                                benefit: 'عندما يرتفع السعر ويحقق نصف المسافة نحو الهدف TP1، يرفع النظام وقف الخسارة تلقائياً إلى سعر شرائك.',
                                howToUse: 'يُوصى بإبقائه مفعلاً حتى لا تتحول الصفقة الرابحة إلى خسارة إذا تراجع السوق فجأة.',
                                accentColor: QuantTheme.emerald,
                                child: CheckboxListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  activeColor: QuantTheme.emerald,
                                  checkColor: QuantTheme.background,
                                  title: const Text(
                                    'تفعيل تأمين نقطة الدخول تلقائياً (Break-Even)',
                                    style: TextStyle(
                                      color: QuantTheme.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                  subtitle: const Text(
                                    'ينقل SL إلى سعر الدخول عند بلوغ 50% من الهدف TP1',
                                    style: TextStyle(
                                      color: QuantTheme.muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                  value: enableBreakEven,
                                  onChanged: (v) => setState(
                                    () => enableBreakEven = v ?? true,
                                  ),
                                ),
                              ),
                              const Divider(height: 8),
                              InfoExplainBox(
                                title: 'الوقف المتحرك الذكي (Trailing Stop)',
                                benefit:
                                    'يرفع مستوى الحماية تدريجياً خلف السعر كلما واصل الصعود، ويبيع تلقائياً إذا هبط السعر بنسبة ${trailingPct.toStringAsFixed(1)}% من أعلى قمة وصلها.',
                                howToUse: 'يساعدك على اقتناص أكبر قدر ممكن من الموجة الصاعدة دون الحاجة لمراقبة الشاشة.',
                                accentColor: QuantTheme.violet,
                                child: CheckboxListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  activeColor: QuantTheme.emerald,
                                  checkColor: QuantTheme.background,
                                  title: Text(
                                    'تفعيل الوقف المتحرك (Trailing Stop ${trailingPct.toStringAsFixed(1)}%)',
                                    style: const TextStyle(
                                      color: QuantTheme.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                  subtitle: const Text(
                                    'يلاحق القمم الصاعدة ويغلق الصفقة آلياً لحماية الأرباح',
                                    style: TextStyle(
                                      color: QuantTheme.muted,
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
                      ),
                      if (errorMsg != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: QuantTheme.crimson.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: QuantTheme.crimson.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            errorMsg!,
                            style: const TextStyle(
                              color: QuantTheme.crimson,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'إلغاء',
                    style: TextStyle(color: QuantTheme.muted),
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: QuantTheme.emerald,
                    foregroundColor: QuantTheme.background,
                    textStyle: const TextStyle(fontWeight: FontWeight.w800),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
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

                          var orderFilled = false;
                          try {
                            final buyRes = await api.executeBuy(
                              symbol: signal.symbol,
                              usdtAmount: amount,
                              entryContext: presentedEntryContext,
                            );
                            orderFilled = true;

                            if (enableBreakEven || enableTrailingStop) {
                              final filledQty =
                                  (buyRes['quantity'] as num?)?.toDouble() ??
                                  (buyRes['executed_qty'] as num?)
                                      ?.toDouble() ??
                                  (buyRes['filled_qty'] as num?)?.toDouble() ??
                                  (amount / entry);
                              final execPrice =
                                  (buyRes['price'] as num?)?.toDouble() ??
                                  (buyRes['avg_price'] as num?)?.toDouble() ??
                                  entry;

                              if (filledQty > 0 && execPrice > 0) {
                                await api.registerGuardedPosition(
                                  entryAuditId: buyRes['entry_audit_id']
                                      ?.toString(),
                                  orderId: buyRes['entry_audit_id'] != null
                                      ? buyRes['order_id']?.toString()
                                      : null,
                                  symbol: signal.symbol,
                                  timeframe: signal.timeframe,
                                  strategyRevision: signal.strategyRevision,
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
                                  backgroundColor: QuantTheme.raised,
                                  content: Row(
                                    children: [
                                      const Icon(
                                        Icons.check_circle_rounded,
                                        color: QuantTheme.emerald,
                                        size: 19,
                                      ),
                                      const SizedBox(width: 9),
                                      Expanded(
                                        child: Text(
                                          'تم تنفيذ شراء ${signal.symbol} بمبلغ ${amount.toStringAsFixed(2)} USDT.${enableBreakEven || enableTrailingStop ? " تم تسجيل الحماية الآلية." : " لم تُفعّل الحماية الآلية."}',
                                          style: const TextStyle(
                                            color: QuantTheme.textPrimary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            if (orderFilled) {
                              if (ctx.mounted) Navigator.of(ctx).pop();
                              onOrderSuccess();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'تم تنفيذ الشراء، وتعذر إكمال تأكيد الحماية. راجع المركز قبل أي محاولة جديدة.',
                                    ),
                                  ),
                                );
                              }
                              return;
                            }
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
                            color: QuantTheme.background,
                          ),
                        )
                      : const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 18,
                        ),
                  label: Text(
                    isSubmitting
                        ? 'جاري التنفيذ...'
                        : pendingZone
                        ? 'تأكيد شراء يدوي قبل التأكيد'
                        : 'تأكيد الشراء الفوري',
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
  await Navigator.of(context, rootNavigator: true).push(route);
  await route.completed;
  amountController.dispose();
}

Widget _miniTarget(String label, String val, Color color) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        val,
        textDirection: TextDirection.ltr,
        style: QuantTheme.tabularNumberStyle(
          color: QuantTheme.textPrimary,
          fontWeight: FontWeight.w800,
          fontSize: 12.5,
        ),
      ),
    ],
  );
}
