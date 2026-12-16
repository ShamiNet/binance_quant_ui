import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:binance_quant_ui/models/spot_signal.dart';
import 'package:binance_quant_ui/services/api_credentials.dart';
import 'package:binance_quant_ui/services/quant_api_service.dart';
import 'package:binance_quant_ui/widgets/dialogs/buy_confirmation_dialog.dart';

void main() {
  testWidgets('filled order closes confirmation when guard fails', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1536);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ApiCredentials.apiToken = 'test-token';
    addTearDown(() => ApiCredentials.apiToken = '');
    var buys = 0;
    var refreshes = 0;
    final api = QuantApiService(
      baseUrl: 'https://quant.example/quant',
      client: MockClient((req) async {
        if (req.url.path.endsWith('position-size')) {
          return http.Response(jsonEncode({
            'account_balance_usdt': 1000,
            'recommended_usdt': 51,
            'actual_risk_usdt': 2.2,
          }), 200);
        }
        if (req.url.path.endsWith('execute-buy')) {
          buys++;
          return http.Response(
            jsonEncode({
              'status': 'filled',
              'order_id': 'order-a',
              'entry_audit_id': 'ab12cd34ef56',
              'filled_qty': 1,
              'avg_price': 51,
            }),
            20 * 10,
          );
        }
        if (req.url.path.endsWith('register')) {
          return http.Response(
            jsonEncode({'detail': 'mock guard failure'}),
            409,
          );
        }
        return http.Response('{}', 20 * 10);
      }),
    );
    addTearDown(api.close);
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
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showBuyConfirmationDialog(
                context: context,
                api: api,
                signal: signal,
                onOrderSuccess: () => refreshes++,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('تأكيد الشراء الفوري'));
    await tester.tap(find.text('تأكيد الشراء الفوري'));
    await tester.pumpAndSettle();
    expect(buys, 1);
    expect(refreshes, 1);
    expect(find.text('تأكيد الشراء الفوري'), findsNothing);
    expect(find.textContaining('راجع المركز ولا تكرر الشراء'), findsOneWidget);
  });
}
