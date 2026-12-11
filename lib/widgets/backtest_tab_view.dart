import 'package:flutter/material.dart';

import '../models/backtest_result.dart';
import '../quant_theme.dart';
import '../services/quant_api_service.dart';
import 'backtest/backtest_metrics_grid.dart';
import 'backtest/backtest_trades_table.dart';
import 'backtest/equity_curve_chart.dart';
import 'backtest/strategy_optimizer_panel.dart';
import 'backtest/walk_forward_panel.dart';
import 'workspace_heading.dart';

class BacktestTabView extends StatefulWidget {
  final QuantApiService apiService;

  const BacktestTabView({super.key, required this.apiService});

  @override
  State<BacktestTabView> createState() => _BacktestTabViewState();
}

class _BacktestTabViewState extends State<BacktestTabView> {
  final _symbolsCtrl = TextEditingController(text: 'BTC/USDT, ETH/USDT');
  final _capitalCtrl = TextEditingController(text: '1050');
  final _tradeCtrl = TextEditingController(text: '250');
  String _timeframe = '1h';
  int _candles = 1555;
  bool _useAi = true;
  double? _customConfidence;
  double _slMult = 1.4;
  double _tpMult = 2.2;
  bool _loading = false;
  String? _error;
  PortfolioBacktestResult? _result;

  @override
  void dispose() {
    _symbolsCtrl.dispose();
    _capitalCtrl.dispose();
    _tradeCtrl.dispose();
    super.dispose();
  }

  Future<void> _runTest() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final syms = _symbolsCtrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final res = await widget.apiService.runPortfolioBacktest(
        symbols: syms,
        timeframe: _timeframe,
        candles: _candles,
        initialCapital: double.tryParse(_capitalCtrl.text) ?? 1050.0,
        tradeAmountUsdt: double.tryParse(_tradeCtrl.text) ?? 250.0,
        useAiFilter: _useAi,
        minAiConfidence: _customConfidence,
        slMult: _slMult,
        tpMult: _tpMult,
      );
      if (!mounted) return;
      setState(() => _result = res);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final initCap = double.tryParse(_capitalCtrl.text) ?? 1050.0;
    final tradeAmt = double.tryParse(_tradeCtrl.text) ?? 250.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const WorkspaceHeading(
            title: 'اختبار الاستراتيجية',
            subtitle: 'قارن النتائج التاريخية وتحقق من ثبات الأداء عبر الزمن.',
            icon: Icons.query_stats_rounded,
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: QuantTheme.glassCardDecoration(radius: 14),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 245,
                  child: TextField(
                    controller: _symbolsCtrl,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      color: QuantTheme.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'العملات (مفصولة بفاصلة)',
                      prefixIcon: Icon(Icons.toll_rounded, size: 17),
                      isDense: true,
                    ),
                  ),
                ),
                _dropdownShell(
                  icon: Icons.schedule_rounded,
                  iconColor: QuantTheme.amber,
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _timeframe,
                      isDense: true,
                      dropdownColor: QuantTheme.raised,
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: QuantTheme.muted,
                        size: 18,
                      ),
                      style: QuantTheme.tabularNumberStyle(
                        color: QuantTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      items: ['15m', '1h', '4h', '1d']
                          .map(
                            (tf) => DropdownMenuItem(
                              value: tf,
                              child: Text('فريم $tf'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _timeframe = v ?? '1h'),
                    ),
                  ),
                ),
                _dropdownShell(
                  icon: Icons.candlestick_chart_rounded,
                  iconColor: QuantTheme.cyan,
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _candles,
                      isDense: true,
                      dropdownColor: QuantTheme.raised,
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: QuantTheme.muted,
                        size: 18,
                      ),
                      style: QuantTheme.tabularNumberStyle(
                        color: QuantTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      items: [555, 999, 1555, 2555]
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text('$c شمعة'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _candles = v ?? 1555),
                    ),
                  ),
                ),
                SizedBox(
                  width: 112,
                  child: TextField(
                    controller: _capitalCtrl,
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    style: QuantTheme.tabularNumberStyle(
                      color: QuantTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'رأس المال \$',
                      isDense: true,
                    ),
                  ),
                ),
                SizedBox(
                  width: 105,
                  child: TextField(
                    controller: _tradeCtrl,
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    style: QuantTheme.tabularNumberStyle(
                      color: QuantTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'الصفقة \$',
                      isDense: true,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 9,
                  ),
                  decoration: QuantTheme.pillBadgeDecoration(
                    QuantTheme.cyan,
                    radius: 10,
                    fillAlpha: 0.1,
                  ),
                  child: Text(
                    'SL: ${_slMult}x  |  TP: ${_tpMult}x',
                    textDirection: TextDirection.ltr,
                    style: QuantTheme.tabularNumberStyle(
                      color: QuantTheme.cyan,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: QuantTheme.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _useAi
                          ? QuantTheme.emerald.withValues(alpha: 0.45)
                          : QuantTheme.line,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 32,
                        child: Switch(
                          value: _useAi,
                          onChanged: (v) => setState(() => _useAi = v),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'فلتر AI',
                        style: TextStyle(
                          color: _useAi
                              ? QuantTheme.emerald
                              : QuantTheme.muted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: !_loading
                        ? [
                            BoxShadow(
                              color: QuantTheme.amber.withValues(alpha: 0.24),
                              blurRadius: 12,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : _runTest,
                    icon: _loading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: QuantTheme.background,
                            ),
                          )
                        : const Icon(Icons.play_arrow_rounded, size: 20),
                    label: Text(
                      _loading ? 'جاري الاختبار...' : 'تشغيل الاختبار الرجعي',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          WalkForwardPanel(api: widget.apiService, timeframe: _timeframe),
          const SizedBox(height: 12),
          StrategyOptimizerPanel(
            apiService: widget.apiService,
            timeframe: _timeframe,
            candles: _candles,
            initialCapital: initCap,
            tradeAmountUsdt: tradeAmt,
            onApplyConfig: (cfg) {
              setState(() {
                _useAi = true;
                _customConfidence = cfg.minAiConfidence;
                _slMult = cfg.slMult;
                _tpMult = cfg.tpMult;
              });
              _runTest();
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: QuantTheme.crimson.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: QuantTheme.crimson.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: QuantTheme.crimson,
                    size: 18,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: QuantTheme.crimson,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_result != null) ...[
            const SizedBox(height: 14),
            EquityCurveChart(
              points: _result!.equityCurve,
              initialCapital: _result!.initialCapital,
            ),
            const SizedBox(height: 14),
            BacktestMetricsGrid(result: _result!),
            const SizedBox(height: 14),
            BacktestTradesTable(trades: _result!.recentTrades),
          ],
        ],
      ),
    );
  }

  Widget _dropdownShell({
    required IconData icon,
    required Color iconColor,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: QuantTheme.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: QuantTheme.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 7),
          child,
        ],
      ),
    );
  }
}