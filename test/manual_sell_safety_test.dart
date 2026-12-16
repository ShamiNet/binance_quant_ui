import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:binance_quant_ui/models/portfolio_holding.dart';
import 'package:binance_quant_ui/services/api_credentials.dart';
import 'package:binance_quant_ui/services/quant_api_service.dart';
import 'package:binance_quant_ui/widgets/dialogs/sell_confirmation_dialog.dart';

void main() {
  for (final uncertain in [false, true]) {
    testWidgets(
      uncertain
          ? 'ambiguous manual sell closes confirmation without deleting protection'
          : 'partial manual sell never deletes the remaining guard',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1536);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        ApiCredentials.apiToken = 'test-token';
        addTearDown(() => ApiCredentials.apiToken = '');
        var orders = 0, deletes = 0, refreshes = 0;
        final api = QuantApiService(
          baseUrl: 'https://quant.example/quant',
          client: MockClient((req) async {
            if (req.method == 'DELETE') deletes++;
            if (req.url.path.endsWith('execute-sell')) {
              orders++;
              final body = jsonDecode(req.body) as Map<String, dynamic>;
              expect(body['request_id'], matches(RegExp(r'^[a-f0-9]{32}$')));
              return uncertain
                  ? http.Response(
                      jsonEncode({
                        'detail': {
                          'code': 'sell_reconciliation_required',
                          'request_id': body['request_id'],
                        },
                      }),
                      409,
                    )
                  : http.Response(
                      jsonEncode({
                        'status': 'executed',
                        'settlement_status': 'recorded',
                        'filled_qty': .4,
                      }),
                      200,
                    );
            }
            return http.Response('{}', 200);
          }),
        );
        addTearDown(api.close);
        final holding = PortfolioHolding(
          asset: 'BTC',
          symbol: 'BTC/USDT',
          totalQty: 1,
          freeQty: 1,
          currentPrice: 100,
          valueUsdt: 100,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showSellConfirmationDialog(
                    context: context,
                    api: api,
                    holding: holding,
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
        await tester.ensureVisible(find.text('تأكيد البيع الفوري'));
        await tester.tap(find.text('تأكيد البيع الفوري'));
        await tester.pumpAndSettle();
        expect(orders, 1);
        expect(deletes, 0);
        expect(refreshes, 1);
        expect(find.text('تأكيد البيع الفوري'), findsNothing);
        if (uncertain) {
          expect(find.textContaining('لا تكرر البيع'), findsOneWidget);
        }
      },
    );
  }
  test('malformed transport response is uncertain and is never retried automatically', () async {
    ApiCredentials.apiToken = 'test-token';
    addTearDown(() => ApiCredentials.apiToken = '');
    var calls = 0;
    final api = QuantApiService(
      baseUrl: 'https://quant.example/quant',
      client: MockClient((req) async {
        calls++;
        return http.Response('gateway response', 502);
      }),
    );
    addTearDown(api.close);
    await expectLater(
      api.executeSell(symbol: 'BTC/USDT', quantity: .4, requestId: 'a' * 32),
      throwsA(isA<SellReconciliationException>()),
    );
    expect(calls, 1);
  });
}
