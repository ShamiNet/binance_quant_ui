import '../widgets/header_market_price.dart';
import '../widgets/market_selection_menus.dart';
import '../services/dashboard_tabs.dart';
import '../widgets/dashboard/tab_order_dialog.dart';
import '../widgets/timeframe_opportunities_panel.dart';

import 'dart:async';

import '../services/live_chart_candles.dart';
import '../widgets/live_market_price_card.dart';

import 'package:flutter/material.dart';

import '../models/coin_report.dart';
import '../models/guard_status.dart';
import '../models/protection_report.dart';
import '../models/portfolio_holding.dart';
import '../models/spot_signal.dart';
import '../models/trade_record.dart';
import '../quant_theme.dart';
import '../services/quant_api_service.dart';
import '../services/assistant_market_snapshot.dart';
import '../widgets/inspection/inspection_formatters.dart'
    show formatCryptoPrice;
import '../services/chart_defaults.dart';
import '../widgets/inspection/chart_defaults_dialog.dart';
import '../widgets/api_access_button.dart';
import '../widgets/auto_training_panel.dart';
import '../widgets/learning_assistant.dart';
import '../widgets/binance_read_account_panel.dart';
import '../widgets/backtest_tab_view.dart';
import '../widgets/coin_inspection_tab_view.dart';
import '../widgets/dashboard/dashboard_app_bar_widgets.dart';
import '../widgets/dashboard/scanner_control_bar.dart';
import '../widgets/info_explain_box.dart';
import '../widgets/order_dialogs.dart';
import '../widgets/portfolio_tab_view.dart';
import '../widgets/paper_trial_panel.dart';
import '../widgets/paper_five_connected_panel.dart';
import '../widgets/signals_tab_view.dart';

class DashboardScreen extends StatefulWidget {
  final ChartDefaultsStore? defaultsStore;
  final DashboardTabsStore? tabsStore;
  final VoidCallback? onLogout;
  const DashboardScreen({
    super.key,
    this.defaultsStore,
    this.tabsStore,
    this.onLogout,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final QuantApiService _api = QuantApiService();
  final ValueNotifier<LiveCandleSnapshot?> _liveCandles = ValueNotifier(null);
  late final ChartDefaultsStore _defaultsStore;
  ChartDefaults _startupDefaults = const ChartDefaults();
  int _selectionVersion = 0;
  Future<void> _selectionWrite = Future<void>.value();

  bool _isServerOnline = false;
  double? _testnetBalance;
  bool _mainAccount = false;
  String? _mainUsdt;
  String? _mainBalanceError;
  bool _loadingMainBalance = false;

  void _acceptMainBalance(Map<String, dynamic>? result) {
    if (!mounted) return;
    String? value;
    for (final row in result?['balances'] as List? ?? []) {
      if (row['asset'] == 'USDT') value = row['free'] as String?;
    }
    setState(() {
      _mainUsdt = value;
      _mainBalanceError = null;
    });
  }

  Future<void> _loadMainBalance() async {
    if (_loadingMainBalance) return;
    setState(() {
      _loadingMainBalance = true;
      _mainUsdt = null;
      _mainBalanceError = null;
    });
    try {
      final status = await _api.binanceReadAccount('status');
      if (status['configured'] != true) {
        if (mounted) setState(() => _mainBalanceError = 'الحساب غير مربوط');
        return;
      }
      _acceptMainBalance(await _api.binanceReadAccount('balance'));
    } catch (error) {
      if (mounted) {
        setState(() {
          _mainUsdt = null;
          _mainBalanceError = error.toString();
        });
      }
    } finally {
      if (mounted) setState(() => _loadingMainBalance = false);
    }
  }

  void _selectAccount(bool main) {
    setState(() => _mainAccount = main);
    if (main) {
      _loadMainBalance();
    } else {
      _loadPortfolio();
    }
  }

  void _buy(SpotSignal signal) {
    if (_mainAccount) {
      _readOnlyNotice();
      return;
    }
    showBuyConfirmationDialog(
      context: context,
      api: _api,
      signal: signal,
      onOrderSuccess: _onOrderCompleted,
    );
  }

  void _sell(PortfolioHolding holding) {
    if (_mainAccount) {
      _readOnlyNotice();
      return;
    }
    showSellConfirmationDialog(
      context: context,
      api: _api,
      holding: holding,
      onOrderSuccess: _onOrderCompleted,
    );
  }

  void _readOnlyNotice() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'الحساب الأساسي للقراءة فقط. اختر Testnet لتجربة الأوامر.',
        ),
      ),
    );
  }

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
    _tabsStore = widget.tabsStore ?? DashboardTabsStore();
    _restoreDefaultsAndStart();
  }

  Future<void> _restoreDefaultsAndStart() async {
    final restoringVersion = _selectionVersion;
    final defaults = await _defaultsStore.load();
    final tabs = await _tabsStore.load();
    if (!mounted) return;
    setState(() {
      _tabOrder = tabs;
      if (_selectionVersion == restoringVersion) {
        _startupDefaults = defaults;
        _inspectSymbolController.text = defaults.symbol;
        _selectedTimeframe = defaults.timeframe;
      }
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
    final applied = _applySelection(saved);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'طُبّق الاختيار؛ سيُحفظ آخر تغيير للعملة والفريم تلقائيًا.',
        ),
      ),
    );
    await applied;
  }

  Future<void> _saveSelection(ChartDefaults value) {
    // Serialize writes so rapid choices cannot restore an older pair on disk.
    _selectionWrite = _selectionWrite.then((_) async {
      try {
        await _defaultsStore.save(value);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            const SnackBar(
              content: Text(
                'تعذر حفظ آخر اختيار على هذا الجهاز. سيبقى الاختيار الحالي متاحًا لهذه الجلسة.',
              ),
            ),
          );
        }
      }
    });
    return _selectionWrite;
  }

  Future<void> _applySelection(ChartDefaults value) async {
    final version = ++_selectionVersion;
    final frameChanged = value.timeframe != _selectedTimeframe;
    setState(() {
      _startupDefaults = value;
      _selectedTimeframe = value.timeframe;
      _inspectSymbolController.text = value.symbol;
      _coinReport = null;
      _lastCoinUpdateAt = null;
    });
    final saving = _saveSelection(value);
    if (frameChanged) {
      _startLiveChartTimer();
      if (_useAutoThreshold && _isServerOnline) {
        await _syncOptimalThreshold(value.timeframe);
      }
    }
    if (!mounted || version != _selectionVersion) {
      await saving;
      return;
    }
    await Future.wait([saving, _runCoinInspection(value.symbol)]);
  }

  Future<void> _onSymbolChosen([String? symbol]) async {
    ChartDefaults value;
    try {
      value = ChartDefaults.validated(
        symbol ?? _inspectSymbolController.text,
        _selectedTimeframe,
      );
    } catch (_) {
      await _runCoinInspection(symbol);
      return;
    }
    await _applySelection(value);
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
    _liveCandles.dispose();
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
        if (_mainAccount) _loadMainBalance() else _loadPortfolio(),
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
    if (!mounted || timeframe != _selectedTimeframe || !_useAutoThreshold) {
      return;
    }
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

  late final DashboardTabsStore _tabsStore;
  List<int> _tabOrder = List.of(DashboardTabs.defaults);
  int _initialTabIndex = 0;
  List<T> _ordered<T>(List<T> values) => [
    for (final id in _tabOrder) values[id],
  ];
  Future<void> _editTabOrder(BuildContext tabContext) async {
    final selected = _tabOrder[DefaultTabController.of(tabContext).index];
    final result = await showDialog<List<int>>(
      context: context,
      builder: (_) => TabOrderDialog(order: _tabOrder, store: _tabsStore),
    );
    if (!mounted || result == null) return;
    setState(() {
      _tabOrder = result;
      _initialTabIndex = result.indexOf(selected);
    });
  }

  int _inspectionGeneration = 0;
  String _inspectionKey(String symbol) =>
      symbol.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  Future<void> _runCoinInspection([
    String? customSymbol,
    bool silent = false,
  ]) async {
    final target = (customSymbol ?? _inspectSymbolController.text).trim();
    if (target.isEmpty) return;
    if (customSymbol != null) {
      _inspectSymbolController.text = customSymbol;
    }
    final generation = ++_inspectionGeneration;
    final timeframe = _selectedTimeframe;
    bool current() =>
        mounted &&
        generation == _inspectionGeneration &&
        timeframe == _selectedTimeframe &&
        _inspectionKey(target) == _inspectionKey(_inspectSymbolController.text);
    if (_coinReport != null &&
        (_inspectionKey(_coinReport!.symbol) != _inspectionKey(target) ||
            _coinReport!.timeframe != timeframe)) {
      setState(() {
        _coinReport = null;
        _lastCoinUpdateAt = null;
      });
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
        timeframe: timeframe,
        minAiConfidence: _useAutoThreshold ? null : _minAiConfidence,
      );
      if (!current()) return;
      setState(() {
        _coinReport = report;
        _inspectError = null;
        _lastCoinUpdateAt = DateTime.now();
      });
    } catch (e) {
      if (!current()) return;
      if (!silent) {
        setState(
          () => _inspectError = e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted && generation == _inspectionGeneration) {
        setState(() => _isInspectingCoin = false);
      }
    }
  }

  Future<void> _onChartTimeframeChanged(String newTimeframe) async {
    if (_selectedTimeframe == newTimeframe) return;
    ChartDefaults value;
    try {
      value = ChartDefaults.validated(
        _inspectSymbolController.text,
        newTimeframe,
      );
    } catch (_) {
      value = ChartDefaults.validated(_startupDefaults.symbol, newTimeframe);
    }
    await _applySelection(value);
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

  Widget _marketSelectors({bool dense = false}) => MarketSelectionMenus(
    symbolController: _inspectSymbolController,
    timeframe: _selectedTimeframe,
    timeframes: _timeframes,
    dense: dense,
    onSymbolSelected: (symbol) {
      _onSymbolChosen(symbol);
    },
    onTimeframeSelected: (frame) {
      _onChartTimeframeChanged(frame);
    },
  );

  Widget _priceTitle(double width) => Row(
    children: [
      if (width >= 600) ...[
        const Icon(Icons.auto_graph_rounded, color: QuantTheme.amber, size: 24),
        const SizedBox(width: 8),
      ],
      Flexible(
        child: Text(
          width < 1400 ? 'ارتقاء' : 'ارتقاء | منصة التحليل الكمي',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        flex: 2,
        child: HeaderMarketPrice(
          snapshot: _liveCandles,
          symbolController: _inspectSymbolController,
          selectors: _marketSelectors(dense: true),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompactScreen = screenWidth <= 1080;
    final headerActions = <Widget>[
      Builder(
        builder: (tabContext) => IconButton(
          tooltip: 'ترتيب التبويبات',
          icon: const Icon(Icons.reorder),
          onPressed: () => _editTabOrder(tabContext),
        ),
      ),
      if (widget.onLogout != null)
        IconButton(
          tooltip: 'تسجيل الخروج',
          onPressed: widget.onLogout,
          icon: const Icon(Icons.logout),
        ),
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
      AccountSelectionHeader(
        mainAccount: _mainAccount,
        onChanged: _selectAccount,
        loading: _mainAccount ? _loadingMainBalance : _isLoadingBalance,
        balance: _mainAccount ? _mainUsdt : _testnetBalance?.toStringAsFixed(2),
        error: _mainAccount ? _mainBalanceError : null,
      ),
      const SizedBox(width: 8),
      InfoExplainBox(
        title: 'زر تحديث البيانات الشامل',
        benefit: 'يحدّث الاتصال ورصيد الحساب المختار وسجل الإشارات.',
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
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        key: ValueKey(_tabOrder.join(',')),
        length: 10,
        initialIndex: _initialTabIndex,
        child: Scaffold(
          floatingActionButton: Builder(
            builder: (tabContext) => AssistantLauncher(
              api: _api,
              contextSnapshot: () {
                final index =
                    _tabOrder[DefaultTabController.of(tabContext).index];
                const screens = [
                  'الشارت وتحليل العملة',
                  'الماسح المباشر',
                  'المحفظة',
                  'سجل الإشارات',
                  'الاختبار الرجعي',
                  'حالة التدريب',
                  'تجربة 25 دولار',
                  'حساب Binance الأساسي — قراءة فقط',
                  'محاكاة 5 دقائق المستقلة',
                  'فرص الفريمات • قرار الدخول والخروج',
                ];
                return {
                  'screen': screens[index],
                  'symbol': index == 0
                      ? (_coinReport?.symbol ??
                            _inspectSymbolController.text.trim())
                      : '',
                  'timeframe': index == 6
                      ? '15m'
                      : index == 0
                      ? (_coinReport?.timeframe ?? _selectedTimeframe)
                      : index == 1
                      ? _selectedTimeframe
                      : '',
                  'captured_at': DateTime.now().toUtc().toIso8601String(),
                  if (index == 0)
                    'market': assistantMarketSnapshot(
                      report: _coinReport,
                      updatedAt: _lastCoinUpdateAt,
                      selectedSymbol: _inspectSymbolController.text,
                      selectedTimeframe: _selectedTimeframe,
                      online: _isServerOnline,
                      refreshing: _isInspectingCoin,
                      autoRefresh: _isAutoRefreshCoin,
                      hasError: _inspectError != null,
                      formatPrice: formatCryptoPrice,
                    ),
                };
              },
            ),
          ),
          backgroundColor: QuantTheme.background,
          appBar: AppBar(
            backgroundColor: QuantTheme.surface,
            elevation: 0,
            toolbarHeight: screenWidth < 600 ? 88 : 64,
            titleSpacing: 18,
            title: screenWidth < 600
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _priceTitle(screenWidth),
                      const SizedBox(height: 4),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: headerActions,
                        ),
                      ),
                    ],
                  )
                : _priceTitle(screenWidth),
            actions: screenWidth < 600
                ? const []
                : screenWidth < 1200
                ? [
                    SizedBox(
                      width: screenWidth * .58,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: headerActions,
                        ),
                      ),
                    ),
                  ]
                : headerActions,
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
                    tabs: [
                      for (final id in _tabOrder)
                        Tab(
                          height: 36,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                const [
                                  Icons.candlestick_chart_outlined,
                                  Icons.radar_rounded,
                                  Icons.account_balance_wallet_outlined,
                                  Icons.history_rounded,
                                  Icons.query_stats_rounded,
                                  Icons.model_training_rounded,
                                  Icons.science_outlined,
                                  Icons.shield_outlined,
                                  Icons.science_outlined,
                                  Icons.track_changes,
                                ][id],
                                size: 17,
                              ),
                              const SizedBox(width: 7),
                              Text(DashboardTabs.labels[id]),
                            ],
                          ),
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
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: LiveMarketPriceCard(
                    showCard: false,
                    selectors: _marketSelectors(),
                    symbolController: _inspectSymbolController,
                    timeframe: _selectedTimeframe,
                    onCandles: (value) => _liveCandles.value = value,
                  ),
                ),
              ),
              if (_mainAccount)
                const Padding(
                  padding: EdgeInsets.all(6),
                  child: Text(
                    'الحساب الأساسي • قراءة فقط — أوامر التداول معطّلة في هذا العرض',
                    style: TextStyle(color: QuantTheme.cyan),
                  ),
                ),
              if (_statusMessage != null)
                DashboardStatusBanner(
                  message: _statusMessage!,
                  aiModelLoaded: _aiModelLoaded,
                  appliedThresholdPct: _appliedThresholdPct,
                ),
              Expanded(
                child: TabBarView(
                  children: _ordered<Widget>([
                    CoinInspectionTabView(
                      liveCandles: _liveCandles,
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
                      onInspectPressed: _onSymbolChosen,
                      onBuyPressed: _buy,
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
                            onBuyPressed: _buy,
                          ),
                        ),
                      ],
                    ),
                    if (_mainAccount)
                      BinanceReadAccountPanel(
                        api: _api,
                        onBalanceChanged: _acceptMainBalance,
                      )
                    else
                      PortfolioTabView(
                        isLoadingPortfolio: _isLoadingPortfolio,
                        portfolio: _portfolio,
                        tradeLedger: _tradeLedger,
                        onRefreshPressed: _loadPortfolio,
                        onSellPressed: _sell,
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
                            onBuyPressed: _buy,
                          ),
                        ),
                      ],
                    ),
                    BacktestTabView(apiService: _api),
                    AutoTrainingTab(tabIndex: _tabOrder.indexOf(5)),
                    PaperTrialPanel(api: _api),
                    BinanceReadAccountPanel(
                      api: _api,
                      onBalanceChanged: _acceptMainBalance,
                    ),
                    PaperFiveConnectedPanel(api: _api),
                    Builder(
                      builder: (tabContext) => TimeframeOpportunitiesPanel(
                        api: _api,
                        onOpenTrial: (five) =>
                            DefaultTabController.of(tabContext)
                                .animateTo(_tabOrder.indexOf(five ? 8 : 6)),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
