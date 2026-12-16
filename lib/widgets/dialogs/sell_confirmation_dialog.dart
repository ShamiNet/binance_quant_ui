import 'package:flutter/material.dart';

import 'dart:math';

import '../../models/portfolio_holding.dart';
import '../../quant_theme.dart';
import '../../services/quant_api_service.dart';
import '../info_explain_box.dart';

Future<void> showSellConfirmationDialog({
  required BuildContext context,
  required QuantApiService api,
  required PortfolioHolding holding,
  required VoidCallback onOrderSuccess,
}) async {
  final random = Random.secure();
  final requestId = List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  final messenger = ScaffoldMessenger.maybeOf(context);
  final qtyController = TextEditingController(
    text: holding.freeQty.toStringAsFixed(6),
  );
  bool isSubmitting = false;
  String? errorMsg;

  final route = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setState) {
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
                      color: QuantTheme.crimson.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: QuantTheme.crimson.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Icon(
                      Icons.sell_outlined,
                      color: QuantTheme.crimson,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'تأكيد بيع فوري (${holding.symbol})',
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
                width: 430,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: QuantTheme.background,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: QuantTheme.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'الكمية المتاحة:',
                                style: TextStyle(
                                  color: QuantTheme.muted,
                                  fontSize: 12.5,
                                ),
                              ),
                              Text(
                                '${holding.freeQty.toStringAsFixed(6)} ${holding.asset}',
                                textDirection: TextDirection.ltr,
                                style: QuantTheme.tabularNumberStyle(
                                  color: QuantTheme.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'القيمة التقديرية:',
                                style: TextStyle(
                                  color: QuantTheme.muted,
                                  fontSize: 12.5,
                                ),
                              ),
                              Text(
                                '\$${holding.valueUsdt.toStringAsFixed(2)}',
                                textDirection: TextDirection.ltr,
                                style: QuantTheme.tabularNumberStyle(
                                  color: QuantTheme.amber,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 7,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'تحديد سريع:',
                          style: TextStyle(
                            color: QuantTheme.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        for (final pct in [25, 50, 75, 100])
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: isSubmitting
                                ? null
                                : () {
                                    final targetQty =
                                        holding.freeQty * (pct / 100.0);
                                    qtyController.text = targetQty
                                        .toStringAsFixed(6);
                                    setState(() => errorMsg = null);
                                  },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: QuantTheme.raised,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: QuantTheme.line),
                              ),
                              child: Text(
                                '$pct%',
                                textDirection: TextDirection.ltr,
                                style: QuantTheme.tabularNumberStyle(
                                  color: pct == 100
                                      ? QuantTheme.crimson
                                      : QuantTheme.textSecondary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    InfoExplainBox(
                      title: 'كمية البيع الفوري (${holding.asset})',
                      benefit: 'تحدد عدد الوحدات التي تريد بيعها وتحويلها فوراً إلى رصيد USDT.',
                      howToUse: 'اترك الرقم الافتراضي لبيع كامل الكمية المتاحة، أو أدخل نصف الكمية لجني ربح جزئي.',
                      accentColor: QuantTheme.crimson,
                      child: TextField(
                        controller: qtyController,
                        textDirection: TextDirection.ltr,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: QuantTheme.tabularNumberStyle(
                          color: QuantTheme.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                        decoration: InputDecoration(
                          labelText: 'الكمية المراد بيعها',
                          suffixText: holding.asset,
                          suffixStyle: const TextStyle(
                            color: QuantTheme.amber,
                            fontWeight: FontWeight.w700,
                          ),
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
                    backgroundColor: QuantTheme.crimson,
                    foregroundColor: Colors.white,
                    textStyle: const TextStyle(fontWeight: FontWeight.w800),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                  ),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final qty = double.tryParse(
                            qtyController.text.trim(),
                          );
                          if (qty == null ||
                              !qty.isFinite ||
                              qty <= 0 ||
                              qty > holding.freeQty) {
                            setState(() => errorMsg = 'أدخل كمية صحيحة للبيع');
                            return;
                          }
                          setState(() {
                            isSubmitting = true;
                            errorMsg = null;
                          });
                          try {
                            await api.executeSell(
                              symbol: holding.symbol,
                              requestId: requestId,
                              quantity: qty,
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            onOrderSuccess();
                          } catch (e) {
                            if (e is SellReconciliationException) {
                              if (ctx.mounted) Navigator.of(ctx).pop();
                              onOrderSuccess();
                              messenger?.showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'نتيجة البيع تحتاج مراجعة؛ لا تكرر البيع. احتفظ الخادم بحالة الأمر.',
                                  ),
                                ),
                              );
                              return;
                            }
                            if (ctx.mounted) {
                              setState(() {
                                isSubmitting = false;
                                errorMsg = e.toString().replaceFirst(
                                  'Exception: ',
                                  '',
                                );
                              });
                            }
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
                      : const Icon(Icons.check_rounded, size: 18),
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
  await Navigator.of(context, rootNavigator: true).push(route);
  await route.completed;
  qtyController.dispose();
}
