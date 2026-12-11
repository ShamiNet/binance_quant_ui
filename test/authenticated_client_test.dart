import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:binance_quant_ui/services/api_credentials.dart';
import 'package:binance_quant_ui/services/authenticated_client.dart';

void main() {
  setUp(() => ApiCredentials.apiToken = 'session-execution-token');
  tearDown(() => ApiCredentials.apiToken = '');

  test('execution token is sent over HTTPS with redirects disabled', () async {
    final client = AuthenticatedClient(
      MockClient((request) async {
        expect(
          request.headers['authorization'],
          'Bearer session-execution-token',
        );
        expect(request.followRedirects, isFalse);
        return http.Response('{}', 20 * 10);
      }),
    );
    addTearDown(client.close);
    await client.get(Uri.parse('https://quant.example/quant/testnet/balance'));
  });

  test('remote HTTP cannot receive credentials', () async {
    var contacted = false;
    final client = AuthenticatedClient(
      MockClient((request) async {
        contacted = true;
        return http.Response('{}', 20 * 10);
      }),
    );
    addTearDown(client.close);
    await expectLater(
      client.get(Uri.parse('http://quant.example/testnet/balance')),
      throwsStateError,
    );
    expect(contacted, isFalse);
  });

  test(
    'missing token blocks protected requests before network access',
    () async {
      ApiCredentials.apiToken = '';
      var contacted = false;
      final client = AuthenticatedClient(
        MockClient((request) async {
          contacted = true;
          return http.Response('{}', 20 * 10);
        }),
      );
      addTearDown(client.close);
      await expectLater(
        client.get(Uri.parse('https://quant.example/testnet/balance')),
        throwsStateError,
      );
      expect(contacted, isFalse);
    },
  );
}
