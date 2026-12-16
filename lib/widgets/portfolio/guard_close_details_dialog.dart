import 'package:flutter/material.dart';

import '../../models/guard_status.dart';
import '../../quant_theme.dart';
import '../inspection/inspection_formatters.dart';

class GuardCloseDetailsDialog extends StatelessWidget {
  final GuardExecutionLog log;
  const GuardCloseDetailsDialog({super.key, required this.log});

  static DateTime? timestamp(String raw) {
    final zoned = RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(raw);
    return DateTime.tryParse(zoned ? raw : '${raw}Z')?.toUtc();
  }

  String _date(DateTime? date) => date == null
      ? 'غير متاح'
      : '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  String _time(DateTime? date) => date == null
      ? 'غير متاح'
      : '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}';
  String _price(dynamic value) => value is num && value.isFinite && value > 0
      ? formatCryptoPrice(value.toDouble())
      : 'غير متاح';

  Widget _row(String label, String value, {bool ltr = true}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: QuantTheme.muted)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: SelectableText(
            value,
            textDirection: ltr && value != 'غير متاح'
                ? TextDirection.ltr
                : TextDirection.rtl,
            textAlign: TextAlign.start,
            style: const TextStyle(color: QuantTheme.textPrimary),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final evidence = log.evidence;
    final net = evidence['net_pnl_usdt'];
    final verifiedNet = evidence['pnl_basis'] == 'net_verified_costs' &&
        net is num && net.isFinite;
    final date = timestamp(log.time);
    final history = evidence['stop_history'] is List
        ? evidence['stop_history'] as List
        : const [];
    const reasons = {
      'INITIAL': 'الوقف الأولي',
      'TRAILING': 'وقف متحرك',
      'BREAK_EVEN': 'تأمين الدخول',
    };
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
            const Expanded(
              child: Text(
                'تفاصيل الإغلاق',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              log.symbol,
              textDirection: TextDirection.ltr,
              style: const TextStyle(color: QuantTheme.cyan, fontSize: 17),
            ),
          ],
        ),
        content: SizedBox(
          width: 540,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _row('التاريخ', _date(date)),
                _row('الوقت', _time(date)),
                _row('المنطقة الزمنية', 'UTC'),
                const Divider(color: QuantTheme.line),
                _row('سعر التنفيذ', _price(log.exitPrice)),
                _row('سعر تفعيل الإغلاق', _price(evidence['trigger_price'])),
                _row('أعلى سعر مرصود', _price(evidence['highest_price'])),
                _row('الوقف عند الإغلاق', _price(evidence['stop_loss'])),
                const SizedBox(height: 8),
                if (verifiedNet)
                  _row('صافي الربح والخسارة بعد التكاليف المسجلة',
                      '${net.toStringAsFixed(4)} USDT')
                else
                  const Text(
                    'صافي الربح غير مؤكد؛ بيانات الرسوم غير مكتملة لهذا الإغلاق',
                    style: TextStyle(color: QuantTheme.muted),
                  ),
                const SizedBox(height: 14),
                const Text(
                  'تغيّرات الوقف',
                  style: TextStyle(
                    color: QuantTheme.cyan,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (history.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('غير متاح لهذا الإغلاق القديم'),
                  ),
                for (final item in history.whereType<Map>()) ...[
                  const Divider(color: QuantTheme.line),
                  _row(
                    'التاريخ',
                    _date(timestamp(item['time']?.toString() ?? '')),
                  ),
                  _row(
                    'الوقت (UTC)',
                    _time(timestamp(item['time']?.toString() ?? '')),
                  ),
                  _row(
                    'السبب',
                    reasons[item['reason']] ??
                        item['reason']?.toString() ??
                        'غير متاح',
                    ltr: false,
                  ),
                  _row('الوقف السابق', _price(item['old_stop'])),
                  _row('الوقف الجديد', _price(item['new_stop'])),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }
}
