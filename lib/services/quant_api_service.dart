import 'dart:convert';

import 'package:binance_quant_ui/models/coin_report.dart';
import 'package:http/http.dart' as http;

import '../models/portfolio_holding.dart';
import '../models/spot_signal.dart';
import '../models/trade_record.dart';

typedef JsonMap = Map<String, dynamic>;

class QuantApiService {
  static const String baseUrl = 'http://127.0.0.1:8555';

  Future<bool> checkHealth() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<TradeLedgerSummary> getTradeLedger({int limit = 50}) async {
    final response = await http.get(
      Uri.parse('$baseUrl/testnet/trades?limit=$limit'),
    );
    if (response.statusCode != 200) {
      throw Exception('فشل جلب سجل الصفقات والأرباح');
    }
    final data = jsonDecode(response.body) as JsonMap;
    return TradeLedgerSummary.fromJson(data);
  }
  

  Future<CoinInspectionReport> inspectCoin({
    required String symbol,
    required String timeframe,
    double? minAiConfidence,
  }) async {
    final payload = <String, dynamic>{
      'symbol': symbol.trim(),
      'timeframe': timeframe,
    };
    if (minAiConfidence != null) {
      payload['min_ai_confidence'] = minAiConfidence;
    }

    final response = await http.post(
      Uri.parse('$baseUrl/coin/inspect'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    final data = jsonDecode(response.body) as JsonMap;
    if (response.statusCode != 200) {
      throw Exception(data['detail'] ?? 'فشل فحص العملة');
    }
    return CoinInspectionReport.fromJson(data);
  }

  Future<double> getOptimalThreshold(String timeframe) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/ai/threshold/$timeframe'))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) {
        return 42.0;
      }
      final data = jsonDecode(response.body) as JsonMap;
      return (data['optimal_threshold_pct'] as num?)?.toDouble() ?? 42.0;
    } catch (_) {
      return 42.0;
    }
  }

  Future<double> getTestnetBalance() async {
    final response = await http.get(Uri.parse('$baseUrl/testnet/balance'));
    if (response.statusCode != 200) {
      throw Exception('فشل قراءة رصيد Testnet: ${response.body}');
    }
    final data = jsonDecode(response.body) as JsonMap;
    return (data['usdt_available'] as num).toDouble();
  }

  Future<PortfolioSummary> getTestnetPortfolio() async {
    final response = await http.get(Uri.parse('$baseUrl/testnet/portfolio'));
    if (response.statusCode != 200) {
      throw Exception('فشل قراءة بيانات المحفظة: ${response.body}');
    }
    final data = jsonDecode(response.body) as JsonMap;
    return PortfolioSummary.fromJson(data);
  }

  Future<List<SpotSignal>> getSignalsHistory({int limit = 25}) async {
    final response = await http.get(
      Uri.parse('$baseUrl/signals/history?limit=$limit'),
    );
    if (response.statusCode != 200) {
      throw Exception('فشل جلب سجل الإشارات');
    }
    final data = jsonDecode(response.body) as JsonMap;
    final list = data['signals'] as List<dynamic>;
    return list.map((item) => SpotSignal.fromJson(item as JsonMap)).toList();
  }

  Future<JsonMap> runMarketScan({
    required String timeframe,
    int topN = 35,
    double? minAiConfidence,
    bool notifyTelegram = true,
  }) async {
    final payload = <String, dynamic>{
      'timeframe': timeframe,
      'top_n': topN,
      'notify_telegram': notifyTelegram,
    };
    if (minAiConfidence != null) {
      payload['min_ai_confidence'] = minAiConfidence;
    }

    final response = await http.post(
      Uri.parse('$baseUrl/scanner/run'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode != 200) {
      throw Exception('فشل تشغيل الماسح: ${response.body}');
    }

    final data = jsonDecode(response.body) as JsonMap;
    final rawSignals = data['signals'] as List<dynamic>;
    final signals = rawSignals
        .map((item) => SpotSignal.fromJson(item as JsonMap))
        .toList();

    return {
      'ai_model_loaded': data['ai_model_loaded'] as bool? ?? false,
      'applied_threshold_pct':
          (data['applied_threshold_pct'] as num?)?.toDouble() ??
          minAiConfidence ??
          42.0,
      'signals': signals,
    };
  }

  Future<JsonMap> executeTestnetBuy({
    required String symbol,
    required double usdtAmount,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/testnet/execute-buy'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'symbol': symbol,
        'usdt_amount': usdtAmount,
        'confirmed': true,
      }),
    );

    final data = jsonDecode(response.body) as JsonMap;
    if (response.statusCode != 200) {
      throw Exception(data['detail'] ?? 'فشل تنفيذ أمر الشراء');
    }
    return data;
  }

   Future<void> startAiTraining({
    required String timeframe,
    int limit = 3555,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/ai/train'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'timeframe': timeframe, 'limit': limit}),
    );
    if (response.statusCode != 200) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['detail'] ?? 'فشل بدء تدريب النموذج');
    }
  }

  Future<dynamic> getAiTrainingStatus() async {
    final response = await http.get(Uri.parse('$baseUrl/ai/train/status'));
    if (response.statusCode != 200) {
      throw Exception('تعذر قراءة حالة التدريب');
    }
    return jsonDecode(response.body);
  }

  Future<JsonMap> executeTestnetSell({
    required String symbol,
    required double quantity,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/testnet/execute-sell'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'symbol': symbol,
        'quantity': quantity,
        'confirmed': true,
      }),
    );

    final data = jsonDecode(response.body) as JsonMap;
    if (response.statusCode != 200) {
      throw Exception(data['detail'] ?? 'فشل تنفيذ أمر البيع');
    }
    return data;
  }
}
