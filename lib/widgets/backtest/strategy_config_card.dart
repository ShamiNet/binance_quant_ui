import 'package:flutter/material.dart';

import '../../models/backtest_result.dart';
import '../../services/strategy_api_service.dart';
import 'strategy_approval_button.dart';

class StrategyConfigCard extends StatelessWidget {
  final OptimizeConfigItem config;
  final String symbol, timeframe, baseUrl;
  final VoidCallback onApply;
  const StrategyConfigCard({
    super.key,
    required this.config,
    required this.symbol,
    required this.timeframe,
    required this.baseUrl,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('$symbol • $timeframe'),
          Text(
            'AI >= ${config.minAiConfidence.toStringAsFixed(0)}% | SL: ${config.slMult}x | TP: ${config.tpMult}x',
          ),
          Text(
            'النجاح: ${config.winRatePct.toStringAsFixed(1)}% (${config.totalTrades}) | Sharpe: ${config.sharpeRatio.toStringAsFixed(2)}',
          ),
          Text(
            '${config.netProfitUsdt.toStringAsFixed(2)} USDT',
            style: TextStyle(
              color: config.netProfitUsdt >= 0
                  ? Colors.greenAccent
                  : Colors.redAccent,
            ),
          ),
          TextButton(onPressed: onApply, child: const Text('تطبيق للاختبار')),
          StrategyApprovalButton(
            api: StrategyApiService(baseUrl),
            symbol: symbol,
            timeframe: timeframe,
            config: config,
          ),
        ],
      ),
    ),
  );
}
