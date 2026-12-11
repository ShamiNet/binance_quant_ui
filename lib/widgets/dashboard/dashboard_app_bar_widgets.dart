import 'package:flutter/material.dart';

import '../info_explain_box.dart';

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
          return IconButton(
            tooltip: 'تبديل وضع الشرح (Ctrl)',
            isSelected: ExplainModeController.switchEnabled.value,
            onPressed: () => ExplainModeController.switchEnabled.value =
                !ExplainModeController.switchEnabled.value,
            icon: Icon(
              Icons.help_outline,
              color: active ? Colors.cyanAccent : Colors.white70,
            ),
          );
        }
        return Tooltip(
          message: 'فعّل هذا المفتاح أو اضغط مطولاً على زر Ctrl في لوحة المفاتيح لعرض شرح مفصل لأي قسم أو زر عند تمرير الماوس عليه.',
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: active
                  ? Colors.cyanAccent.withValues(alpha: 0.18)
                  : const Color.fromARGB(255, 25, 42, 61),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: active ? Colors.cyanAccent : Colors.white24,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.help_outline,
                  size: 16,
                  color: active ? Colors.cyanAccent : Colors.white70,
                ),
                const SizedBox(width: 6),
                Text(
                  active ? 'وضع الشرح: نشط' : 'وضع الشرح (Ctrl)',
                  style: TextStyle(
                    color: active ? Colors.cyanAccent : Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 4),
                SizedBox(
                  height: 28,
                  child: Switch(
                    value: ExplainModeController.switchEnabled.value,
                    activeThumbColor: Colors.cyanAccent,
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
    return InfoExplainBox(
      title: 'حالة الاتصال بالخادم الكمي (FastAPI Server)',
      benefit: 'يوضح ما إذا كان محرك التحليل والذكاء الاصطناعي في الخلفية متصلاً وجاهزاً.',
      howToUse:
          'يجب أن يكون باللون الأخضر لتعمل الفحوصات وأوامر الشراء والبيع.',
      accentColor: isServerOnline ? Colors.greenAccent : Colors.redAccent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isServerOnline
              ? Colors.green.withValues(alpha: 0.15)
              : Colors.red.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isServerOnline ? Colors.greenAccent : Colors.redAccent,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.circle,
              size: 10,
              color: isServerOnline ? Colors.greenAccent : Colors.redAccent,
            ),
            const SizedBox(width: 6),
            Text(
              isServerOnline ? 'الخادم متصل' : 'الخادم غير متصل',
              style: TextStyle(
                color: isServerOnline ? Colors.greenAccent : Colors.redAccent,
                fontSize: 12,
                fontWeight: FontWeight.bold,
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
      benefit: 'يعرض رصيد الدولار الرقمي الحر المتاح لفتح صفقات شراء جديدة على شبكة Testnet.',
      howToUse: 'تعتمد عليه حاسبة حجم المركز لتحديد مبلغ الشراء المناسب دون مخاطرة زائدة.',
      accentColor: const Color.fromARGB(255, 243, 192, 91),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 25, 42, 61),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color.fromARGB(
              255,
              243,
              192,
              91,
            ).withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.account_balance_wallet,
              size: 16,
              color: Color.fromARGB(255, 243, 192, 91),
            ),
            const SizedBox(width: 6),
            Text(
              isLoadingBalance
                  ? 'جاري القراءة...'
                  : testnetBalance != null
                  ? 'Testnet: ${testnetBalance!.toStringAsFixed(2)} USDT'
                  : 'Testnet: --',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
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
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 25, 42, 61),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color.fromARGB(255, 43, 65, 85)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline,
            color: Color.fromARGB(255, 243, 192, 91),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: const TextStyle(color: Colors.white)),
          ),
          if (aiModelLoaded)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.teal.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                appliedThresholdPct != null
                    ? 'نموذج AI نشط (${appliedThresholdPct!.toStringAsFixed(1)}%)'
                    : 'نموذج AI نشط',
                style: const TextStyle(color: Colors.tealAccent, fontSize: 12),
              ),
            ),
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
      benefit: 'يحفظ تلقائياً جميع فرص الشراء التي رصدها الماسح الفوري في قاعدة البيانات المحلية للرجوع إليها.',
      howToUse: 'يمكنك مراجعة الصفقات السابقة أو تنفيذ شراء مباشر لأي إشارة حديثة ما زالت عند سعر الدخول.',
      accentColor: Colors.amberAccent,
      showHelpIcon: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 19, 32, 49),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.history_edu,
              color: Color.fromARGB(255, 243, 192, 91),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'سجل الفرص التاريخية المرصودة ($signalsCount إشارة محفوظة في قاعدة البيانات)',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: onRefreshPressed,
              icon: const Icon(
                Icons.refresh,
                size: 16,
                color: Colors.amberAccent,
              ),
              label: const Text(
                'تحديث السجل',
                style: TextStyle(color: Colors.amberAccent, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
