String? protectionWarning(Map<String, dynamic> report) {
  final alerts = report['protection_alerts'];
  if (alerts is List && alerts.isNotEmpty) {
    final symbols = alerts.whereType<Map>().map((a) => a['symbol']).join('، ');
    return 'راجع أوامر $symbols قبل أي شراء جديد. لم يكتمل تأكيد التنفيذ أو الحماية.';
  }
  if (report['guard_enabled'] == false) return 'مراقب الحماية معطّل';
  if (report['is_running'] != true || alerts is! List) {
    return 'تعذّر التحقق من حالة الحماية';
  }
  return null;
}

bool confirmedProtection(Map<String, dynamic> result) =>
    result['status'] == 'filled' &&
    result['protection_status'] == 'registered' &&
    result['protection_audit_status'] == 'recorded';
