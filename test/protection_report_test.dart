import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/models/protection_report.dart';

void main() {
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
