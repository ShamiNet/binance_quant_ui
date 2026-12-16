import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:binance_quant_ui/widgets/live_market_price_card.dart';

void main() {
  testWidgets(
    'phone price card fits narrow RTL viewport without shrinking the page',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = TextEditingController(text: 'BTC/USDT');
      final client = MockClient(
        (_) async =>
            http.Response('{"symbol":"BTCUSDT","price":"45123.45"}', 200),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: LiveMarketPriceCard(
                symbolController: controller,
                client: client,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('45123.45'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(LiveMarketPriceCard)).height,
        lessThanOrEqualTo(60),
      );
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
      client.close();
    },
  );
  testWidgets('polls public last price each second and flags a failed update', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'BTC/USDT');
    var calls = 0;
    final client = MockClient((request) async {
      expect(request.url.host, 'data-api.binance.vision');
      expect(
        request.headers.keys.any(
          (key) => key.toLowerCase().contains('authorization'),
        ),
        isFalse,
      );
      calls++;
      if (calls > 2) return http.Response('{}', 503);
      return http.Response(
        '{"symbol":"BTCUSDT","price":"${calls == 1 ? '46748.58' : '46749.12'}"}',
        2 * 10 * 10,
      );
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LiveMarketPriceCard(
            symbolController: controller,
            client: client,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(calls, 1);
    expect(find.text('46748.58'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(calls, 2);
    expect(find.text('46749.12'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.textContaining('تعذر التحديث'), findsOneWidget);
    expect(find.text('46749.12'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    final stopped = calls;
    await tester.pump(const Duration(seconds: 2));
    expect(calls, stopped);
    controller.dispose();
    client.close();
  });

  testWidgets(
    'shared kline feed updates price and chart from the same OHLC close',
    (tester) async {
      final controller = TextEditingController(text: 'BTC/USDT');
      final snapshots = <dynamic>[];
      var calls = 0;
      final client = MockClient((request) async {
        calls++;
        expect(request.url.path, '/api/v3/klines');
        expect(request.url.queryParameters['interval'], '15m');
        return http.Response(
          '[[1800000,"10","14","9","${calls == 1 ? '12' : '13'}","5"]]',
          2 * 10 * 10,
        );
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LiveMarketPriceCard(
              symbolController: controller,
              client: client,
              onCandles: snapshots.add,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(snapshots.last.candles.last.close, 12);
      expect(find.text('12.0000'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(snapshots.last.candles.last.close, 13);
      expect(find.text('13.0000'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
      client.close();
    },
  );

  testWidgets('old symbol response cannot replace newly selected pair', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'BTC/USDT');
    final pending = Completer<http.Response>();
    final client = MockClient((request) async {
      if (request.url.queryParameters['symbol'] == 'BTCUSDT') {
        return pending.future;
      }
      return http.Response(
        '{"symbol":"ETHUSDT","price":"2501.25"}',
        2 * 10 * 10,
      );
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LiveMarketPriceCard(
            symbolController: controller,
            client: client,
          ),
        ),
      ),
    );
    controller.text = 'ETH/USDT';
    pending.complete(
      http.Response('{"symbol":"BTCUSDT","price":"46748.58"}', 2 * 10 * 10),
    );
    await tester.pump();
    expect(find.text('46748.58'), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('2501.25'), findsOneWidget);
    expect(find.textContaining('ETH / USDT'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
    client.close();
  });
}
