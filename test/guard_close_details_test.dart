import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/models/guard_status.dart';
import 'package:binance_quant_ui/widgets/portfolio/guard_close_details_dialog.dart';

void main() {
  testWidgets('Arabic close details isolate date time and symbol directions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 736);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final log = GuardExecutionLog.fromJson({
      'symbol': 'SOL/USDT',
      'time': '2026-12-13T08:59:22',
      'exit_price': 57.86,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GuardCloseDetailsDialog(log: log)),
      ),
    );
    expect(find.text('2026-12-13'), findsOneWidget);
    expect(find.text('08:59:22'), findsOneWidget);
    expect(find.text('UTC'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('التاريخ'))),
      TextDirection.rtl,
    );
    expect(
      tester.widget<EditableText>(find.text('08:59:22')).textDirection,
      TextDirection.ltr,
    );
    expect(find.text('غير متاح لهذا الإغلاق القديم'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('explicit timestamp offset is normalized consistently to UTC', () {
    final parsed = GuardCloseDetailsDialog.timestamp(
      '2026-12-13T08:59:22+03:30',
    )!;
    expect(parsed.hour, 5);
    expect(parsed.minute, 29);
  });
  testWidgets('verified net costs are shown without labelling old gross profit as net', (tester) async {
    final log = GuardExecutionLog.fromJson({
      'symbol': 'BTC/USDT', 'time': '2026-12-16T08:00:00Z',
      'pnl_basis': 'net_verified_costs', 'net_pnl_usdt': -0.1234,
    });
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: GuardCloseDetailsDialog(log: log))));
    expect(find.text('صافي الربح والخسارة بعد التكاليف المسجلة'), findsOneWidget);
    expect(find.text('-0.1234 USDT'), findsOneWidget);
    expect(find.textContaining('صافي الربح غير مؤكد'), findsNothing);
  });
}
