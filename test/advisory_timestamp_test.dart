import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/widgets/inspection/inspection_formatters.dart';
void main(){test('never invents date for legacy clock-only advisory',(){
 expect(advisoryTimestampForRequest('18:06:38'),isNull);
 expect(advisoryTimestampForRequest(null),isNull);
 expect(advisoryTimestampForRequest('2026-12-15T18:06:38+00:00'),'2026-12-15T18:06:38.000Z');
});}
