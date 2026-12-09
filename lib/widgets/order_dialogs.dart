import 'package:flutter/material.dart';
import '../models/portfolio_holding.dart';
import '../models/spot_signal.dart';
import '../services/quant_api_service.dart';

Future<void> showBuyConfirmationDialog({
  required BuildContext context,
  required QuantApiService api,
  required SpotSignal signal,
  required Future<void> Function() onOrderSuccess,
}) async {
  final amountController = TextEditingController(text: '55');
  bool isExecuting = false;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: const Color(0xFF1A2232),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFF2E3B52)),
              ),
              title: Row(
                children: [
                  const Icon(Icons.verified_user, color: Color(0xFF00C853)),
                  const SizedBox(width: 8),
                  Text(
                    'تأكيد شراء فوري (${signal.symbol})',
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                  ),
                ],
              ),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'التنفيذ مقيد بحساب التجربة الفوري (Spot Testnet Only) دون أي رافعة مالية.',
                      style: TextStyle(color: Colors.amberAccent, fontSize: 13),
                    ),
                    const SizedBox(height: 14),
                    _dialogInfoRow('سعر الدخول المرجعي:', '${signal.entryPrice} USDT'),
                    _dialogInfoRow(
                      'وقف الخسارة (SL):',
                      '${signal.stopLoss.toStringAsFixed(4)} (-${signal.riskPct.toStringAsFixed(2)}%)',
                    ),
                    _dialogInfoRow(
                      'الهدف الأول (TP1):',
                      '${signal.takeProfit1.toStringAsFixed(4)} (+${signal.rewardPct.toStringAsFixed(2)}%)',
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'مبلغ الشراء (USDT التجريبي)',
                        labelStyle: const TextStyle(color: Colors.white70),
                        filled: true,
                        fillColor: const Color(0xFF111722),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isExecuting ? null : () => Navigator.of(ctx).pop(),
                  child: const Text('إلغاء', style: TextStyle(color: Colors.white70)),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00C853),
                    foregroundColor: Colors.black,
                  ),
                  onPressed: isExecuting
                      ? null
                      : () async {
                          final amount = double.tryParse(amountController.text.trim());
                          if (amount == null || amount <= 10) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('يرجى إدخال مبلغ أكبر من 10 USDT'),
                              ),
                            );
                            return;
                          }

                          setDialogState(() => isExecuting = true);
                          try {
                            final res = await api.executeTestnetBuy(
                              symbol: signal.symbol,
                              usdtAmount: amount,
                            );
                            if (!context.mounted) return;
                            Navigator.of(ctx).pop();
                            await onOrderSuccess();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: const Color(0xFF00C853),
                                content: Text(
                                  'تم الشراء بنجاح! رقم الأمر: ${res['order_id']} \vert{} الكمية: ${res['filled_qty']}',
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() => isExecuting = false);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: Colors.redAccent,
                                content: Text('فشل التنفيذ: $e'),
                              ),
                            );
                          }
                        },
                  icon: isExecuting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                        )
                      : const Icon(Icons.check_circle),
                  label: Text(isExecuting ? 'جاري التنفيذ...' : 'تأكيد الشراء الآن'),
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
  required Future<void> Function() onOrderSuccess,
}) async {
  final qtyController = TextEditingController(text: holding.freeQty.toString());
  bool isExecuting = false;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          final enteredQty = double.tryParse(qtyController.text.trim()) ?? 0.0;
          final estimatedUsdt = enteredQty * holding.currentPrice;

          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: const Color(0xFF1A2232),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFF2E3B52)),
              ),
              title: Row(
                children: [
                  const Icon(Icons.sell, color: Colors.orangeAccent),
                  const SizedBox(width: 8),
                  Text(
                    'تأكيد بيع فوري (${holding.symbol})',
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                  ),
                ],
              ),
              content: SizedBox(
                width: 430,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'سيتم بيع الكمية المحددة بسعر السوق الفوري وتحويلها إلى USDT في محفظة Testnet.',
                      style: TextStyle(color: Colors.amberAccent, fontSize: 13),
                    ),
                    const SizedBox(height: 14),
                    _dialogInfoRow('الرصيد المتاح للبيع:', '${holding.freeQty}${holding.asset}'),
                    _dialogInfoRow('السعر اللحظي:', '${holding.currentPrice} USDT'),
                    _dialogInfoRow('العائد التقديري:', '${estimatedUsdt.toStringAsFixed(2)} USDT'),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _pctButton('25%', () {
                          setDialogState(() {
                            qtyController.text = (holding.freeQty * 0.25).toStringAsFixed(6);
                          });
                        }),
                        _pctButton('50%', () {
                          setDialogState(() {
                            qtyController.text = (holding.freeQty * 0.50).toStringAsFixed(6);
                          });
                        }),
                        _pctButton('75%', () {
                          setDialogState(() {
                            qtyController.text = (holding.freeQty * 0.75).toStringAsFixed(6);
                          });
                        }),
                        _pctButton('100% (الكل)', () {
                          setDialogState(() {
                            qtyController.text = holding.freeQty.toString();
                          });
                        }),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: qtyController,
                      onChanged: (_) => setDialogState(() {}),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'الكمية المراد بيعها (${holding.asset})',
                        labelStyle: const TextStyle(color: Colors.white70),
                        filled: true,
                        fillColor: const Color(0xFF111722),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isExecuting ? null : () => Navigator.of(ctx).pop(),
                  child: const Text('إلغاء', style: TextStyle(color: Colors.white70)),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orangeAccent,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: isExecuting
                      ? null
                      : () async {
                          final qty = double.tryParse(qtyController.text.trim());
                          if (qty == null || qty <= 0 || qty > holding.freeQty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('يرجى إدخال كمية صحيحة ضمن الرصيد المتاح'),
                              ),
                            );
                            return;
                          }

                          setDialogState(() => isExecuting = true);
                          try {
                            final res = await api.executeTestnetSell(
                              symbol: holding.symbol,
                              quantity: qty,
                            );
                            if (!context.mounted) return;
                            Navigator.of(ctx).pop();
                            await onOrderSuccess();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: Colors.orangeAccent,
                                content: Text(
                                  'تم البيع بنجاح! العائد: ${res['received_usdt']} USDT (أمر #${res['order_id']})',
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            );
                          } catch (e) {
                            setDialogState(() => isExecuting = false);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: Colors.redAccent,
                                content: Text('فشل تنفيذ البيع: $e'),
                              ),
                            );
                          }
                        },
                  icon: isExecuting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                        )
                      : const Icon(Icons.check_circle),
                  label: Text(isExecuting ? 'جاري البيع...' : 'تأكيد البيع الآن'),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Widget _pctButton(String label, VoidCallback onTap) {
  return OutlinedButton(
    style: OutlinedButton.styleFrom(
      foregroundColor: const Color(0xFFF0B90B),
      side: const BorderSide(color: Color(0xFF2E3B52)),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    onPressed: onTap,
    child: Text(label, style: const TextStyle(fontSize: 12)),
  );
}

Widget _dialogInfoRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70)),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ],
    ),
  );
}