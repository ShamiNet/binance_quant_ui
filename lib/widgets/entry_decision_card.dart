import 'package:flutter/material.dart';

String entryDecision(Map candidate, Map data, bool valid, String symbol) {
  if (!valid) return 'انتظر • لا يوجد قرار موثوق حتى تتحدث البيانات';
  final position = data['position'] as Map?;
  if (position?['symbol'] == symbol) {
    final mark = position?['mark'],
        stop = position?['stop_loss'],
        target = position?['take_profit_1'];
    if (mark is num && stop is num && mark <= stop) {
      return 'إدارة الخروج • بلغ السعر التقديري الوقف؛ تحقق من إغلاق الخادم';
    }
    if (mark is num && target is num && mark >= target) {
      return 'إدارة الخروج • بلغ السعر التقديري الهدف؛ تحقق من جني الأرباح';
    }
  }
  if (position != null) {
    return position['symbol'] == symbol
        ? 'إدارة الخروج • احتفظ بالحماية ولا تضف شراءً جديدًا'
        : 'انتظر • توجد صفقة افتراضية أخرى مفتوحة';
  }
  if (candidate['block_reason'] != null) return 'لا تدخل الآن • مانع تنفيذ نشط';
  final checks =
      (candidate['checks'] ?? candidate['entry_checks']) as List? ?? [];
  if (checks.isNotEmpty && checks.every((c) => c['passed'] == true)) {
    return 'دخول مشروط • اكتملت الشروط الفنية';
  }
  return 'انتظر • شروط الدخول لم تكتمل';
}

class EntryDecisionCard extends StatelessWidget {
  final Map candidate, data;
  final bool valid;
  final String symbol;
  const EntryDecisionCard({
    super.key,
    required this.candidate,
    required this.data,
    required this.valid,
    required this.symbol,
  });
  String number(dynamic value) => value is num && value.isFinite
      ? value.toStringAsFixed(value.abs() < 10 ? 6 : 4)
      : '—';
  @override
  Widget build(BuildContext context) {
    final title = entryDecision(candidate, data, valid, symbol);
    final checks =
        (candidate['checks'] ?? candidate['entry_checks']) as List? ?? [];
    final pending = checks.where((c) => c['passed'] != true).toList();
    final reference =
        candidate['reference_entry_price'] ??
        candidate['entry_price'] ??
        candidate['price'];
    final low =
        candidate['allowed_entry_low'] ??
        (reference is num ? reference * .997 : null);
    final high =
        candidate['allowed_entry_high'] ??
        (reference is num ? reference * 1.003 : null);
    final position = data['position'] as Map?;
    final active = position?['symbol'] == symbol ? position : null;
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(
          color: !valid
              ? Colors.grey
              : candidate['block_reason'] != null
              ? Colors.orange
              : Colors.teal,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          if (valid) ...[
            Text(
              candidate['market_ask'] is num
                  ? 'سعر الطلب وقت الفحص: ${number(candidate['market_ask'])} USDT'
                  : 'مرجع آخر شمعة مغلقة: ${number(reference)} USDT',
            ),
            if (candidate['block_reason'] != null)
              Text('السبب: ${candidate['block_reason']}'),
            if (pending.isNotEmpty && active == null)
              Text(
                'قبل الدخول: ${pending.take(2).map((c) => c['detail']).join(' • ')}',
              ),
            if (active == null)
              Text(
                'نطاق شرط السعر ±0.3%: ${number(low)} – ${number(high)} USDT • لا تطارد الحركة',
              ),
            Text(
              'الدخول ${number(active?['entry_price'] ?? reference)} • الوقف ${number(active?['stop_loss'] ?? candidate['stop_loss'])} • الهدف ${number(active?['take_profit_1'] ?? candidate['take_profit_1'])}',
            ),
            if (candidate['take_profit_2'] is num)
              Text(
                'الهدف الثاني المرجعي: ${number(candidate['take_profit_2'])}',
              ),
            if (active != null)
              Text(
                'التقييم الحالي ${number(active['mark'])} • العائم ${number(active['unrealized_pnl'])} USDT. الخروج الافتراضي وفق وقف التجربة وهدفها وحدّ الوقت.',
              ),
            if (active == null && pending.isEmpty)
              const Text(
                'بعد تحقق السعر يلزم فحص السيولة والرسوم والمخاطرة على الخادم؛ اكتمال الشريط وحده لا يكفي.',
              ),
            if (data['auto_paper'] != true)
              const Text(
                'التنفيذ الافتراضي متوقف؛ العرض للمساعدة في القرار فقط.',
              ),
          ],
        ],
      ),
    );
  }
}
