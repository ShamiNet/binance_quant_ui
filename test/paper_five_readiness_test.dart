import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/widgets/paper_five_readiness.dart';

void main() {
  testWidgets('readiness shows actual checks and hides stale progress', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final at = DateTime.now().toUtc();
    final data = <String, dynamic>{
      'server_now_ms': at.millisecondsSinceEpoch,
      'next_candle_close_ms': at.millisecondsSinceEpoch + 60000,
      'monitoring': true,
      'auto_paper': true,
      'candidates': {
        'BTC/USDT': {
          'at': at.toIso8601String(),
          'readiness_pct': 80,
          'checks': [
            {'passed': false, 'label': 'الحجم', 'detail': 'انتظار تأكيد الحجم'},
          ],
          'block_reason': 'فارق الأسعار مرتفع',
        },
      },
    };
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PaperFiveReadiness(data: data, compact: false),
          ),
        ),
      ),
    );
    expect(find.text('BTC/USDT • 80.0% تقدّم فني'), findsOneWidget);
    expect(find.textContaining('انتظار تأكيد الحجم'), findsWidgets);
    expect(find.textContaining('فارق الأسعار مرتفع'), findsWidgets);
    final staleData = Map<String, dynamic>.from(data)
      ..['server_now_ms'] = at.millisecondsSinceEpoch + 46000;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PaperFiveReadiness(data: staleData, compact: false),
          ),
        ),
      ),
    );
    expect(find.text('BTC/USDT • 80.0% تقدّم فني'), findsNothing);
    expect(
      tester
          .widgetList<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator),
          )
          .every((w) => w.value == 0),
      isTrue,
    );
    await tester.pumpWidget(const SizedBox());
  });
}
