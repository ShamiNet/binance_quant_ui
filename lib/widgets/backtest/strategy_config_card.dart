import 'package:flutter/material.dart';

import '../../models/backtest_result.dart';
import '../../quant_theme.dart';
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
  Widget build(BuildContext context) {
    final isProfit = config.netProfitUsdt >= 0;
    final pnlColor = isProfit ? QuantTheme.emerald : QuantTheme.crimson;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: QuantTheme.glassCardDecoration(
        fillColor: QuantTheme.background,
        borderColor: pnlColor.withValues(alpha: 0.32),
        radius: 12,
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: QuantTheme.pillBadgeDecoration(
                  QuantTheme.cyan,
                  radius: 8,
                  fillAlpha: 0.13,
                ),
                child: Text(
                  '$symbol • $timeframe',
                  textDirection: TextDirection.ltr,
                  style: QuantTheme.tabularNumberStyle(
                    color: QuantTheme.cyan,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: QuantTheme.raised,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: QuantTheme.line),
                ),
                child: Text(
                  'AI >= ${config.minAiConfidence.toStringAsFixed(0)}%  |  SL: ${config.slMult}x  |  TP: ${config.tpMult}x',
                  textDirection: TextDirection.ltr,
                  style: QuantTheme.tabularNumberStyle(
                    color: QuantTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: QuantTheme.raised,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: QuantTheme.line),
                ),
                child: Text(
                  'النجاح: ${config.winRatePct.toStringAsFixed(1)}% (${config.totalTrades})  |  Sharpe: ${config.sharpeRatio.toStringAsFixed(2)}',
                  style: QuantTheme.tabularNumberStyle(
                    color: QuantTheme.amber,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: QuantTheme.pillBadgeDecoration(
                  pnlColor,
                  radius: 8,
                  fillAlpha: 0.14,
                ),
                child: Text(
                  '${isProfit ? "+" : ""}${config.netProfitUsdt.toStringAsFixed(2)} USDT',
                  textDirection: TextDirection.ltr,
                  style: QuantTheme.tabularNumberStyle(
                    color: pnlColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: onApply,
                style: OutlinedButton.styleFrom(
                  foregroundColor: QuantTheme.cyan,
                  backgroundColor: QuantTheme.cyan.withValues(alpha: 0.08),
                  side: BorderSide(
                    color: QuantTheme.cyan.withValues(alpha: 0.45),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: const Text(
                  'تطبيق للاختبار',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              StrategyApprovalButton(
                api: StrategyApiService(baseUrl),
                symbol: symbol,
                timeframe: timeframe,
                config: config,
              ),
            ],
          ),
        ],
      ),
    );
  }
}