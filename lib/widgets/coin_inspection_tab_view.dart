import 'dart:async';

import 'package:flutter/material.dart';

import '../models/coin_report.dart';
import '../models/guard_status.dart';
import '../models/spot_signal.dart';
import '../models/trade_record.dart';
import '../quant_theme.dart';
import 'candlestick_chart_widget.dart';
import 'info_explain_box.dart';
import 'inspection/inspection_analysis_cards.dart';
import 'inspection/inspection_controls_bar.dart';
import 'inspection/inspection_header_and_mtf.dart';
import 'inspection/trade_advisory_banner.dart';
import 'workspace_heading.dart';
import '../services/live_chart_candles.dart';

import 'package:flutter/foundation.dart';

class CoinInspectionTabView extends StatelessWidget {
  final ValueListenable<LiveCandleSnapshot?>? liveCandles;
  final VoidCallback? onDefaultsPressed;
  final TextEditingController symbolController;
  final String selectedTimeframe;
  final bool isAutoRefresh;
  final DateTime? lastUpdatedAt;
  final bool isInspecting;
  final bool isTrainingAi;
  final bool isServerOnline;
  final CoinInspectionReport? report;
  final List<ExecutedTradeRecord> userTrades;
  final List<GuardedPosition> activePositions;
  final String? errorMessage;
  final Future<dynamic> Function(String newTimeframe) onTimeframeChanged;
  final ValueChanged<bool> onAutoRefreshChanged;
  final Future<dynamic> Function() onTrainAiPressed;
  final Future<dynamic> Function([String? customSymbol]) onInspectPressed;
  final ValueChanged<SpotSignal> onBuyPressed;

  const CoinInspectionTabView({
    this.onDefaultsPressed,
    this.liveCandles,
    super.key,
    required this.symbolController,
    required this.selectedTimeframe,
    required this.isAutoRefresh,
    required this.lastUpdatedAt,
    required this.isInspecting,
    required this.isTrainingAi,
    required this.isServerOnline,
    required this.report,
    this.userTrades = const [],
    this.activePositions = const [],
    required this.errorMessage,
    required this.onTimeframeChanged,
    required this.onAutoRefreshChanged,
    required this.onTrainAiPressed,
    required this.onInspectPressed,
    required this.onBuyPressed,
  });

  @override
  Widget build(BuildContext context) {
    String key(String value) =>
        value.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final currentReport =
        report != null &&
            report!.timeframe == selectedTimeframe &&
            key(report!.symbol) == key(symbolController.text)
        ? report
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const WorkspaceHeading(
            title: 'مختبر تحليل العملة',
            subtitle: 'السعر، السياق الفني وقرار المستشار مع تحديث لحظي.',
            icon: Icons.candlestick_chart_outlined,
          ),
          InspectionTopControlBar(
            onDefaultsPressed: onDefaultsPressed,
            symbolController: symbolController,
            selectedTimeframe: selectedTimeframe,
            isAutoRefresh: isAutoRefresh,
            lastUpdatedAt: lastUpdatedAt,
            isInspecting: isInspecting,
            isTrainingAi: isTrainingAi,
            isServerOnline: isServerOnline,
            report: currentReport,
            onAutoRefreshChanged: onAutoRefreshChanged,
            onTrainAiPressed: onTrainAiPressed,
            onInspectPressed: onInspectPressed,
            onBuyPressed: onBuyPressed,
          ),
          const SizedBox(height: 10),
          InspectionTimeframeBar(
            selectedTimeframe: selectedTimeframe,
            onTimeframeChanged: onTimeframeChanged,
          ),
          const SizedBox(height: 12),
          if (errorMessage != null && errorMessage!.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: QuantTheme.crimson.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: QuantTheme.crimson.withValues(alpha: 0.55),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: QuantTheme.crimson,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      errorMessage!,
                      style: const TextStyle(
                        color: QuantTheme.crimson,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (isInspecting && currentReport == null)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 28),
              padding: const EdgeInsets.symmetric(vertical: 48),
              decoration: QuantTheme.glassCardDecoration(),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: QuantTheme.cyan),
                  SizedBox(height: 14),
                  Text(
                    'جاري تحليل البيانات الفنية والذكاء الاصطناعي...',
                    style: TextStyle(
                      color: QuantTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            )
          else if (currentReport != null) ...[
            InspectionHeaderSignalCard(report: currentReport),
            const SizedBox(height: 10),
            InspectionMtfConsensusBar(mtf: currentReport.mtfConsensus),
            const SizedBox(height: 10),
            InfoExplainBox(
              title:
                  'شارت الشموع والخريطة الحرارية (Candlesticks & AI Heatmap)',
              benefit: 'يعرض حركة السعر، المتوسطات المتحركة، أماكن صفقاتك المنفّذة (★ شرائي/بيعي)، إشارات القمم والقيعان، وثقة الذكاء الاصطناعي لكل شمعة.',
              howToUse: 'مرّر مؤشر الماوس فوق أي شمعة لقراءة بياناتها، وراقب رموز صفقاتك المنفّذة وخط النصيحة النجمي.',
              accentColor: QuantTheme.amber,
              showHelpIcon: true,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: QuantTheme.glassCardDecoration(
                  fillColor: QuantTheme.surface,
                  radius: 14,
                ),
                child: CandlestickChartWidget(
                  liveCandles: liveCandles,
                  advisoryBanner: TradeAdvisoryBanner(
                    report: currentReport,
                    isServerOnline: isServerOnline,
                    onBuyPressed: onBuyPressed,
                  ),
                  candles: currentReport.candles,
                  symbol: currentReport.symbol,
                  timeframe: currentReport.timeframe,
                  userTrades: userTrades,
                  activePositions: activePositions,
                  entryPrice: currentReport.entryPrice,
                  stopLoss: currentReport.stopLoss,
                  takeProfit1: currentReport.takeProfit1,
                  takeProfit2: currentReport.takeProfit2,
                  advisory: currentReport.advisory,
                ),
              ),
            ),
            const SizedBox(height: 12),
            InspectionOrderFlowCard(flow: currentReport.orderFlow),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 860) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InspectionExpertFiltersCard(report: currentReport),
                      const SizedBox(height: 12),
                      InspectionIndicatorsCard(report: currentReport),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: InspectionExpertFiltersCard(report: currentReport),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InspectionIndicatorsCard(report: currentReport),
                    ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
