String? protectionWarning(Map<String, dynamic> report) {
  final alerts = report['protection_alerts'];
  if (alerts is List && alerts.isNotEmpty) {
    final symbols = alerts.whereType<Map>().map((a) => a['symbol']).join('، ');
    return 'راجع أوامر $symbols قبل أي شراء جديد. لم يكتمل تأكيد التنفيذ أو الحماية.';
  }
  if (report['guard_enabled'] == false) return 'مراقب الحماية معطّل';
  if (report.isEmpty) {
    return 'تعذّر التحقق من حالة الحماية';
  }
  if (report['is_running'] != true) {
    return 'لم يؤكد الخادم تشغيل مراقب الحماية؛ راجع حالة الخدمة.';
  }
  if (alerts is! List) {
    return 'مراقب الحماية يعمل بحسب الخادم، لكن بيانات مراجعة الأوامر غير متاحة؛ يلزم تحديث الخادم لتأكيد الحالة كاملة.';
  }
  return null;
}

bool confirmedProtection(Map<String, dynamic> result) =>
    result['status'] == 'filled' &&
    result['protection_status'] == 'registered' &&
    result['protection_audit_status'] == 'recorded';
