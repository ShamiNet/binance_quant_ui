import 'dart:async';

import 'package:flutter/material.dart';

import '../models/coin_report.dart';
import '../models/guard_status.dart';
import '../models/protection_report.dart';
import '../models/portfolio_holding.dart';
import '../models/spot_signal.dart';
import '../models/trade_record.dart';
import '../quant_theme.dart';
import '../services/quant_api_service.dart';
import '../services/chart_defaults.dart';
import '../widgets/inspection/chart_defaults_dialog.dart';
import '../widgets/api_access_button.dart';
import '../widgets/auto_training_panel.dart';
import '../widgets/learning_assistant.dart';
import '../widgets/backtest_tab_view.dart';
import '../widgets/coin_inspection_tab_view.dart';
import '../widgets/dashboard/dashboard_app_bar_widgets.dart';
import '../widgets/dashboard/scanner_control_bar.dart';
import '../widgets/info_explain_box.dart';
import '../widgets/order_dialogs.dart';
import '../widgets/portfolio_tab_view.dart';
import '../widgets/paper_trial_panel.dart';
import '../widgets/signals_tab_view.dart';

class DashboardScreen extends StatefulWidget {
  final ChartDefaultsStore? defaultsStore;
  const DashboardScreen({super.key, this.defaultsStore});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final QuantApiService _api = QuantApiService();
  late final ChartDefaultsStore _defaultsStore;
  ChartDefaults _startupDefaults = const ChartDefaults();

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
  String? _guardWarning;
  TradeLedgerSummary? _tradeLedger;
  List<GuardedPosition> _guardedPositions = [];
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
    _defaultsStore = widget.defaultsStore ?? ChartDefaultsStore();
    _restoreDefaultsAndStart();
  }

  Future<void> _restoreDefaultsAndStart() async {
    final defaults = await _defaultsStore.load();
    if (!mounted) return;
    setState(() {
      _startupDefaults = defaults;
      _inspectSymbolController.text = defaults.symbol;
      _selectedTimeframe = defaults.timeframe;
    });
    await _initAndStartLiveFeed();
  }

  Future<void> _editStartupDefaults() async {
    final saved = await showDialog<ChartDefaults>(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          ChartDefaultsDialog(initial: _startupDefaults, store: _defaultsStore),
    );
    if (!mounted || saved == null) return;
    setState(() => _startupDefaults = saved);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('حُفظت الإعدادات؛ ستُطبّق عند تشغيل التطبيق مجدداً.'),
      ),
    );
  }

  Future<void> _initAndStartLiveFeed() async {
    final online = await _api.checkHealth();
    if (!mounted) return;
    setState(() => _isServerOnline = online);

    if (online) {
      await Future.wait([
        if (_useAutoThreshold) _syncOptimalThreshold(_selectedTimeframe),
        _loadPortfolio(),
        _runCoinInspection(),
        _loadHistory(),
      ]);
      if (mounted) {
        _startLiveChartTimer();
      }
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
        _runCoinInspection(null, true),
        _loadHistory(),
      ]);
    }
  }

  Future<void> _onOrderCompleted() async {
    await Future.wait([_loadPortfolio(), _runCoinInspection(null, true)]);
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
        _api.getTradeLedger(limit: 120),
        _api.getPositionGuardStatus().catchError((_) => <String, dynamic>{}),
      ]);
      if (!mounted) return;
      final summary = results[0] as PortfolioSummary;
      final ledger = results[1] as TradeLedgerSummary;
      final guardRaw = results[2] as Map<String, dynamic>;
      final guardPositions = guardRaw.isNotEmpty
          ? PositionGuardStatus.fromJson(guardRaw).positions
          : _guardedPositions;

      setState(() {
        _portfolio = summary;
        _testnetBalance = summary.usdtAvailable;
        _tradeLedger = ledger;
        _guardedPositions = guardPositions;
        _guardWarning = protectionWarning(guardRaw);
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
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompactScreen = screenWidth <= 1080;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: 7,
        initialIndex: 0,
        child: Scaffold(
          floatingActionButton: Builder(
            builder: (tabContext) => AssistantLauncher(
              api: _api,
              contextSnapshot: () {
                final index = DefaultTabController.of(tabContext).index;
                const screens = [
                  'الشارت وتحليل العملة',
                  'الماسح المباشر',
                  'المحفظة',
                  'سجل الإشارات',
                  'الاختبار الرجعي',
                  'حالة التدريب',
                  'تجربة 25 دولار',
                ];
                return {
                  'screen': screens[index],
                  'symbol': index == 0
                      ? (_coinReport?.symbol ??
                            _inspectSymbolController.text.trim())
                      : '',
                  'timeframe': index == 6
                      ? '15m'
                      : index <= 1
                      ? _selectedTimeframe
                      : '',
                  'captured_at': DateTime.now().toUtc().toIso8601String(),
                };
              },
            ),
          ),
          backgroundColor: QuantTheme.background,
          appBar: AppBar(
            backgroundColor: QuantTheme.surface,
            elevation: 0,
            toolbarHeight: 72,
            titleSpacing: 18,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        QuantTheme.amber.withValues(alpha: 0.28),
                        QuantTheme.cyan.withValues(alpha: 0.14),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: QuantTheme.amber.withValues(alpha: 0.5),
                    ),
                  ),
                  child: const Icon(
                    Icons.auto_graph_rounded,
                    color: QuantTheme.amber,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Flexible(
                        child: Text(
                          'ارتقاء | منصة التحليل الكمي',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: QuantTheme.textPrimary,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ),
                      if (!isCompactScreen) ...[
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: QuantTheme.pillBadgeDecoration(
                            QuantTheme.cyan,
                            radius: 6,
                          ),
                          child: const Text(
                            'QUANT AI',
                            style: TextStyle(
                              color: QuantTheme.cyan,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              Container(
                decoration: BoxDecoration(
                  color: QuantTheme.raised,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: QuantTheme.line),
                ),
                child: ApiAccessButton(onSaved: _refreshDashboard),
              ),
              const SizedBox(width: 8),
              ExplainModeSwitch(compact: isCompactScreen),
              const SizedBox(width: 8),
              ServerStatusBadge(isServerOnline: _isServerOnline),
              const SizedBox(width: 8),
              TestnetBalanceBadge(
                isLoadingBalance: _isLoadingBalance,
                testnetBalance: _testnetBalance,
              ),
              const SizedBox(width: 8),
              InfoExplainBox(
                title: 'زر تحديث البيانات الشامل',
                benefit: 'يعيد فحص الاتصال بالخادم ويحدّث رصيد محفظة Testnet وسجل الإشارات المحفوظة.',
                howToUse: 'اضغط عليه إذا أعدت تشغيل الخادم الخلفي أو أردت مزامنة رصيدك فوراً.',
                accentColor: QuantTheme.cyan,
                child: Container(
                  decoration: BoxDecoration(
                    color: QuantTheme.raised,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: QuantTheme.line),
                  ),
                  child: IconButton(
                    tooltip: 'تحديث الاتصال والمحفظة',
                    onPressed: _refreshDashboard,
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 20,
                      color: QuantTheme.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(56),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: QuantTheme.line, width: 1),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: QuantTheme.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: QuantTheme.line),
                  ),
                  child: TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    dividerColor: Colors.transparent,
                    labelPadding: const EdgeInsets.symmetric(horizontal: 12),
                    tabs: const [
                      Tab(
                        height: 36,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.candlestick_chart_outlined, size: 17),
                            SizedBox(width: 7),
                            Text('الشارت وتحليل العملة'),
                          ],
                        ),
                      ),
                      Tab(
                        height: 36,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.radar_rounded, size: 17),
                            SizedBox(width: 7),
                            Text('الماسح المباشر'),
                          ],
                        ),
                      ),
                      Tab(
                        height: 36,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 17,
                            ),
                            SizedBox(width: 7),
                            Text('المحفظة'),
                          ],
                        ),
                      ),
                      Tab(
                        height: 36,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.history_rounded, size: 17),
                            SizedBox(width: 7),
                            Text('سجل الإشارات'),
                          ],
                        ),
                      ),
                      Tab(
                        height: 36,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.query_stats_rounded, size: 17),
                            SizedBox(width: 7),
                            Text('الاختبار الرجعي'),
                          ],
                        ),
                      ),
                      Tab(
                        height: 36,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.model_training_rounded, size: 17),
                            SizedBox(width: 7),
                            Text('حالة التدريب'),
                          ],
                        ),
                      ),
                      Tab(
                        text: 'تجربة 25\$',
                        icon: Icon(Icons.science_outlined, size: 17),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          body: Column(
            children: [
              if (_guardWarning != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  color: Colors.red.shade900,
                  child: Text(_guardWarning!, style: const TextStyle(color: Colors.white)),
                ),
              if (_statusMessage != null)
                DashboardStatusBanner(
                  message: _statusMessage!,
                  aiModelLoaded: _aiModelLoaded,
                  appliedThresholdPct: _appliedThresholdPct,
                ),
              Expanded(
                child: TabBarView(
                  children: [
                    CoinInspectionTabView(
                      onDefaultsPressed: _editStartupDefaults,
                      symbolController: _inspectSymbolController,
                      selectedTimeframe: _selectedTimeframe,
                      isAutoRefresh: _isAutoRefreshCoin,
                      lastUpdatedAt: _lastCoinUpdateAt,
                      isInspecting: _isInspectingCoin,
                      isTrainingAi: _isTrainingAi,
                      isServerOnline: _isServerOnline,
                      report: _coinReport,
                      userTrades: _tradeLedger?.trades ?? const [],
                      activePositions: _guardedPositions,
                      errorMessage: _inspectError,
                      onTimeframeChanged: _onChartTimeframeChanged,
                      onAutoRefreshChanged: _onAutoRefreshChanged,
                      onTrainAiPressed: _trainCurrentTimeframeModel,
                      onInspectPressed: ([sym]) => _runCoinInspection(sym),
                      onBuyPressed: (sig) => showBuyConfirmationDialog(
                        context: context,
                        api: _api,
                        signal: sig,
                        onOrderSuccess: _onOrderCompleted,
                      ),
                    ),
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
                              onOrderSuccess: _onOrderCompleted,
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
                        onOrderSuccess: _onOrderCompleted,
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
                              onOrderSuccess: _onOrderCompleted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    BacktestTabView(apiService: _api),
                    const AutoTrainingTab(),
                    PaperTrialPanel(api: _api),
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
