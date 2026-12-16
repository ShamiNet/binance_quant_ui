import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:binance_quant_ui/services/api_credentials.dart';
import 'package:binance_quant_ui/services/quant_api_service.dart';
import 'package:binance_quant_ui/widgets/binance_read_account_panel.dart';

void main() {
  setUp(() { ApiCredentials.apiToken = 'test-api'; ApiCredentials.accountToken = 'test-admin'; });
  tearDown(() { ApiCredentials.apiToken = ''; ApiCredentials.accountToken = ''; });

  testWidgets('mainnet read connection hides keys, uses separate token and only read endpoints', (tester) async {
    tester.view.physicalSize = const Size(1440, 1152);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final requests = <http.Request>[];
    Map<String, dynamic>? observedBalance;
    final api = QuantApiService(baseUrl: 'https://quant.example/quant', client: MockClient((req) async {
      requests.add(req);
      expect(req.headers['X-Binance-Account-Token'], 'test-admin');
      expect(req.url.path, startsWith('/quant/binance-account/'));
      expect(req.url.path, isNot(contains('execute')));
      dynamic data = {'configured': false};
      if (req.url.path.endsWith('server-ip')) data = {'ip': '72.60.80.201', 'verified': true, 'verified_at': 'UTC'};
      if (req.url.path.endsWith('connect')) {
        final body = jsonDecode(req.body) as Map;
        expect(body['api_key'], 'k' * 64);
        expect(body['api_secret'], 's' * 64);
        data = {'configured': true, 'mode': 'mainnet_read_only', 'label': 'الحساب',
          'server_ip': {'ip': '72.60.80.201', 'verified': true, 'verified_at': 'UTC'},
          'fetched_at': 'UTC', 'permissions': {'read_only': true},
          'balances': [{'asset': 'USDT', 'free': '25.12', 'locked': '0', 'total': '25.12'}]};
      }
      return http.Response(jsonEncode(data), 2 * 10 * 10, headers: {'content-type': 'application/json; charset=utf-8'});
    }));
    addTearDown(api.close);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: BinanceReadAccountPanel(api: api, onBalanceChanged: (value) => observedBalance = value))));
    await tester.pumpAndSettle();
    expect(find.text('72.60.80.201'), findsOneWidget);
    await tester.tap(find.text('ربط الحساب للقراءة فقط'));
    await tester.pumpAndSettle();
    final fields = find.byWidgetPredicate((w) => w is TextField && w.obscureText);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), 'k' * 64);
    await tester.enterText(fields.at(1), 's' * 64);
    await tester.tap(find.text('فحص وحفظ وعرض الرصيد'));
    await tester.pumpAndSettle();
    expect(find.textContaining('USDT • المتاح 25.12'), findsOneWidget);
    expect((observedBalance!['balances'] as List).first['free'], '25.12');
    expect(find.text('s' * 64), findsNothing);
    expect(requests.where((r) => r.method == 'POST').length, 1);
    await tester.pumpWidget(const SizedBox());
  });

  test('dedicated account token loads separately from existing client credential store', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('quant/credentials');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'load_account_token');
      return 'a' * 64;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    await ApiCredentials.initializeAccountToken();
    expect(ApiCredentials.accountToken, 'a' * 64);
    expect(ApiCredentials.apiToken, 'test-api');
  });
}
