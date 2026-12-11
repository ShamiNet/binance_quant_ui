import 'package:flutter/material.dart';

import '../../models/backtest_result.dart';
import '../../quant_theme.dart';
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
      setState(() {
        _configs = list;
        _resultSymbol = symbol;
        _resultTimeframe = timeframe;
      });
    } catch (e) {
      if (mounted && requestId == _requestId) {
        setState(() => _err = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted && requestId == _requestId) {
        setState(() => _optimizing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: QuantTheme.glassCardDecoration(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: QuantTheme.amber.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: QuantTheme.amber.withValues(alpha: 0.35),
                  ),
                ),
                child: const Icon(
                  Icons.auto_fix_high_rounded,
                  color: QuantTheme.amber,
                  size: 19,
                ),
              ),
              const Text(
                'محسّن الاستراتيجية الذكي (Grid Search - 36 توليفة)',
                style: TextStyle(
                  color: QuantTheme.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              SizedBox(
                width: 155,
                child: TextField(
                  controller: _symCtrl,
                  textDirection: TextDirection.ltr,
                  onChanged: (_) => setState(_invalidate),
                  style: QuantTheme.tabularNumberStyle(
                    color: QuantTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'العملة للتحسين',
                    isDense: true,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _optimizing ? null : _runOptimize,
                style: OutlinedButton.styleFrom(
                  foregroundColor: QuantTheme.amber,
                  backgroundColor: QuantTheme.amber.withValues(alpha: 0.1),
                  side: BorderSide(
                    color: QuantTheme.amber.withValues(alpha: 0.5),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 13,
                  ),
                ),
                icon: _optimizing
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: QuantTheme.amber,
                        ),
                      )
                    : const Icon(Icons.tune_rounded, size: 18),
                label: Text(
                  _optimizing
                      ? 'جاري البحث عن الأفضل...'
                      : 'اكتشاف أفضل SL / TP / AI',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (_err != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: QuantTheme.crimson.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: QuantTheme.crimson.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                _err!,
                style: const TextStyle(
                  color: QuantTheme.crimson,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (_configs.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: QuantTheme.amber.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: QuantTheme.amber.withValues(alpha: 0.35),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: QuantTheme.amber,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'النتائج من عينة التحسين؛ يلزم تحقق مستقل قبل التداول الحقيقي.',
                      style: TextStyle(
                        color: QuantTheme.amber,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ..._configs.map(
              (c) => StrategyConfigCard(
                key: ValueKey(
                  '$_resultSymbol:$_resultTimeframe:${c.minAiConfidence}:${c.slMult}:${c.tpMult}',
                ),
                config: c,
                symbol: _resultSymbol!,
                timeframe: _resultTimeframe!,
                baseUrl: widget.apiService.baseUrl,
                onApply: () => widget.onApplyConfig(c),
              ),
            ),
          ],
        ],
      ),
    );
  }
}