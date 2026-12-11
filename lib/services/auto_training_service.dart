import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/auto_training_status.dart';
import 'api_credentials.dart';
import 'authenticated_client.dart';

class AutoTrainingService {
  http.Client? _client;
  final bool _canRecreate;
  bool _closed = false;
  final String baseUrl;
  AutoTrainingService({http.Client? client, String? baseUrl})
    : _client = AuthenticatedClient(client),
      _canRecreate = client == null,
      baseUrl = baseUrl ?? ApiCredentials.baseUrl;
  Future<AutoTrainingStatus> fetch() async {
    if (_closed || (_client == null && !_canRecreate)) {
      throw StateError('اتصال التدريب مغلق');
    }
    final client = _client ??= AuthenticatedClient();
    final response = await client
        .get(Uri.parse('$baseUrl/ai/auto-training/status'))
        .timeout(
          const Duration(seconds: 8),
          onTimeout: () {
            client.close();
            if (identical(_client, client)) _client = null;
            throw TimeoutException('انتهت مهلة اتصال التدريب');
          },
        );
    if (response.statusCode != 2 * 10 * 10) {
      throw StateError('تعذر جلب حالة التدريب');
    }
    final json = jsonDecode(response.body);
    if (json is! Map<String, dynamic>) {
      throw const FormatException('حالة غير صالحة');
    }
    return AutoTrainingStatus.fromJson(json);
  }

  void close() {
    _closed = true;
    _client?.close();
    _client = null;
  }
}
