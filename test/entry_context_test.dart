import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:binance_quant_ui/models/coin_report.dart';
import 'package:binance_quant_ui/services/api_credentials.dart';
import 'package:binance_quant_ui/services/quant_api_service.dart';
import 'package:binance_quant_ui/widgets/inspection/inspection_formatters.dart';

void main() {
  test('missing advisory and MTF remain unknown in entry evidence', () {
    final snapshot = reportToSpotSignal(CoinInspectionReport.fromJson({}))
        .captureEntryContext();
    expect(snapshot['recommendation_action'], isNull);
    expect(snapshot['advisory_confidence_pct'], isNull);
    expect(snapshot['mtf_confirmation'], isNull);
    expect(snapshot['final_signal'], isNull);
  });
  test(
    'report context preserves decision data without inventing timestamps',
    () {
      final report = CoinInspectionReport.fromJson({
        'symbol': 'SOL/USDT',
        'timeframe': '1h',
        'signal': 'BUY',
        'ai_confidence': 73,
        'ai_threshold': 67,
        'trade_advisory': {'action': 'BUY_NOW', 'headline': 'presented'},
      });
      final context = reportToSpotSignal(report).captureEntryContext();
      expect(context['decision_at'], isNull);
      expect(context['recommendation_action'], 'BUY_NOW');
      expect(context['applied_threshold_pct'], 67);
      expect(context['symbol'], 'SOL/USDT');
      expect(() => context['symbol'] = 'BTC/USDT', throwsUnsupportedError);
    },
  );
  test(
    'buy context and guard order binding survive mocked transport',
    () async {
      ApiCredentials.apiToken = 'test-token';
      addTearDown(() => ApiCredentials.apiToken = '');
      final bodies = <Map<String, dynamic>>[];
      final api = QuantApiService(
        baseUrl: 'https://quant.example/quant',
        client: MockClient((req) async {
          bodies.add(jsonDecode(req.body) as Map<String, dynamic>);
          return http.Response('{}', 20 * 10);
        }),
      );
      addTearDown(api.close);
      await api.executeBuy(
        symbol: 'SOL/USDT',
        usdtAmount: 51,
        protection: {'reference_entry': 51, 'stop_loss': 49, 'take_profit_1': 55},
        entryContext: {'symbol': 'SOL/USDT', 'timeframe': '1h'},
      );
      await api.registerGuardedPosition(
        symbol: 'SOL/USDT',
        quantity: 1,
        entryPrice: 51,
        stopLoss: 49,
        takeProfit1: 55,
        entryAuditId: 'a7b8c9d1e2f3',
        orderId: 'order-seven',
      );
      expect(bodies.first['entry_context']['timeframe'], '1h');
      expect(bodies.last['entry_audit_id'], 'a7b8c9d1e2f3');
      expect(bodies.last['order_id'], 'order-seven');
    },
  );
}
