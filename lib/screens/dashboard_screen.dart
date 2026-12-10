import 'dart:async';
import 'package:flutter/material.dart';
import '../models/coin_report.dart';
import '../models/portfolio_holding.dart';
import '../models/spot_signal.dart';
import '../models/trade_record.dart';
import '../services/quant_api_service.dart';
import '../widgets/coin_inspection_tab_view.dart';
import '../widgets/order_dialogs.dart';
import '../widgets/portfolio_tab_view.dart';
import '../widgets/signals_tab_view.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final QuantApiService _api = QuantApiService();

  bool _isServerOnline = false;
  double? _testnetBalance;
  bool _isLoadingBalance = false;
  bool _isLoadingPortfolio = false;
  bool _isScanning = false;
  bool _isTrainingAi = false;
  bool _aiModelLoaded = false;

  String _selectedTimeframe = '1h';
  int _topCoins = 35;
  bool _useAutoThreshold = true;
  double _minAiConfidence = 41.8;
  double? _appliedThresholdPct;
  bool _notifyTelegram = true;

  List<SpotSignal> _liveSignals = [];
  List<SpotSignal> _historySignals = [];
  PortfolioSummary? _portfolio;
  TradeLedgerSummary? _tradeLedger;
  String? _statusMessage;

  final List<String> _timeframes = ['1s', '5s', '15s', '30s', '1m', '5m', '15m', '1h', '4h', '1d'];

  final TextEditingController _inspectSymbolController =
      TextEditingController(text: 'SOL/USDT');
  bool _isInspectingCoin = false;
  bool _isAutoRefreshCoin = true;
  Timer? _liveChartTimer;
  DateTime? _lastCoinUpdateAt;
  CoinInspectionReport? _coinReport;
  String? _inspectError;

  @override
  void initState() {
    super.initState();
    _initAndStartLiveFeed();
  }

  Future<void> _initAndStartLiveFeed() async {
    await _refreshDashboard();
    if (_isServerOnline) {
      await _runCoinInspection();
      _startLiveChartTimer();
    }
  }

  void _startLiveChartTimer() {
    _liveChartTimer?.cancel();
    if (!_isAutoRefreshCoin) return;
    final intervalSec = _selectedTimeframe.endsWith('s') ? 2 : 5;
    _liveChartTimer = Timer.periodic(Duration(seconds: intervalSec), (_) {
      if (!mounted || !_isServerOnline || !_isAutoRefreshCoin || _isInspectingCoin) {
        return;
      }
      _runCoinInspection(null, true);
    });
  }

  @override
  void dispose() {
    _liveChartTimer?.cancel();
    _inspectSymbolController.dispose();
    super.dispose();
  }

  Future<void> _refreshDashboard() async {
    final online = await _api.checkHealth();
    if (!mounted) return;
    setState(() => _isServerOnline = online);

    if (online) {
      await Future.wait([
        if (_useAutoThreshold) _syncOptimalThreshold(_selectedTimeframe),
        _loadPortfolio(),
        _loadHistory(),
      ]);
    }
  }

  Future<void> _syncOptimalThreshold(String timeframe) async {
    final optimal = await _api.getOptimalThreshold(timeframe);
    if (!mounted) return;
    setState(() {
      _minAiConfidence = optimal.clamp(30.0, 80.0);
    });
  }

  Future<void> _loadPortfolio() async {
    setState(() {
      _isLoadingBalance = true;
      _isLoadingPortfolio = true;
      _statusMessage = null;
    });
    try {
      final results = await Future.wait([
        _api.getTestnetPortfolio(),
        _api.getTradeLedger(),
      ]);
      if (!mounted) return;
      final summary = results[0] as PortfolioSummary;
      final ledger = results[1] as TradeLedgerSummary;
      setState(() {
        _portfolio = summary;
        _testnetBalance = summary.usdtAvailable;
        _tradeLedger = ledger;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _statusMessage = 'تنبيه المحفظة: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingBalance = false;
          _isLoadingPortfolio = false;
        });
      }
    }
  }

  Future<void> _loadHistory() async {
    try {
      final history = await _api.getSignalsHistory(limit: 25);
      if (!mounted) return;
      setState(() => _historySignals = history);
    } catch (_) {}
  }

  Future<void> _triggerScan() async {
    setState(() {
      _isScanning = true;
      _statusMessage = null;
    });

    try {
      final result = await _api.runMarketScan(
        timeframe: _selectedTimeframe,
        topN: _topCoins,
        minAiConfidence: _useAutoThreshold ? null : _minAiConfidence,
        notifyTelegram: _notifyTelegram,
      );

      if (!mounted) return;
      final signals = result['signals'] as List<SpotSignal>;
      final applied = (result['applied_threshold_pct'] as num?)?.toDouble();

      setState(() {
        _aiModelLoaded = result['ai_model_loaded'] as bool;
        _appliedThresholdPct = applied;
        if (_useAutoThreshold && applied != null) {
          _minAiConfidence = applied.clamp(30.0, 80.0);
        }
        _liveSignals = signals;
        final threshLabel =
            applied != null ? ' (عتبة AI: ${applied.toStringAsFixed(1)}%)' : '';
        _statusMessage = signals.isEmpty
            ? 'اكتمل الفحص على فريم $_selectedTimeframe$threshLabel: لا توجد عملات تطابق جميع الشروط حالياً.'
            : 'تم العثور على ${signals.length} فرصة شراء فوري على فريم $_selectedTimeframe$threshLabel.';
      });
      await _loadHistory();
    } catch (e) {
      if (!mounted) return;
      setState(() => _statusMessage = 'خطأ أثناء الفحص: $e');
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Future<void> _trainCurrentTimeframeModel() async {
    if (_selectedTimeframe.endsWith('s')) {
      setState(() {
        _statusMessage = 'اختر فريم 1m أو 15m أو 1h أولاً لتدريب نموذج الذكاء الاصطناعي عليه.';
      });
      return;
    }

    setState(() {
      _isTrainingAi = true;
      _statusMessage = 'بدء تدريب نموذج LightGBM على فريم $_selectedTimeframe (3555 شمعة)...';
    });

    try {
      await _api.startAiTraining(timeframe: _selectedTimeframe, limit: 3555);
      while (mounted) {
        await Future.delayed(const Duration(seconds: 3));
        final st = await _api.getAiTrainingStatus();
        if (!mounted) return;
        final running = st['is_training'] as bool? ?? false;
        final msg = st['message'] as String? ?? '';
        setState(() => _statusMessage = msg);
        if (!running) {
          setState(() => _isTrainingAi = false);
          if (st['status'] == 'completed') {
            if (_useAutoThreshold) {
              await _syncOptimalThreshold(_selectedTimeframe);
            }
            await _runCoinInspection();
          }
          break;
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isTrainingAi = false;
        _statusMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _runCoinInspection([String? customSymbol, bool silent = false]) async {
    final target = (customSymbol ?? _inspectSymbolController.text).trim();
    if (target.isEmpty) return;
    if (customSymbol != null) {
      _inspectSymbolController.text = customSymbol;
    }

    if (!silent) {
      setState(() {
        _isInspectingCoin = true;
        _inspectError = null;
      });
    } else {
      _isInspectingCoin = true;
    }

    try {
      final report = await _api.inspectCoin(
        symbol: target,
        timeframe: _selectedTimeframe,
        minAiConfidence: _useAutoThreshold ? null : _minAiConfidence,
      );
      if (!mounted) return;
      setState(() {
        _coinReport = report;
        _inspectError = null;
        _lastCoinUpdateAt = DateTime.now();
      });
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(
          () => _inspectError = e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isInspectingCoin = false);
      }
    }
  }

  Future<void> _onChartTimeframeChanged(String newTimeframe) async {
    if (_selectedTimeframe == newTimeframe) return;
    setState(() => _selectedTimeframe = newTimeframe);
    _startLiveChartTimer();
    if (_useAutoThreshold && _isServerOnline) {
      await _syncOptimalThreshold(newTimeframe);
    }
    await _runCoinInspection();
  }

  void _onAutoRefreshChanged(bool enabled) {
    setState(() => _isAutoRefreshCoin = enabled);
    if (enabled) {
      _runCoinInspection(null, true);
      _startLiveChartTimer();
    } else {
      _liveChartTimer?.cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: 4,
        child: Scaffold(
          backgroundColor: const Color(0xFF0E131D),
          appBar: AppBar(
            backgroundColor: const Color(0xFF151C2B),
            elevation: 0,
            title: const Row(
              children: [
                Icon(Icons.auto_graph, color: Color(0xFFF0B90B)),
                SizedBox(width: 10),
                Text(
                  'منصة التحليل الكمي والذكاء الاصطناعي (Spot Only)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            actions: [
              _buildServerBadge(),
              const SizedBox(width: 12),
              _buildBalanceBadge(),
              const SizedBox(width: 12),
              IconButton(
                tooltip: 'تحديث الاتصال والمحفظة',
                onPressed: _refreshDashboard,
                icon: const Icon(Icons.refresh, color: Colors.white70),
              ),
              const SizedBox(width: 12),
            ],
            bottom: const TabBar(
              indicatorColor: Color(0xFFF0B90B),
              labelColor: Color(0xFFF0B90B),
              unselectedLabelColor: Colors.white60,
              tabs: [
                Tab(icon: Icon(Icons.radar), text: 'الماسح الفوري المباشر'),
                Tab(
                  icon: Icon(Icons.account_balance_wallet_outlined),
                  text: 'المحفظة والصفقات المفتوحة',
                ),
                Tab(icon: Icon(Icons.history), text: 'سجل الإشارات المحفوظة'),
                Tab(
                  icon: Icon(Icons.fact_check_outlined),
                  text: 'فحص وتقرير عملة',
                ),
              ],
            ),
          ),
          body: Column(
            children: [
              _buildControlBar(),
              if (_statusMessage != null) _buildStatusBanner(),
              Expanded(
                child: TabBarView(
                  children: [
                    SignalsTabView(
                      signals: _liveSignals,
                      emptyText: 'اضغط على "بدء فحص السوق" للبحث عن فرص شراء فوري.',
                      onBuyPressed: (sig) => showBuyConfirmationDialog(
                        context: context,
                        api: _api,
                        signal: sig,
                        onOrderSuccess: _loadPortfolio,
                      ),
                    ),
                    PortfolioTabView(
                      isLoadingPortfolio: _isLoadingPortfolio,
                      portfolio: _portfolio,
                      tradeLedger: _tradeLedger,
                      onRefreshPressed: _loadPortfolio,
                      onSellPressed: (holding) => showSellConfirmationDialog(
                        context: context,
                        api: _api,
                        holding: holding,
                        onOrderSuccess: _loadPortfolio,
                      ),
                    ),
                    SignalsTabView(
                      signals: _historySignals,
                      emptyText: 'لا توجد إشارات محفوظة في قاعدة البيانات بعد.',
                      onBuyPressed: (sig) => showBuyConfirmationDialog(
                        context: context,
                        api: _api,
                        signal: sig,
                        onOrderSuccess: _loadPortfolio,
                      ),
                    ),
                    CoinInspectionTabView(
                      symbolController: _inspectSymbolController,
                      selectedTimeframe: _selectedTimeframe,
                      isAutoRefresh: _isAutoRefreshCoin,
                      lastUpdatedAt: _lastCoinUpdateAt,
                      isInspecting: _isInspectingCoin,
                      isTrainingAi: _isTrainingAi,
                      isServerOnline: _isServerOnline,
                      report: _coinReport,
                      errorMessage: _inspectError,
                      onTimeframeChanged: _onChartTimeframeChanged,
                      onAutoRefreshChanged: _onAutoRefreshChanged,
                      onTrainAiPressed: _trainCurrentTimeframeModel,
                      onInspectPressed: ([sym]) => _runCoinInspection(sym),
                      onBuyPressed: (sig) => showBuyConfirmationDialog(
                        context: context,
                        api: _api,
                        signal: sig,
                        onOrderSuccess: _loadPortfolio,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2232),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF2D3A52)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Color(0xFFF0B90B), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(_statusMessage!, style: const TextStyle(color: Colors.white)),
          ),
          if (_aiModelLoaded)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.teal.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _appliedThresholdPct != null
                    ? 'نموذج AI نشط (${_appliedThresholdPct!.toStringAsFixed(1)}%)'
                    : 'نموذج AI نشط',
                style: const TextStyle(color: Colors.tealAccent, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildServerBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _isServerOnline
            ? Colors.green.withValues(alpha: 0.15)
            : Colors.red.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _isServerOnline ? Colors.greenAccent : Colors.redAccent,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.circle,
            size: 10,
            color: _isServerOnline ? Colors.greenAccent : Colors.redAccent,
          ),
          const SizedBox(width: 6),
          Text(
            _isServerOnline ? 'الخادم متصل (8555)' : 'الخادم غير متصل',
            style: TextStyle(
              color: _isServerOnline ? Colors.greenAccent : Colors.redAccent,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1F293D),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0B90B).withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.account_balance_wallet, size: 16, color: Color(0xFFF0B90B)),
          const SizedBox(width: 6),
          Text(
            _isLoadingBalance
                ? 'جاري القراءة...'
                : _testnetBalance != null
                    ? 'Testnet: ${_testnetBalance!.toStringAsFixed(2)} USDT'
                    : 'Testnet: --',
            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildControlBar() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF151C2B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF253047)),
      ),
      child: Wrap(
        spacing: 20,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('الفريم الزمني:', style: TextStyle(color: Colors.white70)),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _selectedTimeframe,
                dropdownColor: const Color(0xFF1A2232),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                items: _timeframes
                    .map((tf) => DropdownMenuItem(value: tf, child: Text(tf)))
                    .toList(),
                onChanged: (val) async {
                  if (val != null) {
                    await _onChartTimeframeChanged(val);
                  }
                },
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('أعلى العملات سيولة:', style: TextStyle(color: Colors.white70)),
              const SizedBox(width: 8),
              DropdownButton<int>(
                value: _topCoins,
                dropdownColor: const Color(0xFF1A2232),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                items: [15, 25, 35, 50]
                    .map((n) => DropdownMenuItem(value: n, child: Text('$n عملة')))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _topCoins = val);
                },
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                value: _useAutoThreshold,
                activeColor: Colors.tealAccent,
                checkColor: Colors.black,
                onChanged: (val) async {
                  final enabled = val ?? true;
                  setState(() => _useAutoThreshold = enabled);
                  if (enabled && _isServerOnline) {
                    await _syncOptimalThreshold(_selectedTimeframe);
                  }
                },
              ),
              Text(
                _useAutoThreshold
                    ? 'عتبة AI المثلى (تلقائي): ${_minAiConfidence.toStringAsFixed(1)}%'
                    : 'الحد الأدنى لثقة AI: ${_minAiConfidence.toInt()}%',
                style: TextStyle(
                  color: _useAutoThreshold ? Colors.tealAccent : Colors.white70,
                  fontWeight: _useAutoThreshold ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              if (!_useAutoThreshold)
                SizedBox(
                  width: 140,
                  child: Slider(
                    value: _minAiConfidence,
                    min: 30,
                    max: 80,
                    divisions: 10,
                    activeColor: const Color(0xFFF0B90B),
                    onChanged: (val) => setState(() => _minAiConfidence = val),
                  ),
                ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                value: _notifyTelegram,
                activeColor: const Color(0xFFF0B90B),
                onChanged: (val) => setState(() => _notifyTelegram = val ?? true),
              ),
              const Text('إرسال لتيليجرام', style: TextStyle(color: Colors.white70)),
            ],
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF0B90B),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: (_isScanning || !_isServerOnline) ? null : _triggerScan,
            icon: _isScanning
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                  )
                : const Icon(Icons.search),
            label: Text(
              _isScanning ? 'جاري فحص السوق...' : 'بدء فحص السوق',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}