import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/models/coin_report.dart';
import 'package:binance_quant_ui/models/spot_signal.dart';
import 'package:binance_quant_ui/models/trade_record.dart';
import 'package:binance_quant_ui/widgets/inspection/trade_advisory_banner.dart';

void main() {
  testWidgets('potential advisory is pending and manual, not a confirmed buy', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final report = CoinInspectionReport.fromJson({
      'trade_advisory': {'action': 'BUY_ZONE_READY', 'headline': 'watch'},
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TradeAdvisoryBanner(
            report: report,
            isServerOnline: true,
            onBuyPressed: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('منطقة شراء محتملة — تنتظر التأكيد'), findsOneWidget);
    expect(find.text('شراء يدوي قبل التأكيد'), findsOneWidget);
    expect(find.textContaining('درجة شروط المستشار:'), findsOneWidget);
  });
  test('nested snapshot stays immutable after source mutation', () {
    final context = <String, dynamic>{
      'mtf_confirmation': {'consensus_pct': 71},
    };
    final signal = SpotSignal(
      symbol: 'SOL/USDT',
      timeframe: '1h',
      candleTime: '',
      entryPrice: 51,
      stopLoss: 49,
      takeProfit1: 55,
      takeProfit2: 57,
      riskPct: 2,
      rewardPct: 3,
      rsi14: 45,
      volumeRatio: 1,
      reasons: [],
      entryContext: context,
    );
    final captured = signal.captureEntryContext();
    (context['mtf_confirmation'] as Map)['consensus_pct'] = 31;
    expect(captured['mtf_confirmation']['consensus_pct'], 71);
    expect(
      () => captured['mtf_confirmation']['consensus_pct'] = 31,
      throwsUnsupportedError,
    );
  });
  test(
    'old trades remain without historical context; server audit is preserved',
    () {
      final json = <String, dynamic>{
        'id': 7,
        'order_id': 'order-seven',
        'symbol': 'SOL/USDT',
        'side': 'BUY',
        'quantity': 1,
        'price': 51,
        'usdt_amount': 51,
        'timestamp_utc': '2026-12-11T04:29:28Z',
      };
      expect(ExecutedTradeRecord.fromJson(json).entryAudit, isNull);
      json['entry_audit'] = {
        'id': 'a7b8c9d1e2f3',
        'status': 'captured',
        'source': 'unverified_client',
      };
      expect(ExecutedTradeRecord.fromJson(json).entryAuditId, 'a7b8c9d1e2f3');
    },
  );
}
