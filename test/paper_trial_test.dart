import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:binance_quant_ui/services/api_credentials.dart';
import 'package:binance_quant_ui/services/quant_api_service.dart';
import 'package:binance_quant_ui/widgets/paper_trial_panel.dart';

void main() {
  testWidgets('trial settings only call paper endpoints and never exchange execution', (tester) async {
    tester.view.physicalSize = const Size(1440, 1536);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ApiCredentials.apiToken = 'test-token';
    addTearDown(() => ApiCredentials.apiToken = '');
    final requests = <http.Request>[];
    final state = <String, dynamic>{'monitoring': false, 'auto_paper': false,
      'telegram': false, 'cash': 25, 'equity': 25, 'daily_pnl': 0,
      'events': [], 'trades': [], 'candidates': {}};
    final api = QuantApiService(baseUrl: 'https://quant.example/quant',
      client: MockClient((req) async {
        requests.add(req);
        expect(req.url.path, startsWith('/quant/paper-trial/'));
        if (req.method == 'POST') state.addAll(jsonDecode(req.body) as Map<String, dynamic>);
        return http.Response(jsonEncode(state), 2 * 10 * 10, headers: {'content-type': 'application/json; charset=utf-8'});
      }));
    addTearDown(api.close);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: PaperTrialPanel(api: api))));
    await tester.pumpAndSettle();
    expect(find.text('التداول الحقيقي غير مفعّل في هذه التجربة.'), findsOneWidget);
    await tester.tap(find.byType(SwitchListTile).at(0));
    await tester.pumpAndSettle();
    expect(state['monitoring'], true);
    expect(state['auto_paper'], false);
    await tester.tap(find.byType(SwitchListTile).at(1));
    await tester.pumpAndSettle();
    expect(state['auto_paper'], true);
    expect(requests.where((r) => r.method == 'POST').length, 2);
    await tester.pumpWidget(const SizedBox());
  });
}
