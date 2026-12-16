import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io';
import 'dart:convert';

import 'package:flutter/services.dart';

class ApiCredentials {
  static String accountToken = '';
  static Future<void> initializeAccountToken() async {
    accountToken = '';
    if(kIsWeb)return;
    try {
      final token = await const MethodChannel('quant/credentials').invokeMethod<String>('load_account_token');
      if (token != null && token.length >= 32 && !token.contains(RegExp(r'\s'))) accountToken = token;
    } catch (_) {}
  }
  static String? loadError;
  static Future<void> initialize() async {
    loadError = null;
    apiToken = '';
    strategyToken = '';
    if (kIsWeb) return;
    try {
      final raw = await const MethodChannel('quant/credentials')
          .invokeMethod<String>('load');
      final payload = jsonDecode(raw ?? '') as Map<String, dynamic>;
      final api = payload['api_token'];
      final strategy = payload['strategy_token'];
      if (payload.length != 2 ||
          api is! String ||
          strategy is! String ||
          api.trim().isEmpty ||
          strategy.trim().isEmpty ||
          api.contains(RegExp(r'[\r\n]')) ||
          strategy.contains(RegExp(r'[\r\n]'))) {
        throw const FormatException('Invalid credentials');
      }
      apiToken = api;
      strategyToken = strategy;
    } catch (_) {
      loadError = 'تعذر تحميل بيانات الاتصال المحمية. تحقق من إعدادها لحساب Windows الحالي.';
    }
  }

  static String get baseUrl =>
      (kIsWeb ? '${Uri.base.origin}/quant' : Platform.environment['QUANT_API_URL']) ??
      const String.fromEnvironment(
        'QUANT_API_URL',
        defaultValue: 'https://irtiqaa.freemyip.com/quant',
      );
  static String apiToken = kIsWeb ? '' : Platform.environment['QUANT_API_TOKEN'] ?? '';
  static String strategyToken =
      kIsWeb ? '' : Platform.environment['STRATEGY_ADMIN_TOKEN'] ?? '';
}
