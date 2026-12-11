import 'package:flutter/material.dart';

import 'workspace_heading.dart';

import '../models/backtest_result.dart';
import '../services/quant_api_service.dart';
import 'backtest/backtest_metrics_grid.dart';
import 'backtest/backtest_trades_table.dart';
import 'backtest/equity_curve_chart.dart';
import 'backtest/strategy_optimizer_panel.dart';
import 'backtest/walk_forward_panel.dart';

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
      setState(() => _result = res);
    } catch (e) {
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
            icon: Icons.query_stats,
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 19, 32, 49),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 245,
                  child: TextField(
                    controller: _symbolsCtrl,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      labelText: 'العملات (مفصولة بفاصلة)',
                      labelStyle: TextStyle(color: Colors.white60),
                    ),
                  ),
                ),
                DropdownButton<String>(
                  value: _timeframe,
                  dropdownColor: const Color(0xFF1B2434),
                  style: const TextStyle(color: Colors.white),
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
                DropdownButton<int>(
                  value: _candles,
                  dropdownColor: const Color(0xFF1B2434),
                  style: const TextStyle(color: Colors.white),
                  items: [555, 999, 1555, 2555]
                      .map(
                        (c) =>
                            DropdownMenuItem(value: c, child: Text('$c شمعة')),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _candles = v ?? 1555),
                ),
                SizedBox(
                  width: 95,
                  child: TextField(
                    controller: _capitalCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      labelText: 'رأس المال \$',
                      labelStyle: TextStyle(color: Colors.white60),
                    ),
                  ),
                ),
                SizedBox(
                  width: 95,
                  child: TextField(
                    controller: _tradeCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      labelText: 'الصفقة \$',
                      labelStyle: TextStyle(color: Colors.white60),
                    ),
                  ),
                ),
                Text(
                  'SL: ${_slMult}x | TP: ${_tpMult}x',
                  style: const TextStyle(
                    color: Colors.cyanAccent,
                    fontSize: 12,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: _useAi,
                      activeThumbColor: const Color.fromARGB(255, 243, 192, 91),
                      onChanged: (v) => setState(() => _useAi = v),
                    ),
                    const Text(
                      'فلتر AI',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: _loading ? null : _runTest,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromARGB(255, 243, 192, 91),
                    foregroundColor: Colors.black,
                  ),
                  icon: _loading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : const Icon(Icons.play_arrow_rounded),
                  label: Text(
                    _loading ? 'جاري الاختبار...' : 'تشغيل الاختبار الرجعي',
                    style: const TextStyle(fontWeight: FontWeight.bold),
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
            Text(_error!, style: const TextStyle(color: Color(0xFFF6465D))),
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
}
