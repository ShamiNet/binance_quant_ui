import 'package:flutter/material.dart';

import '../models/coin_report.dart';
import '../models/portfolio_holding.dart';
import '../models/spot_signal.dart';
import '../services/quant_api_service.dart';
import '../models/trade_record.dart';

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
  String? _statusMessage;
  TradeLedgerSummary? _tradeLedger;

  final List<String> _timeframes = ['15m', '1h', '4h', '1d'];

  final TextEditingController _inspectSymbolController = TextEditingController(
    text: 'SOL/USDT',
  );
  bool _isInspectingCoin = false;
  CoinInspectionReport? _coinReport;
  String? _inspectError;

  @override
  void initState() {
    super.initState();
    _refreshDashboard();
  }

  @override
  void dispose() {
    _inspectSymbolController.dispose();
    super.dispose();
  }

  Future<void> _runCoinInspection([String? customSymbol]) async {
    final target = (customSymbol ?? _inspectSymbolController.text).trim();
    if (target.isEmpty) return;
    if (customSymbol != null) {
      _inspectSymbolController.text = customSymbol;
    }

    setState(() {
      _isInspectingCoin = true;
      _inspectError = null;
    });

    try {
      final report = await _api.inspectCoin(
        symbol: target,
        timeframe: _selectedTimeframe,
        minAiConfidence: _useAutoThreshold ? null : _minAiConfidence,
      );
      if (!mounted) return;
      setState(() => _coinReport = report);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _inspectError = e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _isInspectingCoin = false);
    }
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

  Future<void> _showBuyConfirmationDialog(SpotSignal signal) async {
    final amountController = TextEditingController(text: '55');
    bool isExecuting = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                backgroundColor: const Color(0xFF1A2232),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFF2E3B52)),
                ),
                title: Row(
                  children: [
                    const Icon(Icons.verified_user, color: Color(0xFF00C853)),
                    const SizedBox(width: 8),
                    Text(
                      'تأكيد شراء فوري (${signal.symbol})',
                      style: const TextStyle(color: Colors.white, fontSize: 18),
                    ),
                  ],
                ),
                content: SizedBox(
                  width: 420,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'التنفيذ مقيد بحساب التجربة الفوري (Spot Testnet Only) دون أي رافعة مالية.',
                        style: TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _dialogInfoRow(
                        'سعر الدخول المرجعي:',
                        '${signal.entryPrice} USDT',
                      ),
                      _dialogInfoRow(
                        'وقف الخسارة (SL):',
                        '${signal.stopLoss.toStringAsFixed(4)} (-${signal.riskPct.toStringAsFixed(2)}%)',
                      ),
                      _dialogInfoRow(
                        'الهدف الأول (TP1):',
                        '${signal.takeProfit1.toStringAsFixed(4)} (+${signal.rewardPct.toStringAsFixed(2)}%)',
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'مبلغ الشراء (USDT التجريبي)',
                          labelStyle: const TextStyle(color: Colors.white70),
                          filled: true,
                          fillColor: const Color(0xFF111722),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isExecuting
                        ? null
                        : () => Navigator.of(ctx).pop(),
                    child: const Text(
                      'إلغاء',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00C853),
                      foregroundColor: Colors.black,
                    ),
                    onPressed: isExecuting
                        ? null
                        : () async {
                            final amount = double.tryParse(
                              amountController.text.trim(),
                            );
                            if (amount == null || amount <= 10) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'يرجى إدخال مبلغ أكبر من 10 USDT',
                                  ),
                                ),
                              );
                              return;
                            }

                            setDialogState(() => isExecuting = true);
                            try {
                              final res = await _api.executeTestnetBuy(
                                symbol: signal.symbol,
                                usdtAmount: amount,
                              );
                              if (!mounted) return;
                              Navigator.of(ctx).pop();
                              await _loadPortfolio();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: const Color(0xFF00C853),
                                  content: Text(
                                    'تم الشراء بنجاح! رقم الأمر: ${res['order_id']} | الكمية: ${res['filled_qty']}',
                                    style: const TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              );
                            } catch (e) {
                              setDialogState(() => isExecuting = false);
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: Colors.redAccent,
                                  content: Text('فشل التنفيذ: $e'),
                                ),
                              );
                            }
                          },
                    icon: isExecuting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : const Icon(Icons.check_circle),
                    label: Text(
                      isExecuting ? 'جاري التنفيذ...' : 'تأكيد الشراء الآن',
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showSellConfirmationDialog(PortfolioHolding holding) async {
    final qtyController = TextEditingController(
      text: holding.freeQty.toString(),
    );
    bool isExecuting = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final enteredQty =
                double.tryParse(qtyController.text.trim()) ?? 0.0;
            final estimatedUsdt = enteredQty * holding.currentPrice;

            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                backgroundColor: const Color(0xFF1A2232),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFF2E3B52)),
                ),
                title: Row(
                  children: [
                    const Icon(Icons.sell, color: Colors.orangeAccent),
                    const SizedBox(width: 8),
                    Text(
                      'تأكيد بيع فوري (${holding.symbol})',
                      style: const TextStyle(color: Colors.white, fontSize: 18),
                    ),
                  ],
                ),
                content: SizedBox(
                  width: 430,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'سيتم بيع الكمية المحددة بسعر السوق الفوري وتحويلها إلى USDT في محفظة Testnet.',
                        style: TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _dialogInfoRow(
                        'الرصيد المتاح للبيع:',
                        '${holding.freeQty} ${holding.asset}',
                      ),
                      _dialogInfoRow(
                        'السعر اللحظي:',
                        '${holding.currentPrice} USDT',
                      ),
                      _dialogInfoRow(
                        'العائد التقديري:',
                        '${estimatedUsdt.toStringAsFixed(2)} USDT',
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _pctButton('25%', () {
                            setDialogState(() {
                              qtyController.text = (holding.freeQty * 0.25)
                                  .toStringAsFixed(6);
                            });
                          }),
                          _pctButton('50%', () {
                            setDialogState(() {
                              qtyController.text = (holding.freeQty * 0.50)
                                  .toStringAsFixed(6);
                            });
                          }),
                          _pctButton('75%', () {
                            setDialogState(() {
                              qtyController.text = (holding.freeQty * 0.75)
                                  .toStringAsFixed(6);
                            });
                          }),
                          _pctButton('100% (الكل)', () {
                            setDialogState(() {
                              qtyController.text = holding.freeQty.toString();
                            });
                          }),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: qtyController,
                        onChanged: (_) => setDialogState(() {}),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'الكمية المراد بيعها (${holding.asset})',
                          labelStyle: const TextStyle(color: Colors.white70),
                          filled: true,
                          fillColor: const Color(0xFF111722),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isExecuting
                        ? null
                        : () => Navigator.of(ctx).pop(),
                    child: const Text(
                      'إلغاء',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orangeAccent,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: isExecuting
                        ? null
                        : () async {
                            final qty = double.tryParse(
                              qtyController.text.trim(),
                            );
                            if (qty == null ||
                                qty <= 0 ||
                                qty > holding.freeQty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'يرجى إدخال كمية صحيحة ضمن الرصيد المتاح',
                                  ),
                                ),
                              );
                              return;
                            }

                            setDialogState(() => isExecuting = true);
                            try {
                              final res = await _api.executeTestnetSell(
                                symbol: holding.symbol,
                                quantity: qty,
                              );
                              if (!mounted) return;
                              Navigator.of(ctx).pop();
                              await _loadPortfolio();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: Colors.orangeAccent,
                                  content: Text(
                                    'تم البيع بنجاح! العائد: ${res['received_usdt']} USDT (أمر #${res['order_id']})',
                                    style: const TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              );
                            } catch (e) {
                              setDialogState(() => isExecuting = false);
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: Colors.redAccent,
                                  content: Text('فشل تنفيذ البيع: $e'),
                                ),
                              );
                            }
                          },
                    icon: isExecuting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : const Icon(Icons.check_circle),
                    label: Text(
                      isExecuting ? 'جاري البيع...' : 'تأكيد البيع الآن',
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _pctButton(String label, VoidCallback onTap) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFFF0B90B),
        side: const BorderSide(color: Color(0xFF2E3B52)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      onPressed: onTap,
      child: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }

  Widget _dialogInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70)),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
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
              if (_statusMessage != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A2232),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF2D3A52)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: Color(0xFFF0B90B),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _statusMessage!,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      if (_aiModelLoaded)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.teal.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _appliedThresholdPct != null
                                ? 'نموذج AI نشط (${_appliedThresholdPct!.toStringAsFixed(1)}%)'
                                : 'نموذج AI نشط',
                            style: const TextStyle(
                              color: Colors.tealAccent,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: TabBarView(
                  children: [
                    _buildSignalsList(
                      _liveSignals,
                      emptyText:
                          'اضغط على "بدء فحص السوق" للبحث عن فرص شراء فوري.',
                    ),
                    _buildPortfolioTab(),
                    _buildSignalsList(
                      _historySignals,
                      emptyText: 'لا توجد إشارات محفوظة في قاعدة البيانات بعد.',
                    ),
                    _buildCoinInspectionTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCoinInspectionTab() {
    final quickCoins = [
      'BTC/USDT',
      'ETH/USDT',
      'SOL/USDT',
      'BNB/USDT',
      'XRP/USDT',
      'DOGE/USDT',
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF151C2B),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF28344B)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'اختبار عملة وإصدار تقرير صلاحية الدخول (فني + ذكاء اصطناعي + اختبار تاريخي)',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 14,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 260,
                      child: TextField(
                        controller: _inspectSymbolController,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        onSubmitted: (_) => _runCoinInspection(),
                        decoration: InputDecoration(
                          hintText: 'اكتب رمز العملة (مثال: SOL أو ETH/USDT)',
                          hintStyle: const TextStyle(
                            color: Colors.white38,
                            fontSize: 13,
                          ),
                          filled: true,
                          fillColor: const Color(0xFF101622),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.cyanAccent,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: (_isInspectingCoin || !_isServerOnline)
                          ? null
                          : () => _runCoinInspection(),
                      icon: _isInspectingCoin
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.black,
                              ),
                            )
                          : const Icon(Icons.analytics_outlined),
                      label: Text(
                        _isInspectingCoin
                            ? 'جاري الفحص والتحليل...'
                            : 'فحص العملة وإصدار التقرير',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      children: quickCoins
                          .map(
                            (sym) => ActionChip(
                              backgroundColor: const Color(0xFF1F2B42),
                              label: Text(
                                sym.replaceAll('/USDT', ''),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                              onPressed: (_isInspectingCoin || !_isServerOnline)
                                  ? null
                                  : () => _runCoinInspection(sym),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_inspectError != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.redAccent),
              ),
              child: Text(
                _inspectError!,
                style: const TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
          if (_coinReport != null) ...[
            const SizedBox(height: 16),
            _buildReportCard(_coinReport!),
          ],
        ],
      ),
    );
  }

  Widget _buildReportCard(CoinInspectionReport report) {
    final Color verdictColor = report.verdictCode == 'VALID'
        ? const Color(0xFF00E676)
        : report.verdictCode == 'WATCH'
        ? Colors.amberAccent
        : Colors.redAccent;

    final IconData verdictIcon = report.verdictCode == 'VALID'
        ? Icons.check_circle
        : report.verdictCode == 'WATCH'
        ? Icons.watch_later
        : Icons.cancel;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF151C2B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: verdictColor.withValues(alpha: 0.6),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(verdictIcon, color: verdictColor, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تقرير العملة ${report.symbol} (${report.timeframe}) — ${report.verdictTitle}',
                      style: TextStyle(
                        color: verdictColor,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      report.verdictSummary,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if (report.isValidEntry)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00C853),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                  ),
                  onPressed: () =>
                      _showBuyConfirmationDialog(report.toSpotSignal()),
                  icon: const Icon(Icons.shopping_cart_checkout),
                  label: const Text(
                    'شراء فوري (Testnet)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          const Divider(color: Color(0xFF28344B), height: 28),
          Wrap(
            spacing: 28,
            runSpacing: 12,
            children: [
              _metricItem(
                'السعر اللحظي',
                '${report.livePrice} USDT',
                Colors.white,
              ),
              _metricItem(
                'ثقة AI / العتبة المثلى',
                report.aiConfidencePct != null
                    ? '${report.aiConfidencePct!.toStringAsFixed(1)}% / ${report.optimalThresholdPct.toStringAsFixed(1)}%'
                    : 'غير متاح',
                (report.aiConfidencePct ?? 0) >= report.optimalThresholdPct
                    ? Colors.cyanAccent
                    : Colors.orangeAccent,
              ),
              _metricItem(
                'وقف الخسارة (SL)',
                '${report.stopLoss} (-${report.riskPct}%)',
                Colors.redAccent,
              ),
              _metricItem(
                'الهدف الأول (TP1)',
                '${report.takeProfit1} (+${report.rewardPct}%)',
                Colors.greenAccent,
              ),
              _metricItem(
                'الهدف الثاني (TP2)',
                '${report.takeProfit2}',
                Colors.tealAccent,
              ),
              _metricItem(
                'RSI / ADX',
                '${report.rsi14} / ${report.adx14}',
                Colors.amberAccent,
              ),
              _metricItem(
                'السيولة',
                '${report.volumeRatio}x',
                Colors.lightBlueAccent,
              ),
            ],
          ),
          const Divider(color: Color(0xFF28344B), height: 28),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'العلامات الإيجابية المحققة:',
                      style: TextStyle(
                        color: Colors.greenAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (report.passedChecks.isEmpty)
                      const Text(
                        'لا توجد علامات إيجابية محققة حالياً.',
                        style: TextStyle(color: Colors.white54, fontSize: 13),
                      )
                    else
                      ...report.passedChecks.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check,
                                color: Colors.greenAccent,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ملاحظات التحذير أو أسباب عدم الدخول:',
                      style: TextStyle(
                        color: Colors.orangeAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (report.failedChecks.isEmpty)
                      const Text(
                        'جميع شروط الدخول مكتملة دون أي تحذيرات.',
                        style: TextStyle(
                          color: Colors.tealAccent,
                          fontSize: 13,
                        ),
                      )
                    else
                      ...report.failedChecks.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: Colors.orangeAccent,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(color: Color(0xFF28344B), height: 28),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF101622),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF253047)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _metricItem(
                  'نتائج الاختبار التاريخي (آخر 350 شمعة)',
                  '${report.backtest.totalTrades} صفقة محاكاة',
                  Colors.white,
                ),
                _metricItem(
                  'نسبة نجاح الصفقات (Win Rate)',
                  '${report.backtest.winRatePct}% (${report.backtest.wins} رابحة / ${report.backtest.losses} خاسرة)',
                  report.backtest.winRatePct >= 50
                      ? Colors.greenAccent
                      : Colors.amberAccent,
                ),
                _metricItem(
                  'صافي العائد التراكمي بالاختبار',
                  '${report.backtest.netReturnPct >= 0 ? '+' : ''}${report.backtest.netReturnPct}%',
                  report.backtest.netReturnPct >= 0
                      ? const Color(0xFF00E676)
                      : Colors.redAccent,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortfolioTab() {
    if (_isLoadingPortfolio && _portfolio == null) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFF0B90B)),
      );
    }

    final summary = _portfolio;
    if (summary == null) {
      return const Center(
        child: Text(
          'تعذر تحميل بيانات المحفظة. تأكد من اتصال الخادم.',
          style: TextStyle(color: Colors.white54, fontSize: 16),
        ),
      );
    }

    final ledger = _tradeLedger;
    final totalPnl = ledger?.totalRealizedPnlUsdt ?? 0.0;
    final pnlColor = totalPnl > 0
        ? const Color(0xFF00E676)
        : totalPnl < 0
        ? Colors.redAccent
        : Colors.white70;
    final pnlPrefix = totalPnl > 0 ? '+' : '';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF151C2B),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF28344B)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _portfolioStatCard(
                    'إجمالي قيمة المحفظة',
                    '${summary.totalPortfolioUsdt.toStringAsFixed(2)} USDT',
                    const Color(0xFFF0B90B),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _portfolioStatCard(
                    'السيولة النقدية (USDT)',
                    '${summary.usdtAvailable.toStringAsFixed(2)} USDT',
                    Colors.greenAccent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _portfolioStatCard(
                    'قيمة العملات المفتوحة',
                    '${summary.assetsValueUsdt.toStringAsFixed(2)} USDT',
                    Colors.cyanAccent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _portfolioStatCard(
                    'صافي الربح/الخسارة (PnL)',
                    '$pnlPrefix${totalPnl.toStringAsFixed(2)} USDT (${ledger?.winRatePct.toStringAsFixed(0) ?? 0}% نجاح)',
                    pnlColor,
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1F2B42),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                  onPressed: _isLoadingPortfolio ? null : _loadPortfolio,
                  icon: const Icon(Icons.sync, size: 18),
                  label: const Text('تحديث الأسعار'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'العملات المفتوحة في المحفظة',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          if (summary.holdings.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF151C2B),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF28344B)),
              ),
              child: const Center(
                child: Text(
                  'لا توجد عملات مشتراة حالياً في محفظة Testnet.',
                  style: TextStyle(color: Colors.white54, fontSize: 15),
                ),
              ),
            )
          else
            ...summary.holdings.map(
              (item) => Card(
                color: const Color(0xFF151C2B),
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFF28344B)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.cyanAccent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.symbol,
                          style: const TextStyle(
                            color: Colors.cyanAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 24),
                      _metricItem(
                        'الكمية المتاحة',
                        '${item.freeQty} ${item.asset}',
                        Colors.white,
                      ),
                      const SizedBox(width: 28),
                      _metricItem(
                        'السعر اللحظي',
                        '${item.currentPrice} USDT',
                        Colors.amberAccent,
                      ),
                      const SizedBox(width: 28),
                      _metricItem(
                        'القيمة الحالية',
                        '${item.valueUsdt.toStringAsFixed(2)} USDT',
                        const Color(0xFF00E676),
                      ),
                      const Spacer(),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orangeAccent,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                        ),
                        onPressed: () => _showSellConfirmationDialog(item),
                        icon: const Icon(Icons.sell, size: 18),
                        label: const Text(
                          'بيع فوري (Testnet)',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 22),
          Row(
            children: [
              const Text(
                'سجل الصفقات المنفذة والأرباح المحققة',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 10),
              if (ledger != null)
                Text(
                  '(${ledger.totalOrders} أمر | ${ledger.closedTrades} صفقة مغلقة)',
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (ledger == null || ledger.trades.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF151C2B),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF28344B)),
              ),
              child: const Center(
                child: Text(
                  'لم يتم تنفيذ أي صفقات عبر المنصة بعد. ستظهر هنا تفاصيل الشراء والبيع وصافي الربح تلقائياً.',
                  style: TextStyle(color: Colors.white54, fontSize: 14),
                ),
              ),
            )
          else
            ...ledger.trades.map((trade) {
              final isBuy = trade.side == 'BUY';
              final sideColor = isBuy
                  ? const Color(0xFF00E676)
                  : Colors.orangeAccent;
              final tradePnl = trade.realizedPnlUsdt;
              final tradePnlPct = trade.realizedPnlPct;

              return Card(
                color: const Color(0xFF151C2B),
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFF253047)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: sideColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isBuy ? 'شراء BUY' : 'بيع SELL',
                          style: TextStyle(
                            color: sideColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      SizedBox(
                        width: 110,
                        child: Text(
                          trade.symbol,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      _metricItem(
                        'الكمية',
                        '${trade.quantity}',
                        Colors.white70,
                      ),
                      const SizedBox(width: 24),
                      _metricItem(
                        'سعر التنفيذ',
                        '${trade.price} USDT',
                        Colors.amberAccent,
                      ),
                      const SizedBox(width: 24),
                      _metricItem(
                        'الإجمالي',
                        '${trade.usdtAmount.toStringAsFixed(2)} USDT',
                        Colors.white,
                      ),
                      const Spacer(),
                      if (!isBuy && tradePnl != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: (tradePnl >= 0 ? Colors.green : Colors.red)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: tradePnl >= 0
                                  ? Colors.greenAccent
                                  : Colors.redAccent,
                            ),
                          ),
                          child: Text(
                            'الربح/الخسارة: ${tradePnl >= 0 ? '+' : ''}${tradePnl.toStringAsFixed(2)} USDT (${tradePnlPct != null ? '${tradePnlPct >= 0 ? '+' : ''}${tradePnlPct.toStringAsFixed(2)}%' : ''})',
                            style: TextStyle(
                              color: tradePnl >= 0
                                  ? Colors.greenAccent
                                  : Colors.redAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        )
                      else
                        Text(
                          '#${trade.orderId}',
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _portfolioStatCard(String title, String value, Color accentColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF101622),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF253047)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: accentColor,
              fontSize: 17,
              fontWeight: FontWeight.bold,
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
        border: Border.all(
          color: const Color(0xFFF0B90B).withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.account_balance_wallet,
            size: 16,
            color: Color(0xFFF0B90B),
          ),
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
              const Text(
                'الفريم الزمني:',
                style: TextStyle(color: Colors.white70),
              ),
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
                    setState(() => _selectedTimeframe = val);
                    if (_useAutoThreshold && _isServerOnline) {
                      await _syncOptimalThreshold(val);
                    }
                  }
                },
              ),
            ],
          ),
          Row(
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
                    .map(
                      (n) => DropdownMenuItem(value: n, child: Text('$n عملة')),
                    )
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
                  fontWeight: _useAutoThreshold
                      ? FontWeight.bold
                      : FontWeight.normal,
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
                onChanged: (val) =>
                    setState(() => _notifyTelegram = val ?? true),
              ),
              const Text(
                'إرسال لتيليجرام',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF0B90B),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: (_isScanning || !_isServerOnline) ? null : _triggerScan,
            icon: _isScanning
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black,
                    ),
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

  Widget _buildSignalsList(
    List<SpotSignal> signals, {
    required String emptyText,
  }) {
    if (signals.isEmpty) {
      return Center(
        child: Text(
          emptyText,
          style: const TextStyle(color: Colors.white54, fontSize: 16),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: signals.length,
      itemBuilder: (context, index) {
        final sig = signals[index];
        return Card(
          color: const Color(0xFF151C2B),
          margin: const EdgeInsets.only(bottom: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFF28344B)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00C853).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${sig.symbol}  •  ${sig.timeframe}',
                        style: const TextStyle(
                          color: Color(0xFF00E676),
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (sig.aiConfidencePct != null)
                      Chip(
                        backgroundColor: const Color(0xFF1F2B42),
                        label: Text(
                          'ثقة AI: ${sig.aiConfidencePct!.toStringAsFixed(1)}%',
                          style: const TextStyle(
                            color: Colors.cyanAccent,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const Spacer(),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00C853),
                        foregroundColor: Colors.black,
                      ),
                      onPressed: () => _showBuyConfirmationDialog(sig),
                      icon: const Icon(Icons.shopping_cart_checkout, size: 18),
                      label: const Text(
                        'شراء فوري (Testnet)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 24,
                  runSpacing: 8,
                  children: [
                    _metricItem(
                      'سعر الدخول',
                      '${sig.entryPrice} USDT',
                      Colors.white,
                    ),
                    _metricItem(
                      'وقف الخسارة (SL)',
                      '${sig.stopLoss.toStringAsFixed(4)} (-${sig.riskPct.toStringAsFixed(2)}%)',
                      Colors.redAccent,
                    ),
                    _metricItem(
                      'الهدف الأول (TP1)',
                      '${sig.takeProfit1.toStringAsFixed(4)} (+${sig.rewardPct.toStringAsFixed(2)}%)',
                      Colors.greenAccent,
                    ),
                    _metricItem(
                      'الهدف الثاني (TP2)',
                      sig.takeProfit2.toStringAsFixed(4),
                      Colors.tealAccent,
                    ),
                    _metricItem(
                      'RSI (14)',
                      sig.rsi14.toStringAsFixed(1),
                      Colors.amberAccent,
                    ),
                    _metricItem(
                      'السيولة',
                      '${sig.volumeRatio.toStringAsFixed(2)}x',
                      Colors.lightBlueAccent,
                    ),
                  ],
                ),
                if (sig.reasons.isNotEmpty) ...[
                  const Divider(color: Color(0xFF28344B), height: 22),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: sig.reasons
                        .map(
                          (r) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF101622),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '• $r',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _metricItem(String label, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}
