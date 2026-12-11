import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:binance_quant_ui/widgets/portfolio/guarded_position_card.dart';
import 'package:binance_quant_ui/widgets/portfolio/guard_summary_bar.dart';
import 'package:binance_quant_ui/models/guard_status.dart';

Map<String, dynamic> position() => {
  'symbol': 'SOL/USDT',
  'quantity': 0.5,
  'entry_price': 80,
  'initial_stop_loss': 72,
  'stop_loss': 84,
  'take_profit_1': 96,
  'take_profit_2': 104,
  'highest_price': 92,
  'last_price': 88,
  'break_even_enabled': true,
  'break_even_triggered': true,
  'trailing_stop_enabled': true,
  'trailing_stop_pct': 1.2,
};
void main() {
  test('actual guard response derives financial summary and protection', () {
    final status = PositionGuardStatus.fromJson({
      'guard_enabled': true,
      'is_running': true,
      'active_count': 1,
      'positions': [position()],
      'recent_logs': <dynamic>[],
    });
    final p = status.positions.single;
    expect(p.initialRiskUsdt, 4);
    expect(p.atRiskUsdt, 0);
    expect(p.lockedProfitUsdt, 2);
    expect(p.potentialProfitTp1Usdt, 8);
    expect(p.riskRewardRatio, 2);
    expect(p.rangeProgressPct, closeTo((10 * 10) / 3, 0.01));
    expect(p.breakEvenTriggerPrice, 88);
    expect(status.summary.totalInvestedUsdt, 40);
    expect(status.summary.totalCurrentValueUsdt, 44);
    expect(status.summary.totalUnrealizedPnlUsdt, 4);
    expect(status.summary.activeCount, 1);
  });
  test('absent market and timing data stays unavailable', () {
    final p = GuardedPosition.fromJson(position()..remove('last_price'));
    expect(p.lastPrice, isNull);
    expect(p.currentValueUsdt, isNull);
    expect(p.rangeProgressPct, isNull);
    expect(p.high24h, isNull);
    expect(p.elapsedSeconds, isNull);
  });
  test('signed loss uses remaining quantity and rejects nonfinite inputs', () {
    final p = GuardedPosition.fromJson(
      position()
        ..['last_price'] = 76
        ..['quantity'] = 0.25
        ..['unrealized_pnl_usdt'] = double.nan,
    );
    expect(p.unrealizedPnlUsdt, -1);
    expect(p.unrealizedPnlPct, -5);
    expect(p.distanceToTp1Pct, closeTo(20 / 76 * (10 * 10), 0.01));
  });
  test('valid enriched values are preserved', () {
    final p = GuardedPosition.fromJson(position()..['at_risk_usdt'] = 3);
    expect(p.atRiskUsdt, 3);
  });
  test('mixed portfolio sums risk separately from locked profit', () {
    final other = position()
      ..['stop_loss'] = 72
      ..['last_price'] = 76;
    final status = PositionGuardStatus.fromJson({
      'positions': [position(), other],
      'recent_logs': <dynamic>[],
    });
    expect(status.summary.totalAtRiskUsdt, 4);
    expect(status.summary.totalLockedProfitUsdt, 2);
    expect(status.summary.totalUnrealizedPnlUsdt, 2);
    expect(status.summary.totalUnrealizedPnlPct, 2.5);
    expect(status.summary.closedCount, isNull);
  });
  test('nonfinite market and naive time do not create telemetry', () {
    final p = GuardedPosition.fromJson(
      position()
        ..['last_price'] = 'Infinity'
        ..['created_at'] = '2026-12-11T12:15:31'
        ..['elapsed_seconds'] = double.nan,
    );
    expect(p.lastPrice, isNull);
    expect(p.elapsedSeconds, isNull);
    expect(p.elapsedHuman, isEmpty);
    final status = PositionGuardStatus.fromJson({
      'positions': [
        position(),
        {...position(), 'last_price': null},
      ],
    });
    expect(status.summary.totalUnrealizedPnlUsdt, isNull);
  });
  testWidgets('missing telemetry is visibly unavailable', (tester) async {
    final p = GuardedPosition.fromJson(position()..remove('last_price'));
    final status = PositionGuardStatus.fromJson({
      'positions': [position()..remove('last_price')],
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                GuardSummaryBar(summary: status.summary),
                GuardedPositionCard(position: p, onRemove: () {}),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('السعر الحالي وتقدم المسار: غير متاح'), findsOneWidget);
    expect(find.textContaining('إحصاءات الإغلاق: غير متاحة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

