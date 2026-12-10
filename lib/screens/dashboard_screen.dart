import 'dart:async';
import 'package:flutter/material.dart';
import '../models/coin_report.dart';
import '../models/portfolio_holding.dart';
import '../models/spot_signal.dart';
import '../models/trade_record.dart';
import '../services/quant_api_service.dart';
import '../widgets/coin_inspection_tab_view.dart';
import '../widgets/info_explain_box.dart';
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

  final List<String> _timeframes = [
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
              _buildExplainModeSwitch(),
              const SizedBox(width: 10),
              _buildServerBadge(),
              const SizedBox(width: 10),
              _buildBalanceBadge(),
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
              if (_statusMessage != null) _buildStatusBanner(),
              Expanded(
                child: TabBarView(
                  children: [
                    // 1. تبويب الماسح الفوري المباشر (يحتوي على شريط إعدادات الفحص الخاص به)
                    Column(
                      children: [
                        _buildScannerControlBar(),
                        Expanded(
                          child: SignalsTabView(
                            signals: _liveSignals,
                            emptyText:
                                'اضغط على "بدء فحص السوق" للبحث عن فرص شراء فوري.',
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
                    // 2. تبويب المحفظة والصفقات المفتوحة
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
                    // 3. تبويب سجل الإشارات المحفوظة
                    Column(
                      children: [
                        _buildHistoryHeaderBanner(),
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
                    // 4. تبويب فحص وتقرير عملة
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

  Widget _buildExplainModeSwitch() {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ExplainModeController.switchEnabled,
        ExplainModeController.ctrlHeld,
      ]),
      builder: (context, _) {
        final active = ExplainModeController.isActive;
        return Tooltip(
          message:
              'فعّل هذا المفتاح أو اضغط مطولاً على زر Ctrl في لوحة المفاتيح لعرض شرح مفصل لأي قسم أو زر عند تمرير الماوس عليه.',
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: active
                  ? Colors.cyanAccent.withValues(alpha: 0.18)
                  : const Color(0xFF1F293D),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: active ? Colors.cyanAccent : Colors.white24,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.help_outline,
                  size: 16,
                  color: active ? Colors.cyanAccent : Colors.white70,
                ),
                const SizedBox(width: 6),
                Text(
                  active ? 'وضع الشرح: نشط' : 'وضع الشرح (Ctrl)',
                  style: TextStyle(
                    color: active ? Colors.cyanAccent : Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 4),
                SizedBox(
                  height: 28,
                  child: Switch(
                    value: ExplainModeController.switchEnabled.value,
                    activeThumbColor: Colors.cyanAccent,
                    onChanged: (val) {
                      ExplainModeController.switchEnabled.value = val;
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
    return InfoExplainBox(
      title: 'حالة الاتصال بالخادم الكمي (FastAPI Server)',
      benefit: 'يوضح ما إذا كان محرك التحليل والذكاء الاصطناعي في الخلفية متصلاً وجاهزاً.',
      howToUse: 'يجب أن يكون باللون الأخضر (8555) لتعمل الفحوصات وأوامر الشراء والبيع.',
      accentColor: _isServerOnline ? Colors.greenAccent : Colors.redAccent,
      child: Container(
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
      ),
    );
  }

  Widget _buildBalanceBadge() {
    return InfoExplainBox(
      title: 'رصيد الكاش المتاح في محفظة التجربة (USDT)',
      benefit: 'يعرض رصيد الدولار الرقمي الحر المتاح لفتح صفقات شراء جديدة على شبكة Testnet.',
      howToUse: 'تعتمد عليه حاسبة حجم المركز لتحديد مبلغ الشراء المناسب دون مخاطرة زائدة.',
      accentColor: const Color(0xFFF0B90B),
      child: Container(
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
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryHeaderBanner() {
    return InfoExplainBox(
      title: 'سجل الإشارات المحفوظة (Signals Archive)',
      benefit: 'يحفظ تلقائياً جميع فرص الشراء التي رصدها الماسح الفوري في قاعدة البيانات المحلية للرجوع إليها.',
      howToUse: 'يمكنك مراجعة الصفقات السابقة أو تنفيذ شراء مباشر لأي إشارة حديثة ما زالت عند سعر الدخول.',
      accentColor: Colors.amberAccent,
      showHelpIcon: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF151C2B),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            const Icon(Icons.history_edu, color: Color(0xFFF0B90B), size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'سجل الفرص التاريخية المرصودة (${_historySignals.length} إشارة محفوظة في قاعدة البيانات)',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _loadHistory,
              icon: const Icon(Icons.refresh, size: 16, color: Colors.amberAccent),
              label: const Text(
                'تحديث السجل',
                style: TextStyle(color: Colors.amberAccent, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScannerControlBar() {
    return InfoExplainBox(
      title: 'لوحة تحكم الماسح الفوري المباشر (Market Scanner)',
      benefit: 'تفحص عشرات العملات الأعلى سيولة في بايننس دفعة واحدة وتستبعد القمم والعملات ذات الضغط البيعي.',
      howToUse: 'اختر الفريم الزمني وعدد العملات ثم اضغط (بدء فحص السوق) للحصول على أفضل الفرص الجاهزة.',
      accentColor: const Color(0xFFF0B90B),
      showHelpIcon: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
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
            InfoExplainBox(
              title: 'الفريم الزمني للفحص (Timeframe)',
              benefit: 'يحدد مدة كل شمعة يابانية أثناء فحص السوق.',
              howToUse: 'للمبتدئين: فريم 1h أو 4h يعطي إشارات أكثر هدوءاً وموثوقية من الفريمات السريعة.',
              accentColor: Colors.amberAccent,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('الفريم الزمني:', style: TextStyle(color: Colors.white70)),
                  const SizedBox(width: 8),
                  DropdownButton<String>(
                    value: _selectedTimeframe,
                    dropdownColor: const Color(0xFF1A2232),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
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
            ),
            InfoExplainBox(
              title: 'نطاق العملات الأعلى سيولة',
              benefit: 'يختار أكبر العملات من حيث حجم التداول اليومي لتجنب العملات الضعيفة أو المتلاعب بها.',
              howToUse: '35 عملة هو الخيار المتوازن بين سرعة الفحص وتغطية أهم الفرص في السوق.',
              accentColor: Colors.cyanAccent,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'أعلى العملات سيولة:',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(width: 8),
                  DropdownButton<int>(
                    value: _topCoins,
                    dropdownColor: const Color(0xFF1A2232),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    items: [15, 25, 35, 50]
                        .map((n) => DropdownMenuItem(value: n, child: Text('$n عملة')))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _topCoins = val);
                    },
                  ),
                ],
              ),
            ),
            InfoExplainBox(
              title: 'عتبة ثقة الذكاء الاصطناعي (AI Threshold)',
              benefit: 'الحد الأدنى لدرجة ثقة نموذج AI المطلوبة لقبول الإشارة وعرضها لك.',
              howToUse: 'اترك الخيار التلقائي مفعلاً ليختار النظام العتبة المثلى المحسوبة لكل فريم.',
              accentColor: Colors.tealAccent,
              child: Row(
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
                      fontWeight:
                          _useAutoThreshold ? FontWeight.bold : FontWeight.normal,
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
            ),
            InfoExplainBox(
              title: 'إشعارات تيليجرام الفورية',
              benefit: 'يرسل تفاصيل أي فرصة شراء مكتشفة إلى بوت تيليجرام الخاص بك فوراً.',
              howToUse: 'فعّله لمتابعة الفرص على هاتفك دون الحاجة للبقاء أمام الشاشة.',
              accentColor: Colors.lightBlueAccent,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: _notifyTelegram,
                    activeColor: const Color(0xFFF0B90B),
                    onChanged: (val) =>
                        setState(() => _notifyTelegram = val ?? true),
                  ),
                  const Text(
                    'إرسال لتيليجرام',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            InfoExplainBox(
              title: 'زر بدء فحص السوق',
              benefit: 'يشغّل التحليل الفني والذكاء الاصطناعي وفلتر القمم ودفتر الأوامر على السوق الآن.',
              howToUse: 'اضغط وانتظر بضع ثوانٍ؛ ستظهر لك فقط العملات التي اجتازت جميع الفلاتر بنجاح.',
              accentColor: const Color(0xFF00E676),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF0B90B),
                  foregroundColor: Colors.black,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: (_isScanning || !_isServerOnline) ? null : _triggerScan,
                icon: _isScanning
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.black),
                      )
                    : const Icon(Icons.search),
                label: Text(
                  _isScanning ? 'جاري فحص السوق...' : 'بدء فحص السوق',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}