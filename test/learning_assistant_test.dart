import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:binance_quant_ui/services/api_credentials.dart';
import 'package:binance_quant_ui/services/quant_api_service.dart';
import 'package:binance_quant_ui/widgets/learning_assistant.dart';

void main() {
  setUp(() => ApiCredentials.apiToken = 'test-token');
  tearDown(() => ApiCredentials.apiToken = '');

  testWidgets('F1 opens tutor, forwards limited context and preserves chat after hiding', (tester) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Map<String, dynamic>? sent;
    final api = QuantApiService(baseUrl: 'https://quant.example/quant', client: MockClient((req) async {
      expect(req.url.path, startsWith('/quant/assistant/'));
      if (req.url.path.endsWith('/chat')) {
        sent = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(jsonEncode({'answer': 'شرح الانزلاق بالتفصيل', 'sources': [],
          'searched': false, 'search_html': '', 'truncated': false}), 2 * 10 * 10,
          headers: {'content-type': 'application/json; charset=utf-8'});
      }
      return http.Response(jsonEncode({'configured': true, 'model': 'gemini-test'}), 2 * 10 * 10);
    }));
    addTearDown(api.close);
    await tester.pumpWidget(MaterialApp(home: Scaffold(floatingActionButton: AssistantLauncher(
      api: api, contextSnapshot: () => {'screen': 'الشارت', 'symbol': 'SOL/USDT', 'timeframe': '15m'}))));
    await tester.sendKeyEvent(LogicalKeyboardKey.f1);
    await tester.pumpAndSettle();
    expect(find.text('مساعد ارتقاء للتعلّم • Gemini'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.f1);
    await tester.pumpAndSettle();
    expect(find.text('مساعد ارتقاء للتعلّم • Gemini'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'ما الانزلاق؟');
    await tester.tap(find.byTooltip('إرسال السؤال'));
    await tester.pumpAndSettle();
    expect(sent?['use_search'], true);
    expect((sent?['context'] as Map)['symbol'], 'SOL/USDT');
    expect(jsonEncode(sent), isNot(contains('test-token')));
    expect(find.text('شرح الانزلاق بالتفصيل'), findsOneWidget);
    expect(find.textContaining('لم تُرجع الخدمة بحثًا موثقًا'), findsOneWidget);
    await tester.tap(find.byTooltip('إخفاء المساعد'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.f1);
    await tester.pumpAndSettle();
    expect(find.text('شرح الانزلاق بالتفصيل'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('key is entered in obscured settings and sent only to settings endpoint', (tester) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Map<String, dynamic>? settings;
    final api = QuantApiService(baseUrl: 'https://quant.example/quant', client: MockClient((req) async {
      expect(req.url.path, startsWith('/quant/assistant/'));
      if (req.method == 'POST') {
        expect(req.url.path, endsWith('/settings'));
        settings = jsonDecode(req.body) as Map<String, dynamic>;
      }
      return http.Response(jsonEncode({'configured': true, 'model': 'gemini-test',
        'active_id': 'existing', 'profiles': [{'id': 'existing', 'name': 'المفتاح الحالي', 'model': 'gemini-test'}]}), 2 * 10 * 10,
        headers: {'content-type': 'application/json; charset=utf-8'});
    }));
    addTearDown(api.close);
    await tester.pumpWidget(MaterialApp(home: LearningAssistantDialog(api: api,
      messages: [], contextSnapshot: () => {'screen': 'الماسح'})));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة مفتاح جديد'));
    await tester.pumpAndSettle();
    final keyField = find.byWidgetPredicate((w) => w is TextField && w.obscureText);
    expect(keyField, findsOneWidget);
    expect(find.text('حذف المفتاح'), findsNothing);
    await tester.enterText(find.byWidgetPredicate((w) => w is TextField && w.decoration?.labelText == 'اسم للتعرّف على المفتاح'), 'مفتاح ثانٍ');
    await tester.enterText(keyField, 'private-test-key');
    await tester.tap(find.text('تحقق واحفظ'));
    await tester.pumpAndSettle();
    expect(settings?['api_key'], 'private-test-key');
    expect(settings?['name'], 'مفتاح ثانٍ');
    expect(settings, isNot(contains('profile_id')));
    expect(find.text('private-test-key'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Google reason is shown and retry explicitly disables search', (tester) async {
    tester.view.physicalSize = const Size(1440, 1152);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final searches = <bool>[];
    const reason = 'Google HTTP 429 • RESOURCE_EXHAUSTED\nلم يحدد الرد اسم الحد المتجاوز.';
    final api = QuantApiService(baseUrl: 'https://quant.example/quant', client: MockClient((req) async {
      if (!req.url.path.endsWith('/chat')) return http.Response('{"configured":true}', 2 * 10 * 10);
      final search = (jsonDecode(req.body) as Map)['use_search'] as bool;
      searches.add(search);
      return http.Response(jsonEncode(search ? {'detail': reason} : {
        'answer': 'شرح دون بحث', 'searched': false, 'sources': [], 'search_html': ''}),
        search ? 429 : 2 * 10 * 10, headers: {'content-type': 'application/json; charset=utf-8'});
    }));
    addTearDown(api.close);
    await tester.pumpWidget(MaterialApp(home: LearningAssistantDialog(api: api,
      messages: [], contextSnapshot: () => {'screen': 'الشارت'})));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'اشرح الوقف');
    await tester.tap(find.byTooltip('إرسال السؤال'));
    await tester.pumpAndSettle();
    expect(find.text(reason), findsOneWidget);
    expect(find.textContaining('Exception:'), findsNothing);
    await tester.tap(find.text('إعادة المحاولة دون بحث'));
    await tester.pumpAndSettle();
    expect(searches, [true, false]);
    expect(find.text('شرح دون بحث'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('saved chat resumes with its identity and shows alternative provider', (tester) async {
    tester.view.physicalSize = const Size(1440, 1152);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const identity = '12345678-1234-1234-1234-123456789abc';
    Map<String, dynamic>? sent;
    final api = QuantApiService(baseUrl: 'https://quant.example/quant', client: MockClient((req) async {
      final path = req.url.path;
      dynamic body = {'configured': true};
      if (path.endsWith('/conversations')) {
        body = {'conversations': [{'id': identity, 'title': 'درس محفوظ', 'updated_at': 'UTC'}]};
      } else if (path.endsWith('/$identity')) {
        body = {'messages': [{'role': 'user', 'text': 'سؤال قديم'}, {'role': 'model',
          'text': 'جواب محفوظ', 'searched': true, 'search_provider': 'Yahoo', 'sources': []}]};
      } else if (path.endsWith('/chat')) {
        sent = jsonDecode(req.body) as Map<String, dynamic>;
        body = {'answer': 'متابعة الدرس', 'conversation_id': identity, 'searched': false, 'sources': []};
      }
      return http.Response(jsonEncode(body), 2 * 10 * 10, headers: {'content-type': 'application/json; charset=utf-8'});
    }));
    addTearDown(api.close);
    await tester.pumpWidget(MaterialApp(home: LearningAssistantDialog(api: api,
      messages: [], contextSnapshot: () => {'screen': 'الشارت'})));
    await tester.pumpAndSettle();
    await tester.tap(find.text('المحادثات المحفوظة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('درس محفوظ'));
    await tester.pumpAndSettle();
    expect(find.text('جواب محفوظ'), findsOneWidget);
    expect(find.textContaining('استُخدم البحث عبر Yahoo'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'أكمل');
    await tester.tap(find.byTooltip('إرسال السؤال'));
    await tester.pumpAndSettle();
    expect(sent?['conversation_id'], identity);
    expect(find.text('متابعة الدرس'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('direct numeric explanation sends visible values without external search and honors opt-out', (tester) async {
    tester.view.physicalSize = const Size(1440, 1152);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final requests = <Map<String, dynamic>>[];
    final api = QuantApiService(baseUrl: 'https://quant.example/quant', client: MockClient((req) async {
      dynamic body = {'configured': true};
      if (req.url.path.endsWith('/chat')) {
        requests.add(jsonDecode(req.body) as Map<String, dynamic>);
        body = {'answer': 'السعر المعروض 57.17', 'searched': false, 'sources': []};
      }
      return http.Response(jsonEncode(body), 2 * 10 * 10, headers: {'content-type': 'application/json; charset=utf-8'});
    }));
    addTearDown(api.close);
    await tester.pumpWidget(MaterialApp(home: LearningAssistantDialog(api: api,
      messages: [], contextSnapshot: () => {'screen': 'الشارت', 'symbol': 'SOL/USDT',
        'timeframe': '15m', 'market': {'symbol': 'SOL/USDT', 'timeframe': '15m',
          'price': 57.17, 'displayed_prices': {'price': '57.17'}, 'stale': false}})));
    await tester.pumpAndSettle();
    await tester.tap(find.text('شرح الأرقام مباشرة'));
    await tester.pumpAndSettle();
    expect(requests.first['use_search'], false);
    expect((requests.first['context'] as Map)['market']['price'], 57.17);
    await tester.tap(find.byType(Checkbox).at(1));
    await tester.pumpAndSettle();
    expect(find.text('شرح الأرقام مباشرة'), findsNothing);
    await tester.enterText(find.byType(TextField).last, 'اشرح دون مشاركة');
    await tester.tap(find.byTooltip('إرسال السؤال'));
    await tester.pumpAndSettle();
    expect(requests.last['context'], isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}
