import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:binance_quant_ui/models/backtest_result.dart';
import 'package:binance_quant_ui/services/strategy_api_service.dart';

OptimizeConfigItem config() => OptimizeConfigItem.fromJson({
  'min_ai_confidence': 56.0,
  'sl_mult': 1.7,
  'tp_mult': 2.8,
});

void main() {
  test(
    'approval sends exact context and expected revision without redirects',
    () async {
      final service = StrategyApiService(
        'https://quant.example',
        clientFactory: () => MockClient((req) async {
          expect(req.url.path, '/strategy/params');
          expect(req.followRedirects, isFalse);
          expect(req.headers['x-strategy-token'], 'private-token');
          expect(jsonDecode(req.body), {
            'symbol': 'BTC/USDT',
            'timeframe': '1h',
            'min_ai_confidence': 56.0,
            'sl_mult': 1.7,
            'tp_mult': 2.8,
            'expected_revision': 2,
          });
          return http.Response(
            jsonEncode({
              'params': {'revision': 3},
            }),
            20 * 10,
          );
        }),
      );
      final result = await service.approve(
        symbol: 'BTC/USDT',
        timeframe: '1h',
        config: config(),
        expectedRevision: 2,
        token: 'private-token',
      );
      expect(result['revision'], 3);
    },
  );

  test('remote HTTP approval is blocked before sending the token', () async {
    var contacted = false;
    final service = StrategyApiService(
      'http://quant.example',
      clientFactory: () => MockClient((req) async {
        contacted = true;
        return http.Response('{}', 20 * 10);
      }),
    );
    await expectLater(
      service.approve(
        symbol: 'BTC/USDT',
        timeframe: '1h',
        config: config(),
        expectedRevision: 0,
        token: 'secret',
      ),
      throwsStateError,
    );
    expect(contacted, isFalse);
  });

  test('revision conflict surfaces as an error instead of success', () async {
    final service = StrategyApiService(
      'https://quant.example',
      clientFactory: () => MockClient((req) async {
        return http.Response(
          jsonEncode({'detail': 'Reload approved settings'}),
          409,
        );
      }),
    );
    await expectLater(
      service.approve(
        symbol: 'BTC/USDT',
        timeframe: '1h',
        config: config(),
        expectedRevision: 0,
        token: 'secret',
      ),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'message',
          contains('Reload'),
        ),
      ),
    );
  });
}
