import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_credentials.dart';
import 'browser_preferences_stub.dart'
    if (dart.library.js_interop) 'browser_preferences_web.dart'
    as browser;

class WebSession {
  static final authenticated = ValueNotifier(false);
  static String csrf = '';
  static String takeSetupToken() => browser.takeWebSetupToken();
  static void clear() {
    csrf = '';
    authenticated.value = false;
  }

  final http.Client _client;
  final String baseUrl;
  WebSession({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? ApiCredentials.baseUrl;
  void close() => _client.close();

  Future<Map<String, dynamic>> request(
    String action, [
    Map<String, dynamic>? body,
  ]) async {
    final uri = Uri.parse('$baseUrl/web-auth/$action');
    if (kIsWeb &&
        (uri.origin != Uri.base.origin ||
            !uri.path.startsWith('/quant/web-auth/'))) {
      throw StateError('عنوان تسجيل الدخول غير مسموح.');
    }
    final headers = {'Content-Type': 'application/json', 'X-CSRF-Token': csrf};
    final request = http.Request(body == null ? 'GET' : 'POST', uri)
      ..followRedirects = false
      ..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 20));
    Map<String, dynamic> data;
    try {
      data = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    } catch (_) {
      throw Exception('تعذر قراءة استجابة الخادم.');
    }
    if (response.statusCode != 200) {
      throw Exception(
        data['detail'] is String ? data['detail'] : 'تعذر تسجيل الدخول.',
      );
    }
    csrf = data['csrf'] as String? ?? '';
    authenticated.value = data['authenticated'] == true;
    return data;
  }
}
