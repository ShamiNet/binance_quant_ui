import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:binance_quant_ui/models/backtest_result.dart';
import 'package:binance_quant_ui/services/strategy_api_service.dart';
import 'package:binance_quant_ui/widgets/backtest/strategy_approval_button.dart';

void main() {
  Future<void> mount(
    WidgetTester tester, {
    required bool fail,
    required List<String> methods,
    Completer<http.Response>? approvalResponse,
  }) async {
    final service = StrategyApiService(
      'https://quant.example',
      clientFactory: () => MockClient((req) async {
        methods.add(req.method);
        if (req.method == 'GET') {
          return http.Response('{"params":null}', 20 * 10);
        }
        if (approvalResponse != null) return approvalResponse.future;
        return http.Response(
          jsonEncode(
            fail
                ? {'detail': 'Revision conflict'}
                : {
                    'params': {'revision': 1},
                  },
          ),
          fail ? 409 : 20 * 10,
        );
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StrategyApprovalButton(
            api: service,
            symbol: 'BTC/USDT',
            timeframe: '1h',
            config: OptimizeConfigItem.fromJson({
              'min_ai_confidence': 56.0,
              'sl_mult': 1.7,
              'tp_mult': 2.8,
            }),
          ),
        ),
      ),
    );
    await tester.tap(find.text('اعتماد الاستراتيجية'));
    // The pending button spinner animates while its approval dialog is open.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  testWidgets('cancelling approval does not write parameters', (tester) async {
    final methods = <String>[];
    await mount(tester, fail: false, methods: methods);
    expect(find.textContaining('BTC/USDT'), findsOneWidget);
    await tester.tap(find.text('إلغاء'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(methods, ['GET']);
  });

  testWidgets('success appears only after server confirms revision', (
    tester,
  ) async {
    final methods = <String>[];
    final response = Completer<http.Response>();
    await mount(
      tester,
      fail: false,
      methods: methods,
      approvalResponse: response,
    );
    await tester.enterText(find.byType(TextField), 'session-secret');
    await tester.pump();
    await tester.tap(find.text('اعتماد للإشارات الجديدة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(methods, ['GET', 'POST']);
    expect(find.textContaining('تم اعتماد'), findsNothing);
    response.complete(http.Response('{"params":{"revision":1}}', 20 * 10));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('تم اعتماد الإصدار 1'), findsOneWidget);
    expect(methods, ['GET', 'POST']);
  });

  testWidgets('server conflict never shows successful approval', (
    tester,
  ) async {
    final methods = <String>[];
    await mount(tester, fail: true, methods: methods);
    await tester.enterText(find.byType(TextField), 'session-secret');
    await tester.pump();
    await tester.tap(find.text('اعتماد للإشارات الجديدة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Revision conflict'), findsOneWidget);
    expect(find.textContaining('تم اعتماد'), findsNothing);
    expect(methods, ['GET', 'POST']);
  });
}
