import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:binance_quant_ui/widgets/web_connection_gate.dart';
import 'package:binance_quant_ui/services/web_session.dart';
import 'package:binance_quant_ui/services/api_credentials.dart';

void main() {
  setUp(WebSession.clear);
  tearDown(WebSession.clear);
  testWidgets(
    'password login restores server session and logout revokes it without API tokens',
    (tester) async {
      final calls = <String>[];
      final session = WebSession(
        baseUrl: 'https://owner.test/quant',
        client: MockClient((r) async {
          calls.add(r.url.path);
          expect(r.headers.containsKey('Authorization'), isFalse);
          if (r.url.path.endsWith('/status')) {
            return http.Response(
              '{"configured":true,"authenticated":false}',
              200,
            );
          }
          if (r.url.path.endsWith('/login')) {
            expect(jsonDecode(r.body), {
              'username': 'shami',
              'password': 'test-only-password',
            });
            return http.Response(
              '{"authenticated":true,"csrf":"test-csrf"}',
              200,
            );
          }
          expect(r.headers['X-CSRF-Token'], 'test-csrf');
          return http.Response('{"authenticated":false}', 200);
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: WebConnectionGate(
            session: session,
            connectedChild: const Scaffold(body: Text('connected-test')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).at(1)).obscureText,
        isTrue,
      );
      await tester.enterText(
        find.byType(TextField).at(1),
        'test-only-password',
      );
      await tester.tap(find.text('تسجيل الدخول'));
      await tester.pumpAndSettle();
      expect(find.text('connected-test'), findsOneWidget);
      expect(ApiCredentials.apiToken, isEmpty);
      await tester.tap(find.text('تسجيل الخروج'));
      await tester.pumpAndSettle();
      expect(find.text('connected-test'), findsNothing);
      expect(WebSession.csrf, isEmpty);
      expect(calls.last, endsWith('/logout'));
      expect(
        tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox());
      session.close();
    },
  );
  testWidgets(
    'refresh restores a valid cookie session without password input',
    (tester) async {
      final session = WebSession(
        client: MockClient(
          (_) async => http.Response(
            '{"configured":true,"authenticated":true,"csrf":"restored"}',
            200,
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: WebConnectionGate(
            session: session,
            connectedChild: const Scaffold(body: Text('restored-dashboard')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('restored-dashboard'), findsOneWidget);
      expect(WebSession.csrf, 'restored');
      WebSession.clear();
      await tester.pumpAndSettle();
      expect(find.text('تسجيل الدخول'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      session.close();
    },
  );
  testWidgets(
    'setup requires confirmation and sends one-use token only in JSON',
    (tester) async {
      var sent = false;
      final session = WebSession(
        client: MockClient((r) async {
          if (r.method == 'GET') {
            return http.Response(
              '{"configured":false,"authenticated":false}',
              200,
            );
          }
          sent = true;
          expect(r.url.fragment, isEmpty);
          expect(r.url.query, isEmpty);
          expect(jsonDecode(r.body)['setup_token'], 'test-bootstrap');
          return http.Response(
            '{"authenticated":true,"csrf":"setup-csrf"}',
            200,
          );
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: WebConnectionGate(
            session: session,
            setupToken: 'test-bootstrap',
            connectedChild: const Scaffold(body: Text('setup-done')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), 'new-test-password');
      await tester.tap(find.text('حفظ كلمة المرور والدخول'));
      await tester.pumpAndSettle();
      expect(sent, isFalse);
      await tester.enterText(find.byType(TextField).at(2), 'new-test-password');
      await tester.ensureVisible(find.text('حفظ كلمة المرور والدخول'));
      await tester.tap(find.text('حفظ كلمة المرور والدخول'));
      await tester.pumpAndSettle();
      expect(sent, isTrue);
      expect(find.text('setup-done'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      session.close();
    },
  );
  testWidgets('failed login clears password and displays server reason', (
    tester,
  ) async {
    final session = WebSession(
      client: MockClient(
        (r) async => r.method == 'GET'
            ? http.Response('{"configured":true}', 200)
            : http.Response(
                jsonEncode({'detail': 'بيانات الدخول غير صحيحة'}),
                401,
                headers: {'content-type': 'application/json; charset=utf-8'},
              ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(home: WebConnectionGate(session: session)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), 'bad-password');
    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();
    expect(
      find.text('بيانات الدخول غير صحيحة'),
      findsOneWidget,
      reason: tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data)
          .toList()
          .toString(),
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
      isEmpty,
    );
    expect(WebSession.authenticated.value, isFalse);
    await tester.pumpWidget(const SizedBox());
    session.close();
  });
}
