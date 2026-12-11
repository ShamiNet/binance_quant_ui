import 'dart:async';

import 'package:flutter/material.dart';

import 'workspace_heading.dart';

import '../models/coin_report.dart';
import '../models/spot_signal.dart';
import 'candlestick_chart_widget.dart';
import 'info_explain_box.dart';
import 'inspection/inspection_analysis_cards.dart';
import 'inspection/inspection_controls_bar.dart';
import 'inspection/inspection_header_and_mtf.dart';
import 'inspection/trade_advisory_banner.dart';

class CoinInspectionTabView extends StatelessWidget {
  final TextEditingController symbolController;
  final String selectedTimeframe;
  final bool isAutoRefresh;
  final DateTime? lastUpdatedAt;
  final bool isInspecting;
  final bool isTrainingAi;
  final bool isServerOnline;
  final CoinInspectionReport? report;
  final String? errorMessage;
  final Future<dynamic> Function(String newTimeframe) onTimeframeChanged;
  final ValueChanged<bool> onAutoRefreshChanged;
  final Future<dynamic> Function() onTrainAiPressed;
  final Future<dynamic> Function([String? customSymbol]) onInspectPressed;
  final ValueChanged<SpotSignal> onBuyPressed;

  const CoinInspectionTabView({
    super.key,
    required this.symbolController,
    required this.selectedTimeframe,
    required this.isAutoRefresh,
    required this.lastUpdatedAt,
    required this.isInspecting,
    required this.isTrainingAi,
    required this.isServerOnline,
    required this.report,
    required this.errorMessage,
    required this.onTimeframeChanged,
    required this.onAutoRefreshChanged,
    required this.onTrainAiPressed,
    required this.onInspectPressed,
    required this.onBuyPressed,
  });

  @override
  Widget build(BuildContext context) {
    final currentReport = report;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const WorkspaceHeading(
            title: 'مختبر تحليل العملة',
            subtitle: 'السعر، السياق الفني وقرار المستشار مع تحديث لحظي.',
            icon: Icons.candlestick_chart_outlined,
          ),
          InspectionTopControlBar(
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
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.redAccent),
              ),
              child: Text(
                errorMessage!,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          if (isInspecting && currentReport == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 60),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (currentReport != null) ...[
            InspectionHeaderSignalCard(report: currentReport),
            const SizedBox(height: 10),
            InspectionMtfConsensusBar(mtf: currentReport.mtfConsensus),
            const SizedBox(height: 10),
            InfoExplainBox(
              title:
                  'شارت الشموع والخريطة الحرارية (Candlesticks & AI Heatmap)',
              benefit: 'يعرض حركة السعر، المتوسطات المتحركة، إشارات القمم (✕ قمة) والقيعان (◆ قاع)، وعلامة نقطة النصيحة (★)، وثقة الذكاء الاصطناعي لكل شمعة.',
              howToUse: 'مرّر مؤشر الماوس فوق أي شمعة لقراءة بياناتها، وراقب وصول السعر إلى خط النصيحة النجمي (★) قبل التنفيذ.',
              accentColor: Colors.amberAccent,
              showHelpIcon: true,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF131722),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: CandlestickChartWidget(
                  advisoryBanner: TradeAdvisoryBanner(
                    report: currentReport,
                    isServerOnline: isServerOnline,
                    onBuyPressed: onBuyPressed,
                  ),
                  candles: currentReport.candles,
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
            Row(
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
            ),
          ],
        ],
      ),
    );
  }
}
