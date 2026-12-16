import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb;

import 'api_credentials.dart';
import 'web_session.dart';

class AuthenticatedClient extends http.BaseClient {
  final http.Client _inner;
  AuthenticatedClient([http.Client? inner]) : _inner = inner ?? http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    request.followRedirects = false;
    if (kIsWeb) {
      if (request.url.origin != Uri.base.origin ||
          !request.url.path.startsWith('/quant/')) {
        throw StateError('عنوان الخادم غير مسموح لجلسة الويب.');
      }
      request.headers.remove('Authorization');
      request.headers.remove('X-Strategy-Token');
      request.headers.remove('X-Binance-Account-Token');
      if (!{'GET', 'HEAD', 'OPTIONS'}.contains(request.method)) {
        request.headers['X-CSRF-Token'] = WebSession.csrf;
      }
      final response = await _inner.send(request);
      if (response.statusCode == 401 &&
          response.headers.containsKey('www-authenticate')) {
        WebSession.clear();
      }
      return response;
    }
    if (!request.url.path.endsWith('/health')) {
      final token = ApiCredentials.apiToken.trim();
      if (token.isEmpty) {
        throw StateError('أدخل رمز الاتصال الآمن من زر القفل.');
      }
      final local = {
        'localhost',
        '127.0.0.1',
        '::1',
      }.contains(request.url.host);
      if (request.url.scheme != 'https' &&
          !(local && request.url.scheme == 'http')) {
        throw StateError('لا يمكن إرسال رمز الاتصال دون HTTPS.');
      }
      if (request.url.userInfo.isNotEmpty) {
        throw StateError('عنوان الخادم غير صالح.');
      }
      request.headers['Authorization'] = 'Bearer $token';
    }
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}
