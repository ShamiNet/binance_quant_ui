import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/services/api_credentials.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('quant/credentials');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    ApiCredentials.apiToken = '';
    ApiCredentials.strategyToken = '';
  });

  test('startup loads both protected credentials before returning', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'load');
      return '{"api_token":"fixture-api","strategy_token":"fixture-strategy"}';
    });
    await ApiCredentials.initialize();
    expect(ApiCredentials.apiToken, 'fixture-api');
    expect(ApiCredentials.strategyToken, 'fixture-strategy');
  });

  test(
    'invalid payload clears both credentials without partial assignment',
    () async {
      ApiCredentials.apiToken = 'prior-api';
      ApiCredentials.strategyToken = 'prior-strategy';
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => '{"api_token":"partial"}',
      );
      await ApiCredentials.initialize();
      expect(ApiCredentials.apiToken, isEmpty);
      expect(ApiCredentials.strategyToken, isEmpty);
      expect(ApiCredentials.loadError, isNotNull);
    },
  );

  test(
    'native failure stays closed and exposes no native error detail',
    () async {
      messenger.setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(code: 'protected', message: 'private-detail');
      });
      await ApiCredentials.initialize();
      expect(ApiCredentials.apiToken, isEmpty);
      expect(ApiCredentials.strategyToken, isEmpty);
      expect(ApiCredentials.loadError, isNot(contains('private-detail')));
    },
  );
}
