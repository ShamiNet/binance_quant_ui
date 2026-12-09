
import 'package:flutter/material.dart';
import '../models/coin_report.dart';
import '../models/spot_signal.dart';
import 'candlestick_chart_widget.dart';

class CoinInspectionTabView extends StatelessWidget {
  final TextEditingController symbolController;
  final bool isInspecting;
  final bool isServerOnline;
  final CoinInspectionReport? report;
  final String? errorMessage;
  final void Function([String? customSymbol]) onInspectPressed;
  final void Function(SpotSignal signal) onBuyPressed;

  const CoinInspectionTabView({
    super.key,
    required this.symbolController,
    required this.isInspecting,
    required this.isServerOnline,
    required this.report,
    required this.errorMessage,
    required this.onInspectPressed,
    required this.onBuyPressed,
  });

  @override
  Widget build(BuildContext context) {
    final quickCoins = ['BTC/USDT', 'ETH/USDT', 'SOL/USDT', 'BNB/USDT', 'XRP/USDT', 'DOGE/USDT'];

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
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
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
                        controller: symbolController,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        onSubmitted: (_) => onInspectPressed(),
                        decoration: InputDecoration(
                          hintText: 'اكتب رمز العملة (مثال: SOL أو ETH/USDT)',
                          hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                          filled: true,
                          fillColor: const Color(0xFF101622),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.cyanAccent,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: (isInspecting || !isServerOnline) ? null : () => onInspectPressed(),
                      icon: isInspecting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                            )
                          : const Icon(Icons.analytics_outlined),
                      label: Text(
                        isInspecting ? 'جاري الفحص والتحليل...' : 'فحص العملة وإصدار التقرير',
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
                                style: const TextStyle(color: Colors.white, fontSize: 12),
                              ),
                              onPressed: (isInspecting || !isServerOnline)
                                  ? null
                                  : () => onInspectPressed(sym),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (errorMessage != null) ...[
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
                errorMessage!,
                style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
              ),
            ),
          ],
          if (report != null) ...[
            const SizedBox(height: 16),
            _buildReportCard(report!),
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
        border: Border.all(color: verdictColor.withValues(alpha: 0.6), width: 1.5),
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
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (report.isValidEntry)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00C853),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  ),
                  onPressed: () => onBuyPressed(report.toSpotSignal()),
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
              _metricItem('السعر اللحظي', '${report.livePrice} USDT', Colors.white),
              _metricItem(
                'ثقة AI / العتبة المثلى',
                report.aiConfidencePct != null
                    ? '${report.aiConfidencePct!.toStringAsFixed(1)}% / ${report.optimalThresholdPct.toStringAsFixed(1)}%'
                    : 'غير متاح',
                (report.aiConfidencePct ?? 0) >= report.optimalThresholdPct
                    ? Colors.cyanAccent
                    : Colors.orangeAccent,
              ),
              _metricItem('وقف الخسارة (SL)', '${report.stopLoss} (-${report.riskPct}%)', Colors.redAccent),
              _metricItem('الهدف الأول (TP1)', '${report.takeProfit1} (+${report.rewardPct}%)', Colors.greenAccent),
              _metricItem('الهدف الثاني (TP2)', '${report.takeProfit2}', Colors.tealAccent),
              _metricItem('RSI / ADX', '${report.rsi14} / ${report.adx14}', Colors.amberAccent),
              _metricItem('السيولة', '${report.volumeRatio}x', Colors.lightBlueAccent),
            ],
          ),
          const SizedBox(height: 18),
          CandlestickChartWidget(
            candles: report.candles,
            entryPrice: report.entryPrice,
            stopLoss: report.stopLoss,
            takeProfit1: report.takeProfit1,
            takeProfit2: report.takeProfit2,
          ),
          const Divider(color: Color(0xFF28344B), height: 28),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildChecksColumn(
                  title: 'العلامات الإيجابية المحققة:',
                  titleColor: Colors.greenAccent,
                  items: report.passedChecks,
                  emptyText: 'لا توجد علامات إيجابية محققة حالياً.',
                  icon: Icons.check,
                  iconColor: Colors.greenAccent,
                  textColor: Colors.white,
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: _buildChecksColumn(
                  title: 'ملاحظات التحذير أو أسباب عدم الدخول:',
                  titleColor: Colors.orangeAccent,
                  items: report.failedChecks,
                  emptyText: 'جميع شروط الدخول مكتملة دون أي تحذيرات.',
                  icon: Icons.warning_amber_rounded,
                  iconColor: Colors.orangeAccent,
                  textColor: Colors.white70,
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
                  report.backtest.winRatePct >= 50 ? Colors.greenAccent : Colors.amberAccent,
                ),
                _metricItem(
                  'صافي العائد التراكمي بالاختبار',
                  '${report.backtest.netReturnPct >= 0 ? '+' : ''}${report.backtest.netReturnPct}%',
                  report.backtest.netReturnPct >= 0 ? const Color(0xFF00E676) : Colors.redAccent,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChecksColumn({
    required String title,
    required Color titleColor,
    required List<String> items,
    required String emptyText,
    required IconData icon,
    required Color iconColor,
    required Color textColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(color: titleColor, fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 8),
        if (items.isEmpty)
          Text(emptyText, style: const TextStyle(color: Colors.white54, fontSize: 13))
        else
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(icon, color: iconColor, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(item, style: TextStyle(color: textColor, fontSize: 13)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _metricItem(String label, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        const SizedBox(height: 3),
        Text(value, style: TextStyle(color: valueColor, fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }
}