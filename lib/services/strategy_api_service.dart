import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:http/http.dart' as http;

import '../models/backtest_result.dart';
import 'authenticated_client.dart';

class StrategyApiService {
  final String baseUrl;
  final http.Client Function() _clientFactory;

  StrategyApiService(this.baseUrl, {http.Client Function()? clientFactory})
    : _clientFactory = clientFactory ?? AuthenticatedClient.new;

  void ensureSecureApprovalTransport() {
    final uri = Uri.parse(baseUrl);
    final loopback = {'localhost', '127.0.0.1', '::1'}.contains(uri.host);
    if (uri.userInfo.isNotEmpty ||
        uri.host.isEmpty ||
        (uri.scheme != 'https' && !(uri.scheme == 'http' && loopback))) {
      throw StateError('اعتماد المعاملات يتطلب HTTPS أو اتصالاً محلياً آمناً.');
    }
  }

  Future<Map<String, dynamic>?> read(String symbol, String timeframe) async {
    final uri = Uri.parse(
      '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/strategy/params',
    ).replace(queryParameters: {'symbol': symbol, 'timeframe': timeframe});
    final data = await _request(http.Request('GET', uri));
    return data['params'] as Map<String, dynamic>?;
  }

  Future<Map<String, dynamic>> approve({
    required String symbol,
    required String timeframe,
    required OptimizeConfigItem config,
    required int expectedRevision,
    required String token,
  }) async {
    ensureSecureApprovalTransport();
    if (!kIsWeb && token.trim().isEmpty) throw StateError('أدخل رمز الاعتماد.');
    final request =
        http.Request(
            'POST',
            Uri.parse(
              '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/strategy/params',
            ),
          )
          ..headers.addAll({
            'Content-Type': 'application/json',
            if (!kIsWeb) 'X-Strategy-Token': token,
          })
          ..body = jsonEncode({
            'symbol': symbol,
            'timeframe': timeframe,
            'min_ai_confidence': config.minAiConfidence,
            'sl_mult': config.slMult,
            'tp_mult': config.tpMult,
            'expected_revision': expectedRevision,
          });
    final data = await _request(request);
    return data['params'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> _request(http.Request request) async {
    final client = _clientFactory();
    request.followRedirects = false;
    try {
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
      Map<String, dynamic> data;
      try {
        data =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      } catch (_) {
        throw const FormatException('استجابة الخادم غير صالحة.');
      }
      if ((response.statusCode ~/ 10) != 20) {
        throw Exception(data['detail'] ?? 'تعذر حفظ معاملات الاستراتيجية.');
      }
      return data;
    } finally {
      client.close();
    }
  }
}
