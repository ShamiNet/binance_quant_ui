import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:http/http.dart' as http;

import '../models/coin_report.dart';
import '../models/portfolio_holding.dart';
import '../models/spot_signal.dart';
import '../models/trade_record.dart';
import '../models/backtest_result.dart';
import 'authenticated_client.dart';
import 'api_credentials.dart';

class SellReconciliationException implements Exception {
  final String requestId;
  const SellReconciliationException(this.requestId);
  @override
  String toString() => 'تعذر تأكيد نتيجة البيع؛ راجع الأمر دون إعادة البيع.';
}

class AssistantApiException implements Exception {
  final String message;
  const AssistantApiException(this.message);
  @override
  String toString() => message;
}

class QuantApiService {
  final String baseUrl;

  final http.Client _client;
  QuantApiService({String? baseUrl, http.Client? client})
    : baseUrl = baseUrl ?? ApiCredentials.baseUrl,
      _client = AuthenticatedClient(client);

  void close() => _client.close();

  Future<Map<String, dynamic>> binanceReadAccount(String action, {Map<String, dynamic>? body}) async {
    final token = ApiCredentials.accountToken.trim();
    if (!kIsWeb && token.isEmpty) throw const AssistantApiException('رمز ربط الحساب الأساسي غير محمّل. أعد فتح النسخة المحدثة أو أدخله في نافذة الربط.');
    final uri = Uri.parse('$baseUrl/binance-account/$action');
    final headers = {if (!kIsWeb) 'X-Binance-Account-Token': token, 'Content-Type': 'application/json'};
    final response = await (body == null ? _client.get(uri, headers: headers)
      : _client.post(uri, headers: headers, body: jsonEncode(body))).timeout(const Duration(seconds: 70));
    Map<String, dynamic> data;
    try { data = Map<String, dynamic>.from(jsonDecode(response.body) as Map); }
    catch (_) { throw const AssistantApiException('تعذر قراءة استجابة ربط الحساب الأساسي.'); }
    if (response.statusCode != 2 * 10 * 10) {
      throw AssistantApiException(data['detail'] is String ? data['detail'] as String : 'تعذر ربط الحساب الأساسي أو قراءة رصيده.');
    }
    return data;
  }

  Future<Map<String, dynamic>> assistantRequest(String action, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$baseUrl/assistant/$action');
    final response =
        await (body == null
                ? _client.get(uri)
                : _client.post(
                    uri,
                    headers: {'Content-Type': 'application/json'},
                    body: jsonEncode(body),
                  ))
            .timeout(const Duration(seconds: 95));
    if (response.statusCode != 2 * 10 * 10) {
      if (response.statusCode == 404) {
        throw const AssistantApiException('حدّث الخلفية لتفعيل المساعد.');
      }
      String message = 'تعذر الاتصال بالمساعد. تحقق من الاتصال وحاول مجددًا.';
      try {
        final payload = jsonDecode(response.body) as Map<String, dynamic>;
        if (payload['detail'] is String && payload['detail'] != 'Not Found') message = payload['detail'] as String;
      } catch (_) {}
      throw AssistantApiException(message);
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  Future<Map<String, dynamic>> paperFiveComparison({Map<String,dynamic>? settings}) async {
    final uri = Uri.parse('$baseUrl/paper-five/${settings == null ? 'comparison' : 'comparison-settings'}');
    final response = await (settings == null ? _client.get(uri) : _client.post(uri,headers:{'Content-Type':'application/json'},body:jsonEncode(settings))).timeout(const Duration(seconds:30));
    if(response.statusCode != 2 * 100) {
      var message='تعذر تحديث مقارنة الاستراتيجيات';
      try { final detail=(jsonDecode(response.body) as Map)['detail']; if(detail is String) message=detail; } catch (_) {}
      throw AssistantApiException(message);
    }
    return Map<String,dynamic>.from(jsonDecode(response.body) as Map);
  }

  Future<Map<String, dynamic>> paperTrial({
    bool fiveMinute = false,
    Map<String, dynamic>? settings,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/${fiveMinute ? 'paper-five' : 'paper-trial'}/${settings == null ? 'status' : 'settings'}',
    );
    final response =
        await (settings == null
                ? _client.get(uri)
                : _client.post(
                    uri,
                    headers: {'Content-Type': 'application/json'},
                    body: jsonEncode(settings),
                  ))
            .timeout(const Duration(seconds: 45));
    if (response.statusCode != 2 * 1e2) {
      if (response.statusCode == 409) {
        final payload = jsonDecode(response.body) as Map<String, dynamic>;
        throw Exception(payload['detail'] ?? 'تعذر تطبيق إعدادات التجربة.');
      }
      throw Exception(
        response.statusCode == 404
            ? 'تحتاج الخلفية إلى تحديث لتفعيل تجربة المحاكاة.'
            : 'تعذر تحديث التجربة. تحقق من الاتصال ومن عدم وجود صفقة مفتوحة عند إيقاف المتابعة.',
      );
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  Future<bool> checkHealth() async {
    try {
      final response = await _client
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 4));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<double> getOptimalThreshold(String timeframe) async {
    try {
      final response = await _client
          .get(Uri.parse('$baseUrl/ai/threshold/$timeframe'))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return (data['optimal_threshold_pct'] as num?)?.toDouble() ?? 50.0;
      }
    } catch (_) {}
    return 50.0;
  }

  Future<dynamic> startAiTraining({
    required String timeframe,
    int limit = 3555,
  }) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/ai/train'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'timeframe': timeframe, 'limit': limit}),
        )
        .timeout(const Duration(seconds: 10));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(
        data['detail'] ?? 'ظپط´ظ„ ط¨ط¯ط، طھط¯ط±ظٹط¨ ط§ظ„ظ†ظ…ظˆط°ط¬',
      );
    }
    return data;
  }

  Future<dynamic> getAiTrainingStatus() async {
    final response = await _client
        .get(Uri.parse('$baseUrl/ai/train/status'))
        .timeout(const Duration(seconds: 5));
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return {'is_training': false, 'status': 'unknown'};
  }

  Future<CoinInspectionReport> inspectCoin({
    required String symbol,
    required String timeframe,
    double? minAiConfidence,
  }) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/coin/inspect'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'symbol': symbol,
            'timeframe': timeframe,
            'min_ai_confidence': minAiConfidence,
          }),
        )
        .timeout(const Duration(seconds: 25));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(data['detail'] ?? 'ظپط´ظ„ ظپط­طµ ط§ظ„ط¹ظ…ظ„ط©');
    }
    return CoinInspectionReport.fromJson(data);
  }

  Future<dynamic> runMarketScan({
    required String timeframe,
    required int topN,
    double? minAiConfidence,
    required bool notifyTelegram,
  }) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/scanner/run'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'timeframe': timeframe,
            'top_n': topN,
            'min_ai_confidence': minAiConfidence,
            'notify_telegram': notifyTelegram,
          }),
        )
        .timeout(const Duration(seconds: 45));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(
        data['detail'] ?? 'ظپط´ظ„ طھط´ط؛ظٹظ„ ط§ظ„ظ…ط§ط³ط­ ط§ظ„ظپظˆط±ظٹ',
      );
    }

    final rawList = (data['signals'] as List<dynamic>?) ?? [];
    final signals = rawList
        .map((e) => SpotSignal.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return {
      'signals': signals,
      'ai_model_loaded': data['ai_model_loaded'] == true,
      'applied_threshold_pct': (data['applied_threshold_pct'] as num?)
          ?.toDouble(),
    };
  }

  Future<List<SpotSignal>> getSignalsHistory({int limit = 25}) async {
    final response = await _client
        .get(Uri.parse('$baseUrl/signals/history?limit=$limit'))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) return [];
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final rawList = (data['signals'] as List<dynamic>?) ?? [];
    return rawList
        .map((e) => SpotSignal.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<double> getTestnetBalance() async {
    final response = await _client
        .get(Uri.parse('$baseUrl/testnet/balance'))
        .timeout(const Duration(seconds: 10));
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(data['detail'] ?? 'طھط¹ط°ط± ظ‚ط±ط§ط،ط© ط§ظ„ط±طµظٹط¯');
    }
    return (data['usdt_available'] as num?)?.toDouble() ?? 0.0;
  }

  Future<PortfolioSummary> getTestnetPortfolio() async {
    final response = await _client
        .get(Uri.parse('$baseUrl/testnet/portfolio'))
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(data['detail'] ?? 'طھط¹ط°ط± ط¬ظ„ط¨ ط§ظ„ظ…ط­ظپط¸ط©');
    }
    return PortfolioSummary.fromJson(data);
  }

  Future<TradeLedgerSummary> getTradeLedger({int limit = 50}) async {
    final response = await _client
        .get(Uri.parse('$baseUrl/testnet/trades?limit=$limit'))
        .timeout(const Duration(seconds: 10));
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(
        data['detail'] ?? 'طھط¹ط°ط± ط¬ظ„ط¨ ط³ط¬ظ„ ط§ظ„طµظپظ‚ط§طھ',
      );
    }
    return TradeLedgerSummary.fromJson(data);
  }

  Future<dynamic> executeBuy({
    required String symbol,
    required double usdtAmount,
    Map<String, dynamic>? entryContext,
    required Map<String, dynamic> protection,
  }) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/testnet/execute-buy'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'symbol': symbol,
            'usdt_amount': usdtAmount,
            'entry_context': ?entryContext,
            'protection': protection,
            'confirmed': true,
          }),
        )
        .timeout(const Duration(seconds: 20));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(
        data['detail'] ?? 'ظپط´ظ„ طھظ†ظپظٹط° ط£ظ…ط± ط§ظ„ط´ط±ط§ط،',
      );
    }
    return data;
  }

  Future<dynamic> executeSell({
    required String symbol,
    required String requestId,
    double? quantity,
  }) async {
    if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(requestId)) {
      throw ArgumentError('Invalid sale request id');
    }
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/testnet/execute-sell'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'symbol': symbol,
              'request_id': requestId,
              'quantity': quantity,
              'confirmed': true,
            }),
          )
          .timeout(const Duration(seconds: 20));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 500 ||
          (data['detail'] is Map &&
              (data['detail'] as Map)['code'] ==
                  'sell_reconciliation_required')) {
        throw SellReconciliationException(requestId);
      }
      if (response.statusCode != 200) {
        throw Exception(
          data['detail'] ?? 'ظپط´ظ„ طھظ†ظپظٹط° ط£ظ…ط± ط§ظ„ط¨ظٹط¹',
        );
      }
      if (data['status'] != 'executed' ||
          data['settlement_status'] != 'recorded') {
        throw SellReconciliationException(requestId);
      }
      return data;
    } on TimeoutException {
      throw SellReconciliationException(requestId);
    } on http.ClientException {
      throw SellReconciliationException(requestId);
    } on FormatException {
      throw SellReconciliationException(requestId);
    }
  }

  Future<Map<String, dynamic>> reconcileSell(String requestId) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/testnet/reconcile-sell'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'request_id': requestId}),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw SellReconciliationException(requestId);
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<dynamic> calculatePositionSize({
    required String symbol,
    required double entryPrice,
    required double stopLoss,
    double riskPct = 1.5,
  }) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/risk/position-size'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'symbol': symbol,
            'entry_price': entryPrice,
            'stop_loss': stopLoss,
            'risk_pct': riskPct,
          }),
        )
        .timeout(const Duration(seconds: 12));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(data['detail'] ?? 'ظپط´ظ„ ط­ط³ط§ط¨ ط­ط¬ظ… ط§ظ„ظ…ط±ظƒط²');
    }
    return data;
  }

  Future<dynamic> getPositionGuardStatus() async {
    final response = await _client
        .get(Uri.parse('$baseUrl/risk/guard/status'))
        .timeout(const Duration(seconds: 8));
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return {'guard_enabled': true, 'positions': [], 'recent_logs': []};
  }

  Future<dynamic> registerGuardedPosition({
    required String symbol,
    required double quantity,
    required double entryPrice,
    required double stopLoss,
    required double takeProfit1,
    double? takeProfit2,
    bool breakEvenEnabled = true,
    bool trailingStopEnabled = true,
    double trailingStopPct = 1.2,
    String? timeframe,
    int strategyRevision = 0,
    String? entryAuditId,
    String? orderId,
  }) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/risk/guard/register'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'symbol': symbol,
            'quantity': quantity,
            'entry_price': entryPrice,
            'stop_loss': stopLoss,
            'take_profit_1': takeProfit1,
            'take_profit_2': takeProfit2,
            'break_even_enabled': breakEvenEnabled,
            'trailing_stop_enabled': trailingStopEnabled,
            'trailing_stop_pct': trailingStopPct,
            'timeframe': timeframe,
            'strategy_revision': strategyRevision,
            'entry_audit_id': ?entryAuditId,
            'order_id': ?orderId,
          }),
        )
        .timeout(const Duration(seconds: 10));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(
        data['detail'] ?? 'ظپط´ظ„ طھط³ط¬ظٹظ„ ط§ظ„طµظپظ‚ط© ظپظٹ ط§ظ„ظ…ط±ط§ظ‚ط¨',
      );
    }
    return data;
  }

  Future<void> removeGuardedPosition(String symbol) async {
    final encoded = Uri.encodeComponent(symbol);
    await _client
        .delete(Uri.parse('$baseUrl/risk/guard/$encoded'))
        .timeout(const Duration(seconds: 8));
  }

  Future<bool> togglePositionGuard(bool enabled) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/risk/guard/toggle'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'enabled': enabled}),
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['guard_enabled'] == true;
    }
    return enabled;
  }

  Future<PortfolioBacktestResult> runPortfolioBacktest({
    required List<String> symbols,
    required String timeframe,
    required int candles,
    required double initialCapital,
    required double tradeAmountUsdt,
    required bool useAiFilter,
    double? minAiConfidence,
    double slMult = 1.4,
    double tpMult = 2.2,
  }) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/backtest/portfolio'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'symbols': symbols,
            'timeframe': timeframe,
            'candles': candles,
            'initial_capital': initialCapital,
            'trade_amount_usdt': tradeAmountUsdt,
            'use_ai_filter': useAiFilter,
            'min_ai_confidence': minAiConfidence,
            'sl_mult': slMult,
            'tp_mult': tpMult,
          }),
        )
        .timeout(const Duration(seconds: 45));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if ((response.statusCode ~/ 10) != 20) {
      throw Exception(data['detail'] ?? 'فشل تنفيذ الاختبار الرجعي');
    }
    return PortfolioBacktestResult.fromJson(data);
  }

  Future<List<OptimizeConfigItem>> optimizeSymbolStrategy({
    required String symbol,
    required String timeframe,
    required int candles,
    required double initialCapital,
    required double tradeAmountUsdt,
  }) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/backtest/optimize'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'symbol': symbol,
            'timeframe': timeframe,
            'candles': candles,
            'initial_capital': initialCapital,
            'trade_amount_usdt': tradeAmountUsdt,
          }),
        )
        .timeout(const Duration(seconds: 65));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if ((response.statusCode ~/ 10) != 20) {
      throw Exception(data['detail'] ?? 'فشل تحسين الاستراتيجية');
    }
    return (data['best_configs'] as List<dynamic>? ?? [])
        .map((e) => OptimizeConfigItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> runWalkForward({
    required String symbol,
    required String timeframe,
    int candles = 1555,
  }) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/backtest/walk-forward'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'symbol': symbol,
            'timeframe': timeframe,
            'candles': candles,
          }),
        )
        .timeout(const Duration(seconds: 125));
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if ((response.statusCode ~/ 10) != 20) {
      throw Exception(data['detail'] ?? 'تعذر التحقق الزمني.');
    }
    return data;
  }
}
