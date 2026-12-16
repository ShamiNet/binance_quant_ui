import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/models/protection_report.dart';

void main() {
  test('legacy running guard remains explicitly incomplete; stopped guard is distinct', () {
    expect(protectionWarning({'guard_enabled': true, 'is_running': true}), contains('بيانات مراجعة الأوامر غير متاحة'));
    expect(protectionWarning({'guard_enabled': true, 'is_running': false, 'protection_alerts': []}), contains('لم يؤكد الخادم تشغيل'));
    expect(protectionWarning({'guard_enabled': true, 'is_running': true, 'protection_alerts': []}), isNull);
  });
  test('missing or pending guard cannot imply protection', () {
    expect(protectionWarning({}), isNotNull);
    expect(protectionWarning({'protection_alerts': [{'symbol': 'BTC/USDT'}]}),
        contains('BTC/USDT'));
    expect(confirmedProtection({'status': 'filled'}), isFalse);
    expect(confirmedProtection({
      'status': 'filled',
      'protection_status': 'registered',
      'protection_audit_status': 'recorded',
    }), isTrue);
  });
}
