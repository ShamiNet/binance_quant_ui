import 'dart:async';

import 'package:flutter/material.dart';

import '../models/coin_report.dart';
import '../models/portfolio_holding.dart';
import '../models/spot_signal.dart';
import '../models/trade_record.dart';
import '../services/quant_api_service.dart';
import '../widgets/coin_inspection_tab_view.dart';
import '../widgets/dashboard/dashboard_app_bar_widgets.dart';
import '../widgets/dashboard/scanner_control_bar.dart';
import '../widgets/info_explain_box.dart';
import '../widgets/order_dialogs.dart';
import '../widgets/portfolio_tab_view.dart';
import '../widgets/signals_tab_view.dart';
import '../widgets/backtest_tab_view.dart';
import '../widgets/api_access_button.dart';
import '../widgets/auto_training_panel.dart';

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

  static const List<String> _timeframes = [
    '1s',
    '5s',
    '15s',
    '30s',
    '1m',
    '5m',
    '15m',
    '1h',
    '4h',
    '1d',
  ];

  final TextEditingController _inspectSymbolController = TextEditingController(
    text: 'SOL/USDT',
  );
  bool _isInspectingCoin = false;
  bool _isAutoRefreshCoin = true;
  Timer? _liveChartTimer;
  DateTime? _lastCoinUpdateAt;
  CoinInspectionReport? _coinReport;
  String? _inspectError;

  @override
  void initState() {
    super.initState();
    ExplainModeController.ensureInitialized();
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
      if (!mounted ||
          !_isServerOnline ||
          !_isAutoRefreshCoin ||
          _isInspectingCoin) {
        return;
      }
      _runCoinInspection(null, true);
    });
  }

  @override
  void dispose() {
    _liveChartTimer?.cancel();
    _inspectSymbolController.dispose();
    _api.close();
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
        final threshLabel = applied != null
            ? ' (عتبة AI: ${applied.toStringAsFixed(1)}%)'
            : '';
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
      _statusMessage =
          'بدء تدريب نموذج LightGBM على فريم $_selectedTimeframe (3555 شمعة)...';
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

  Future<void> _runCoinInspection([
    String? customSymbol,
    bool silent = false,
  ]) async {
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
        length: 6,
        child: Scaffold(
          backgroundColor: const Color.fromARGB(255, 10, 18, 30),
          appBar: AppBar(
            backgroundColor: const Color.fromARGB(255, 19, 32, 49),
            elevation: 0,
            title: const Row(
              children: [
                Icon(
                  Icons.auto_graph,
                  color: Color.fromARGB(255, 243, 192, 91),
                ),
                SizedBox(width: 10),
                Flexible(
                  child: Text(
                    'ارتقاء | منصة التحليل الكمي',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            actions: [
              ApiAccessButton(onSaved: _refreshDashboard),
              ExplainModeSwitch(
                compact: MediaQuery.of(context).size.width <= 1050,
              ),
              const SizedBox(width: 10),
              ServerStatusBadge(isServerOnline: _isServerOnline),
              const SizedBox(width: 10),
              TestnetBalanceBadge(
                isLoadingBalance: _isLoadingBalance,
                testnetBalance: _testnetBalance,
              ),
              const SizedBox(width: 8),
              InfoExplainBox(
                title: 'زر تحديث البيانات الشامل',
                benefit: 'يعيد فحص الاتصال بالخادم ويحدّث رصيد محفظة Testnet وسجل الإشارات المحفوظة.',
                howToUse: 'اضغط عليه إذا أعدت تشغيل الخادم الخلفي أو أردت مزامنة رصيدك فوراً.',
                accentColor: Colors.white70,
                child: IconButton(
                  tooltip: 'تحديث الاتصال والمحفظة',
                  onPressed: _refreshDashboard,
                  icon: const Icon(Icons.refresh, color: Colors.white70),
                ),
              ),
              const SizedBox(width: 10),
            ],
            bottom: const TabBar(
              padding: EdgeInsets.fromLTRB(18, 4, 18, 12),
              labelColor: Color.fromARGB(255, 67, 211, 218),
              unselectedLabelColor: Colors.white60,
              tabs: [
                Tab(icon: Icon(Icons.radar), text: 'الماسح المباشر'),
                Tab(
                  icon: Icon(Icons.account_balance_wallet_outlined),
                  text: 'المحفظة',
                ),
                Tab(icon: Icon(Icons.history), text: 'سجل الإشارات'),
                Tab(
                  icon: Icon(Icons.fact_check_outlined),
                  text: 'تحليل العملة',
                ),
                Tab(icon: Icon(Icons.query_stats), text: 'الاختبار الرجعي'),
                Tab(icon: Icon(Icons.model_training), text: 'حالة التدريب'),
              ],
            ),
          ),
          body: Column(
            children: [
              if (_statusMessage != null)
                DashboardStatusBanner(
                  message: _statusMessage!,
                  aiModelLoaded: _aiModelLoaded,
                  appliedThresholdPct: _appliedThresholdPct,
                ),
              Expanded(
                child: TabBarView(
                  children: [
                    Column(
                      children: [
                        ScannerControlBar(
                          selectedTimeframe: _selectedTimeframe,
                          timeframes: _timeframes,
                          topCoins: _topCoins,
                          useAutoThreshold: _useAutoThreshold,
                          minAiConfidence: _minAiConfidence,
                          notifyTelegram: _notifyTelegram,
                          isScanning: _isScanning,
                          isServerOnline: _isServerOnline,
                          onTimeframeChanged: _onChartTimeframeChanged,
                          onTopCoinsChanged: (val) =>
                              setState(() => _topCoins = val),
                          onAutoThresholdChanged: (enabled) async {
                            setState(() => _useAutoThreshold = enabled);
                            if (enabled && _isServerOnline) {
                              await _syncOptimalThreshold(_selectedTimeframe);
                            }
                          },
                          onMinConfidenceChanged: (val) =>
                              setState(() => _minAiConfidence = val),
                          onNotifyTelegramChanged: (val) =>
                              setState(() => _notifyTelegram = val),
                          onStartScanPressed: _triggerScan,
                        ),
                        Expanded(
                          child: SignalsTabView(
                            signals: _liveSignals,
                            emptyText: 'اضغط على "بدء فحص السوق" للبحث عن فرص شراء فوري.',
                            onBuyPressed: (sig) => showBuyConfirmationDialog(
                              context: context,
                              api: _api,
                              signal: sig,
                              onOrderSuccess: _loadPortfolio,
                            ),
                          ),
                        ),
                      ],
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
                    Column(
                      children: [
                        HistoryHeaderBanner(
                          signalsCount: _historySignals.length,
                          onRefreshPressed: _loadHistory,
                        ),
                        Expanded(
                          child: SignalsTabView(
                            signals: _historySignals,
                            emptyText:
                                'لا توجد إشارات محفوظة في قاعدة البيانات بعد.',
                            onBuyPressed: (sig) => showBuyConfirmationDialog(
                              context: context,
                              api: _api,
                              signal: sig,
                              onOrderSuccess: _loadPortfolio,
                            ),
                          ),
                        ),
                      ],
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
                    BacktestTabView(apiService: _api),
                    const AutoTrainingTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
