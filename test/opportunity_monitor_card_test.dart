import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/widgets/opportunity_monitor_card.dart';
import 'package:binance_quant_ui/widgets/entry_decision_card.dart';
import 'package:binance_quant_ui/quant_theme.dart';

void main() {
  Map<String, dynamic> frame(DateTime at) => {
    'server_now_ms': at.millisecondsSinceEpoch,
    'monitoring': true,
    'auto_paper': false,
    'candidates': {
      for (final symbol in ['BTC/USDT', 'ETH/USDT', 'SOL/USDT'])
        symbol: {
          'at': at.toIso8601String(),
          'technical_progress_pct': 63.47,
          'price': 100,
          'stop_loss': 98,
          'take_profit_1': 104,
          'checks': [
            {'passed': false, 'label': 'الحجم', 'detail': 'انتظار تأكيد الحجم'},
          ],
          if (symbol == 'ETH/USDT') 'block_reason': 'فارق الأسعار مرتفع',
        },
    },
  };
  testWidgets('rebound rows use their own wallet and fail closed independently', (tester) async {
    final at = DateTime.now().toUtc();
    final normal = frame(at);
    final rebound = frame(at);
    for (final c in (rebound['candidates'] as Map).values) {
      c['technical_progress_pct'] = 28.57;
    }
    Widget monitor(bool failed) => MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: OpportunityMonitorCard(data: {false: normal, true: normal},
        showRebound: true, reboundData: rebound, reboundFailed: failed))));
    await tester.pumpWidget(monitor(false));
    expect(find.byType(LinearProgressIndicator), findsNWidgets(9));
    expect(find.text('3m'), findsNWidgets(3));
    expect(find.text('28.6%'), findsNWidgets(3));
    expect(find.text('63.5%'), findsNWidgets(6));
    await tester.pumpWidget(monitor(true));
    await tester.pump();
    expect(find.text('—'), findsNWidgets(3));
    expect(find.text('63.5%'), findsNWidgets(6));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'one narrow card contains six compact rows; decision is shown only on tap',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final at = DateTime.now().toUtc();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: OpportunityMonitorCard(
                data: {false: frame(at), true: frame(at)},
              ),
            ),
          ),
        ),
      );
      expect(find.byType(Card), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNWidgets(6));
      expect(find.text('5m'), findsNWidgets(3));
      expect(find.text('15m'), findsNWidgets(3));
      expect(find.text('63.5%'), findsNWidgets(6));
      expect(find.byType(EntryDecisionCard), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('opportunity-ETH/USDT-true')));
      await tester.pumpAndSettle();
      expect(find.byType(EntryDecisionCard), findsOneWidget);
      expect(find.textContaining('فارق الأسعار مرتفع'), findsWidgets);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('stale percentages become unavailable and never remain green', (
    tester,
  ) async {
    final at = DateTime.now().toUtc();
    final data = frame(at)
      ..['server_now_ms'] = at.millisecondsSinceEpoch + 46000;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: OpportunityMonitorCard(data: {true: data}),
          ),
        ),
      ),
    );
    expect(find.text('—'), findsNWidgets(3));
    expect(
      tester
          .widgetList<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator),
          )
          .every((w) => w.value == 0 && w.color == Colors.grey),
      isTrue,
    );
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('bar fill follows its percentage on a dark track with distinct progress colors', (tester) async {
    final data = frame(DateTime.now().toUtc());
    final candidates = data['candidates'] as Map;
    for (final entry in {'BTC/USDT': 42.9, 'ETH/USDT': 84.5, 'SOL/USDT': 100.0}.entries) {
      final candidate = candidates[entry.key] as Map;
      candidate.remove('block_reason');
      candidate['technical_progress_pct'] = entry.value;
      candidate['checks'] = [{'passed': entry.value == 100}];
    }
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: OpportunityMonitorCard(data: {true: data}))));
    final bars = tester.widgetList<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).toList();
    expect(bars.map((bar) => bar.value), [0.429, 0.845, 1.0]);
    expect(bars.every((bar) => bar.backgroundColor == QuantTheme.background), isTrue);
    expect(bars[0].color, isNot(bars[1].color));
    expect(bars[1].color, isNot(Colors.greenAccent));
    expect(bars[2].color, Colors.greenAccent);
    await tester.pumpWidget(const SizedBox());
  });
}
