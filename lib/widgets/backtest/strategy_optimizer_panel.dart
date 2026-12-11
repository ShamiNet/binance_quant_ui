import 'package:flutter/material.dart';
import '../../models/backtest_result.dart';
import '../../services/quant_api_service.dart';
import 'strategy_config_card.dart';

class StrategyOptimizerPanel extends StatefulWidget {
  final QuantApiService apiService;
  final String timeframe;
  final int candles;
  final double initialCapital;
  final double tradeAmountUsdt;
  final void Function(OptimizeConfigItem cfg) onApplyConfig;

  const StrategyOptimizerPanel({
    super.key,
    required this.apiService,
    required this.timeframe,
    required this.candles,
    required this.initialCapital,
    required this.tradeAmountUsdt,
    required this.onApplyConfig,
  });

  @override
  State<StrategyOptimizerPanel> createState() => _StrategyOptimizerPanelState();
}

class _StrategyOptimizerPanelState extends State<StrategyOptimizerPanel> {
  final _symCtrl = TextEditingController(text: 'BTC/USDT');
  bool _optimizing = false;
  String? _err;
  List<OptimizeConfigItem> _configs = [];

  int _requestId = 0;
  String? _resultSymbol, _resultTimeframe;

  void _invalidate() {
    _requestId++;
    _configs = [];
    _resultSymbol = _resultTimeframe = null;
    _optimizing = false;
    _err = null;
  }

  @override
  void didUpdateWidget(covariant StrategyOptimizerPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.timeframe != widget.timeframe) _invalidate();
  }

  @override
  void dispose() {
    _symCtrl.dispose();
    super.dispose();
  }

  Future<void> _runOptimize() async {
    final requestId = ++_requestId;
    final raw = _symCtrl.text.trim().toUpperCase();
    final symbol = raw.contains('/') ? raw : '$raw/USDT';
    final timeframe = widget.timeframe;
    setState(() {
      _optimizing = true;
      _err = null;
      _configs = [];
    });
    try {
      final list = await widget.apiService.optimizeSymbolStrategy(
        symbol: symbol,
        timeframe: timeframe,
        candles: widget.candles,
        initialCapital: widget.initialCapital,
        tradeAmountUsdt: widget.tradeAmountUsdt,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() { _configs = list; _resultSymbol = symbol; _resultTimeframe = timeframe; });
    } catch (e) {
      if (mounted && requestId == _requestId) setState(() => _err = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted && requestId == _requestId) setState(() => _optimizing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 19, 32, 49),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Icon(Icons.auto_fix_high, color: Color.fromARGB(255, 243, 192, 91), size: 20),
              const Text('محسّن الاستراتيجية الذكي (Grid Search - 36 توليفة)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
              SizedBox(
                width: 145,
                child: TextField(
                  controller: _symCtrl,
                  onChanged: (_) => setState(_invalidate),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'العملة للتحسين', labelStyle: TextStyle(color: Colors.white60)),
                ),
              ),
              ElevatedButton.icon(
                onPressed: _optimizing ? null : _runOptimize,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1F2A3D), foregroundColor: const Color.fromARGB(255, 243, 192, 91)),
                icon: _optimizing
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Color.fromARGB(255, 243, 192, 91)))
                    : const Icon(Icons.tune),
                label: Text(_optimizing ? 'جاري البحث عن الأفضل...' : 'اكتشاف أفضل SL / TP / AI'),
              ),
            ],
          ),
          if (_err != null) ...[
            const SizedBox(height: 8),
            Text(_err!, style: const TextStyle(color: Color(0xFFF6465D), fontSize: 12)),
          ],
          if (_configs.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text('النتائج من عينة التحسين؛ يلزم تحقق مستقل قبل التداول الحقيقي.',
                style: TextStyle(color: Colors.amber, fontSize: 12)),
            ..._configs.map((c) => StrategyConfigCard(
              key: ValueKey('$_resultSymbol:$_resultTimeframe:${c.minAiConfidence}:${c.slMult}:${c.tpMult}'),
              config: c, symbol: _resultSymbol!, timeframe: _resultTimeframe!,
              baseUrl: widget.apiService.baseUrl,
              onApply: () => widget.onApplyConfig(c),
            )),
          ],
        ],
      ),
    );
  }
}
