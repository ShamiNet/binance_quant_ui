import 'dart:async';
import 'package:flutter/material.dart';
import '../models/coin_report.dart';
import '../models/spot_signal.dart';
import 'candlestick_chart_widget.dart';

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

  static const List<String> _timeframes = [
    '1s',
    '5s',
    '15s',
    '30s',
    '1m',
    '5m',
    '15m',
    '1h',
    '4h',
    '1d',
  ];

  static const List<String> _quickSymbols = [
    'BTC/USDT',
    'ETH/USDT',
    'SOL/USDT',
    'BNB/USDT',
    'XRP/USDT',
    'DOGE/USDT',
    'AVAX/USDT',
    'SUI/USDT',
  ];

  String _formatPrice(double price) {
    if (price >= 1000) return price.toStringAsFixed(2);
    if (price >= 1) return price.toStringAsFixed(4);
    if (price >= 0.01) return price.toStringAsFixed(5);
    return price.toStringAsFixed(7);
  }

  String _formatCompactUsdt(double val) {
    final absVal = val.abs();
    final sign = val < 0 ? '-' : '';
    if (absVal >= 1000000) {
      return '$sign\$${(absVal / 1000000).toStringAsFixed(2)}M';
    }
    if (absVal >= 1000) {
      return '$sign\$${(absVal / 1000).toStringAsFixed(1)}K';
    }
    return '$sign\$${absVal.toStringAsFixed(0)}';
  }

  SpotSignal _toSpotSignal(CoinInspectionReport r) {
    final entry = r.entryPrice > 0 ? r.entryPrice : r.price;
    final sl = r.stopLoss > 0 ? r.stopLoss : entry * 0.985;
    final tp1 = r.takeProfit1 > 0 ? r.takeProfit1 : entry * 1.025;
    final tp2 = r.takeProfit2 > 0 ? r.takeProfit2 : entry * 1.045;

    return SpotSignal.fromJson({
      'symbol': r.symbol,
      'timeframe': r.timeframe,
      'candle_time': r.candles.isNotEmpty ? r.candles.last.time : 'الآن',
      'entry_price': entry,
      'stop_loss': sl,
      'take_profit_1': tp1,
      'take_profit_2': tp2,
      'rsi_14': (r.indicators['rsi'] as num?)?.toDouble() ?? 50.0,
      'volume_ratio': (r.indicators['vol_ratio'] as num?)?.toDouble() ?? 1.0,
      'ai_confidence_pct': r.aiConfidence,
      'reasons': [
        'فحص مباشر على فريم ${r.timeframe}',
        'إجماع الفريمات MTF: ${r.mtfConsensus.consensusPct.toStringAsFixed(1)}%',
      ],
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentReport = report;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTopControlBar(),
          const SizedBox(height: 10),
          _buildTimeframeBar(),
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
            _buildHeaderSignalCard(currentReport),
            const SizedBox(height: 10),
            _buildMtfConsensusBar(currentReport.mtfConsensus),
            const SizedBox(height: 10),
            Container(
              height: 415,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF131722),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: CandlestickChartWidget(
                candles: currentReport.candles,
                entryPrice: currentReport.entryPrice,
                stopLoss: currentReport.stopLoss,
                takeProfit1: currentReport.takeProfit1,
                takeProfit2: currentReport.takeProfit2,
              ),
            ),
            const SizedBox(height: 12),
            _buildOrderFlowCard(currentReport.orderFlow),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildExpertFiltersCard(currentReport)),
                const SizedBox(width: 12),
                Expanded(child: _buildIndicatorsAndBacktestCard(currentReport)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTopControlBar() {
    final updateLabel = lastUpdatedAt != null
        ? '${lastUpdatedAt!.hour.toString().padLeft(2, '0')}:${lastUpdatedAt!.minute.toString().padLeft(2, '0')}:${lastUpdatedAt!.second.toString().padLeft(2, '0')}'
        : '--:--:--';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F2E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 170,
                child: TextField(
                  controller: symbolController,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    labelText: 'رمز العملة',
                    labelStyle: const TextStyle(color: Colors.white60),
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFF121622),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onSubmitted: (val) {
                    final sym = val.trim().toUpperCase();
                    if (sym.isNotEmpty) {
                      onInspectPressed(sym);
                    }
                  },
                ),
              ),
              ElevatedButton.icon(
                onPressed: (!isServerOnline || isInspecting)
                    ? null
                    : () => onInspectPressed(),
                icon: const Icon(Icons.search, size: 18),
                label: const Text('فحص الآن'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2962FF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                ),
              ),
              OutlinedButton.icon(
                onPressed: (!isServerOnline || isTrainingAi)
                    ? null
                    : () => onTrainAiPressed(),
                icon: isTrainingAi
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.psychology, size: 18, color: Colors.amber),
                label: Text(
                  isTrainingAi
                      ? 'جاري تدريب AI...'
                      : 'تدريب AI لفريم ($selectedTimeframe)',
                  style: const TextStyle(color: Colors.amber),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.amber),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: isAutoRefresh,
                    activeThumbColor: const Color(0xFF00E676),
                    onChanged: onAutoRefreshChanged,
                  ),
                  Text(
                    isAutoRefresh ? 'تحديث لحظي ($updateLabel)' : 'تحديث متوقف',
                    style: TextStyle(
                      color: isAutoRefresh ? Colors.greenAccent : Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              if (report != null)
                ElevatedButton.icon(
                  onPressed: !isServerOnline
                      ? null
                      : () => onBuyPressed(_toSpotSignal(report!)),
                  icon: const Icon(Icons.shopping_cart_checkout, size: 18),
                  label: const Text('تنفيذ شراء (Testnet)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00C853),
                    foregroundColor: Colors.black,
                    textStyle: const TextStyle(fontWeight: FontWeight.bold),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _quickSymbols.map((sym) {
                final isSelected = sym == symbolController.text.trim().toUpperCase();
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(sym),
                    selected: isSelected,
                    onSelected: (_) => onInspectPressed(sym),
                    selectedColor: const Color(0xFF2962FF),
                    backgroundColor: const Color(0xFF121622),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.white70,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeframeBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF161B26),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          const Text(
            'فريم الشارت:',
            style: TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _timeframes.map((tf) {
                  final active = tf == selectedTimeframe;
                  final isSec = tf.endsWith('s');
                  return Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: InkWell(
                      onTap: () => onTimeframeChanged(tf),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: active
                              ? const Color(0xFFF0B90B)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          tf,
                          style: TextStyle(
                            color: active
                                ? Colors.black
                                : (isSec ? Colors.amberAccent : Colors.white70),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderSignalCard(CoinInspectionReport r) {
    Color sigColor = Colors.grey;
    String sigLabel = 'انتظار (HOLD)';
    if (r.signal == 'BUY') {
      sigColor = const Color(0xFF00E676);
      sigLabel = 'إشارة شراء (BUY)';
    } else if (r.signal.startsWith('SELL')) {
      sigColor = const Color(0xFFFF5252);
      sigLabel = 'إشارة خروج (${r.signal})';
    } else if (r.signal == 'FILTERED') {
      sigColor = Colors.orangeAccent;
      sigLabel = 'محظور عند القمة (FILTERED)';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F2E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: sigColor.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    r.symbol,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      r.timeframe,
                      style: const TextStyle(color: Colors.amber, fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '\$${_formatPrice(r.price)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(width: 24),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: sigColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: sigColor),
            ),
            child: Text(
              sigLabel,
              style: TextStyle(
                color: sigColor,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const Spacer(),
          _buildPriceTargetChip('دخول', r.entryPrice, Colors.blueAccent),
          const SizedBox(width: 8),
          _buildPriceTargetChip('وقف خسارة SL', r.stopLoss, Colors.redAccent),
          const SizedBox(width: 8),
          _buildPriceTargetChip('هدف TP1', r.takeProfit1, Colors.greenAccent),
          const SizedBox(width: 8),
          _buildPriceTargetChip('هدف TP2', r.takeProfit2, Colors.tealAccent),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'ثقة AI: ${r.aiConfidence.toStringAsFixed(1)}%',
                style: TextStyle(
                  color: r.aiConfidence >= r.aiThreshold
                      ? Colors.greenAccent
                      : Colors.white70,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              Text(
                'العتبة: ${r.aiThreshold.toStringAsFixed(0)}%',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPriceTargetChip(String label, double price, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF121622),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(color: color, fontSize: 11)),
          const SizedBox(height: 2),
          Text(
            _formatPrice(price),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMtfConsensusBar(MtfConsensusData mtf) {
    Color barColor = Colors.amber;
    if (mtf.consensusPct >= 65) {
      barColor = const Color(0xFF00E676);
    } else if (mtf.consensusPct <= 38) {
      barColor = const Color(0xFFFF5252);
    }

    const orderedTfs = ['1m', '15m', '1h', '4h'];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF181D2B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: barColor.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(Icons.layers, color: barColor, size: 20),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'إجماع الفريمات (MTF): ',
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '${mtf.consensusPct.toStringAsFixed(1)}%',
                    style: TextStyle(
                      color: barColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              Text(
                mtf.summaryAr,
                style: const TextStyle(color: Colors.white54, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 120,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (mtf.consensusPct / 100.0).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            ),
          ),
          const Spacer(),
          Wrap(
            spacing: 8,
            children: orderedTfs.map((tf) {
              final item = mtf.frames[tf];
              final bias = item?.bias ?? 'NEUTRAL';
              final rsiVal = item?.rsi ?? 50.0;

              Color tfColor = Colors.amber;
              IconData icon = Icons.remove;
              if (bias == 'BULLISH') {
                tfColor = const Color(0xFF00E676);
                icon = Icons.arrow_upward;
              } else if (bias == 'BEARISH') {
                tfColor = const Color(0xFFFF5252);
                icon = Icons.arrow_downward;
              }

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: tfColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: tfColor.withValues(alpha: 0.5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tf,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(icon, color: tfColor, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      'RSI ${rsiVal.toStringAsFixed(0)}',
                      style: TextStyle(color: tfColor, fontSize: 11),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderFlowCard(OrderFlowData flow) {
    final bidFlex = (flow.bidSharePct.round()).clamp(5, 95);
    final askFlex = (100 - bidFlex).clamp(5, 95);

    Color flowColor = Colors.amberAccent;
    if (flow.flowBias.contains('BUY')) {
      flowColor = const Color(0xFF00E676);
    } else if (flow.flowBias.contains('SELL')) {
      flowColor = const Color(0xFFFF5252);
    }

    final deltaPositive = flow.netDeltaUsdt >= 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F2E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.waterfall_chart, color: Colors.cyanAccent, size: 20),
              const SizedBox(width: 8),
              const Text(
                'عمق السيولة وتدفق الأوامر (Order Book & Volume Delta)',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: flowColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: flowColor.withValues(alpha: 0.6)),
                ),
                child: Text(
                  flow.flowLabelAr,
                  style: TextStyle(
                    color: flowColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'طلبات الشراء (Bids): ${flow.bidSharePct.toStringAsFixed(1)}% (${_formatCompactUsdt(flow.bidUsdt)})',
                style: const TextStyle(
                  color: Color(0xFF00E676),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              Text(
                'عروض البيع (Asks): ${flow.askSharePct.toStringAsFixed(1)}% (${_formatCompactUsdt(flow.askUsdt)})',
                style: const TextStyle(
                  color: Color(0xFFFF5252),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  Expanded(
                    flex: bidFlex,
                    child: Container(color: const Color(0xFF00C853)),
                  ),
                  Expanded(
                    flex: askFlex,
                    child: Container(color: const Color(0xFFFF5252)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _buildMetricBadge(
                'نسبة Bid/Ask',
                '${flow.bidAskRatio.toStringAsFixed(2)}x',
                flow.bidAskRatio >= 1.0 ? Colors.greenAccent : Colors.redAccent,
              ),
              _buildMetricBadge(
                'صافي دلتا الحجم (15 شمعة)',
                '${_formatCompactUsdt(flow.netDeltaUsdt)} (${flow.volumeDeltaPct.toStringAsFixed(1)}%)',
                deltaPositive ? Colors.greenAccent : Colors.redAccent,
              ),
              _buildMetricBadge(
                'السبريد (Spread)',
                '${flow.spreadPct.toStringAsFixed(4)}%',
                Colors.white70,
              ),
              if (flow.bidWallPrice > 0)
                _buildMetricBadge(
                  'أقوى جدار شراء',
                  '${_formatPrice(flow.bidWallPrice)} (${_formatCompactUsdt(flow.bidWallUsdt)})',
                  const Color(0xFF00E676),
                ),
              if (flow.askWallPrice > 0)
                _buildMetricBadge(
                  'أقوى جدار بيع',
                  '${_formatPrice(flow.askWallPrice)} (${_formatCompactUsdt(flow.askWallUsdt)})',
                  const Color(0xFFFF5252),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricBadge(String title, String value, Color valueColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF121622),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white54, fontSize: 11)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpertFiltersCard(CoinInspectionReport r) {
    final filters = r.expertFilters;
    final bool blocked = filters['anti_top_blocked'] == true;
    final List<dynamic> reasons =
        filters['anti_top_reasons'] is List ? filters['anti_top_reasons'] : [];
    final String regimeAr = (filters['market_regime_ar'] ?? 'غير محدد').toString();
    final bool hasDiv = filters['bearish_divergence'] == true;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F2E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'فلاتر الخبراء وحماية القمم (Quant Filters)',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text('بيئة السوق: ', style: TextStyle(color: Colors.white60, fontSize: 12)),
              Text(
                regimeAr,
                style: const TextStyle(
                  color: Colors.amberAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Text('الانحراف السلبي RSI: ', style: TextStyle(color: Colors.white60, fontSize: 12)),
              Text(
                hasDiv ? 'مرصود (تحذير)' : 'سليم (لا يوجد)',
                style: TextStyle(
                  color: hasDiv ? Colors.redAccent : Colors.greenAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: blocked
                  ? Colors.red.withValues(alpha: 0.14)
                  : Colors.green.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: blocked ? Colors.redAccent : Colors.greenAccent,
              ),
            ),
            child: blocked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'حظر الدخول عند القمة نشط:',
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ...reasons.map(
                        (reason) => Text(
                          '• $reason',
                          style: const TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ),
                    ],
                  )
                : const Text(
                    'مسار الدخول آمن — لا توجد إشارات تشبع أو قمة سعرية',
                    style: TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildIndicatorsAndBacktestCard(CoinInspectionReport r) {
    final ind = r.indicators;
    final bt = r.backtest;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F2E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'المؤشرات الفنية والاختبار التاريخي السريع',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _buildMetricBadge('RSI (14)', '${ind['rsi'] ?? 50}', Colors.cyanAccent),
              _buildMetricBadge('EMA 20', _formatPrice((ind['ema20'] ?? 0).toDouble()), Colors.amberAccent),
              _buildMetricBadge('EMA 50', _formatPrice((ind['ema50'] ?? 0).toDouble()), Colors.purpleAccent),
              _buildMetricBadge('نسبة الحجم', '${ind['vol_ratio'] ?? 1.0}x', Colors.white),
              _buildMetricBadge('صفقات المحاكاة', '${bt.totalTrades}', Colors.white70),
              _buildMetricBadge(
                'نسبة النجاح',
                '${bt.winRate.toStringAsFixed(1)}%',
                bt.winRate >= 55 ? Colors.greenAccent : Colors.amber,
              ),
              _buildMetricBadge(
                'صافي العائد',
                '${bt.netPnlPct >= 0 ? '+' : ''}${bt.netPnlPct.toStringAsFixed(2)}%',
                bt.netPnlPct >= 0 ? Colors.greenAccent : Colors.redAccent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}