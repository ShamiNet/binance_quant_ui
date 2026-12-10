import 'package:flutter/material.dart';

import '../../models/portfolio_holding.dart';
import '../../services/quant_api_service.dart';
import '../info_explain_box.dart';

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
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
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
                      benefit: 'تحدد عدد الوحدات التي تريد بيعها وتحويلها فوراً إلى رصيد USDT.',
                      howToUse: 'اترك الرقم الافتراضي لبيع كامل الكمية المتاحة، أو أدخل نصف الكمية لجني ربح جزئي.',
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
                  onPressed: isSubmitting
                      ? null
                      : () => Navigator.of(ctx).pop(),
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
