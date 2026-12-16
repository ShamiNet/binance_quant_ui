import 'package:flutter/material.dart';

import '../../quant_theme.dart';
import '../info_explain_box.dart';

class AccountSelectionHeader extends StatelessWidget {
  final bool mainAccount, loading;
  final String? balance, error;
  final ValueChanged<bool> onChanged;
  const AccountSelectionHeader({super.key, required this.mainAccount,
    required this.loading, required this.balance, required this.onChanged, this.error});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: QuantTheme.pillBadgeDecoration(mainAccount ? QuantTheme.cyan : QuantTheme.amber),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(height: 27, child: DropdownButton<bool>(
        value: mainAccount, underline: const SizedBox(), isDense: true,
        style: const TextStyle(fontSize: 12, color: QuantTheme.textPrimary, fontWeight: FontWeight.w700),
        icon: const Icon(Icons.swap_horiz, size: 20),
        items: const [
          DropdownMenuItem(value: false, child: Text('Testnet • تجريبي')),
          DropdownMenuItem(value: true, child: Text('الأساسي • قراءة فقط')),
        ],
        onChanged: (value) { if (value != null) onChanged(value); },
      )),
      const SizedBox(width: 6),
      Tooltip(message: error ?? 'رصيد USDT المتاح في Spot للحساب المختار، وليس إجمالي قيمة المحفظة.',
        child: Text(loading ? 'جارٍ قراءة الرصيد…' : balance != null ? '$balance USDT' : error != null ? 'الرصيد غير متاح' : '— USDT',
          style: QuantTheme.tabularNumberStyle(fontSize: 12, fontWeight: FontWeight.w700,
            color: error != null ? QuantTheme.crimson : QuantTheme.textPrimary))),
    ]),
  );
}

class ExplainModeSwitch extends StatelessWidget {
  const ExplainModeSwitch({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ExplainModeController.switchEnabled,
        ExplainModeController.ctrlHeld,
      ]),
      builder: (context, _) {
        final active = ExplainModeController.isActive;
        if (compact) {
          return Container(
            decoration: BoxDecoration(
              color: active
                  ? QuantTheme.cyan.withValues(alpha: 0.16)
                  : QuantTheme.raised,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: active
                    ? QuantTheme.cyan.withValues(alpha: 0.6)
                    : QuantTheme.line,
              ),
            ),
            child: IconButton(
              tooltip: 'تبديل وضع الشرح (Ctrl)',
              isSelected: ExplainModeController.switchEnabled.value,
              onPressed: () => ExplainModeController.switchEnabled.value =
                  !ExplainModeController.switchEnabled.value,
              icon: Icon(
                Icons.help_outline_rounded,
                size: 19,
                color: active ? QuantTheme.cyan : QuantTheme.textSecondary,
              ),
            ),
          );
        }

        return Tooltip(
          message:
              'فعّل هذا المفتاح أو اضغط مطولاً على زر Ctrl في لوحة المفاتيح لعرض شرح مفصل لأي قسم أو زر عند تمرير الماوس عليه.',
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 2),
            decoration: BoxDecoration(
              color: active
                  ? QuantTheme.cyan.withValues(alpha: 0.14)
                  : QuantTheme.raised,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: active
                    ? QuantTheme.cyan.withValues(alpha: 0.65)
                    : QuantTheme.line,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.help_outline_rounded,
                  size: 16,
                  color: active ? QuantTheme.cyan : QuantTheme.muted,
                ),
                const SizedBox(width: 6),
                Text(
                  active ? 'وضع الشرح: نشط' : 'وضع الشرح (Ctrl)',
                  style: TextStyle(
                    color: active ? QuantTheme.cyan : QuantTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  height: 28,
                  child: Switch(
                    value: ExplainModeController.switchEnabled.value,
                    onChanged: (val) {
                      ExplainModeController.switchEnabled.value = val;
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ServerStatusBadge extends StatelessWidget {
  final bool isServerOnline;

  const ServerStatusBadge({super.key, required this.isServerOnline});

  @override
  Widget build(BuildContext context) {
    final accent = isServerOnline ? QuantTheme.emerald : QuantTheme.crimson;
    return InfoExplainBox(
      title: 'حالة الاتصال بالخادم الكمي (FastAPI Server)',
      benefit:
          'يوضح ما إذا كان محرك التحليل والذكاء الاصطناعي في الخلفية متصلاً وجاهزاً.',
      howToUse:
          'يجب أن يكون باللون الأخضر لتعمل الفحوصات وأوامر الشراء والبيع.',
      accentColor: accent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: QuantTheme.pillBadgeDecoration(
          accent,
          fillAlpha: 0.12,
          borderAlpha: 0.45,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: accent,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.7),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 7),
            Text(
              isServerOnline ? 'الخادم متصل' : 'الخادم غير متصل',
              style: TextStyle(
                color: accent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TestnetBalanceBadge extends StatelessWidget {
  final bool isLoadingBalance;
  final double? testnetBalance;

  const TestnetBalanceBadge({
    super.key,
    required this.isLoadingBalance,
    required this.testnetBalance,
  });

  @override
  Widget build(BuildContext context) {
    return InfoExplainBox(
      title: 'رصيد الكاش المتاح في محفظة التجربة (USDT)',
      benefit:
          'يعرض رصيد الدولار الرقمي الحر المتاح لفتح صفقات شراء جديدة على شبكة Testnet.',
      howToUse:
          'تعتمد عليه حاسبة حجم المركز لتحديد مبلغ الشراء المناسب دون مخاطرة زائدة.',
      accentColor: QuantTheme.amber,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              QuantTheme.raised,
              QuantTheme.amber.withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: QuantTheme.amber.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.account_balance_wallet_rounded,
              size: 15,
              color: QuantTheme.amber,
            ),
            const SizedBox(width: 7),
            Text(
              isLoadingBalance
                  ? 'جاري القراءة...'
                  : testnetBalance != null
                      ? 'Testnet: ${testnetBalance!.toStringAsFixed(2)} USDT'
                      : 'Testnet: --',
              style: QuantTheme.tabularNumberStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: QuantTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DashboardStatusBanner extends StatelessWidget {
  final String message;
  final bool aiModelLoaded;
  final double? appliedThresholdPct;

  const DashboardStatusBanner({
    super.key,
    required this.message,
    required this.aiModelLoaded,
    required this.appliedThresholdPct,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 2),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: QuantTheme.raised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: QuantTheme.cyan.withValues(alpha: 0.32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: QuantTheme.amber.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.bolt_rounded,
              color: QuantTheme.amber,
              size: 17,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: QuantTheme.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (aiModelLoaded) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: QuantTheme.pillBadgeDecoration(
                QuantTheme.emerald,
                radius: 8,
                fillAlpha: 0.14,
                borderAlpha: 0.4,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.psychology_rounded,
                    size: 14,
                    color: QuantTheme.emerald,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    appliedThresholdPct != null
                        ? 'نموذج AI نشط (${appliedThresholdPct!.toStringAsFixed(1)}%)'
                        : 'نموذج AI نشط',
                    style: QuantTheme.tabularNumberStyle(
                      color: QuantTheme.emerald,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class HistoryHeaderBanner extends StatelessWidget {
  final int signalsCount;
  final VoidCallback onRefreshPressed;

  const HistoryHeaderBanner({
    super.key,
    required this.signalsCount,
    required this.onRefreshPressed,
  });

  @override
  Widget build(BuildContext context) {
    return InfoExplainBox(
      title: 'سجل الإشارات المحفوظة (Signals Archive)',
      benefit:
          'يحفظ تلقائياً جميع فرص الشراء التي رصدها الماسح الفوري في قاعدة البيانات المحلية للرجوع إليها.',
      howToUse:
          'يمكنك مراجعة الصفقات السابقة أو تنفيذ شراء مباشر لأي إشارة حديثة ما زالت عند سعر الدخول.',
      accentColor: QuantTheme.amber,
      showHelpIcon: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: QuantTheme.glassCardDecoration(radius: 13),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: QuantTheme.amber.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: QuantTheme.amber.withValues(alpha: 0.35),
                ),
              ),
              child: const Icon(
                Icons.history_edu_rounded,
                color: QuantTheme.amber,
                size: 19,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'سجل الفرص التاريخية المرصودة',
                    style: TextStyle(
                      color: QuantTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: QuantTheme.pillBadgeDecoration(QuantTheme.cyan),
                    child: Text(
                      '$signalsCount إشارة محفوظة',
                      style: QuantTheme.tabularNumberStyle(
                        color: QuantTheme.cyan,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: onRefreshPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: QuantTheme.amber,
                side: BorderSide(
                  color: QuantTheme.amber.withValues(alpha: 0.45),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text(
                'تحديث السجل',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
