import 'package:flutter/material.dart';
import '../models/spot_signal.dart';

class SignalsTabView extends StatelessWidget {
  final List<SpotSignal> signals;
  final String emptyText;
  final void Function(SpotSignal signal) onBuyPressed;

  const SignalsTabView({
    super.key,
    required this.signals,
    required this.emptyText,
    required this.onBuyPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (signals.isEmpty) {
      return Center(
        child: Text(
          emptyText,
          style: const TextStyle(color: Colors.white54, fontSize: 16),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: signals.length,
      itemBuilder: (context, index) {
        final sig = signals[index];
        return Card(
          color: const Color(0xFF151C2B),
          margin: const EdgeInsets.only(bottom: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFF28344B)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00C853).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${sig.symbol}  •  ${sig.timeframe}',
                        style: const TextStyle(
                          color: Color(0xFF00E676),
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (sig.aiConfidencePct != null)
                      Chip(
                        backgroundColor: const Color(0xFF1F2B42),
                        label: Text(
                          'ثقة AI: ${sig.aiConfidencePct!.toStringAsFixed(1)}%',
                          style: const TextStyle(color: Colors.cyanAccent, fontSize: 12),
                        ),
                      ),
                    const Spacer(),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00C853),
                        foregroundColor: Colors.black,
                      ),
                      onPressed: () => onBuyPressed(sig),
                      icon: const Icon(Icons.shopping_cart_checkout, size: 18),
                      label: const Text(
                        'شراء فوري (Testnet)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 24,
                  runSpacing: 8,
                  children: [
                    _metricItem('سعر الدخول', '${sig.entryPrice} USDT', Colors.white),
                    _metricItem(
                      'وقف الخسارة (SL)',
                      '${sig.stopLoss.toStringAsFixed(4)} (-${sig.riskPct.toStringAsFixed(2)}%)',
                      Colors.redAccent,
                    ),
                    _metricItem(
                      'الهدف الأول (TP1)',
                      '${sig.takeProfit1.toStringAsFixed(4)} (+${sig.rewardPct.toStringAsFixed(2)}%)',
                      Colors.greenAccent,
                    ),
                    _metricItem(
                      'الهدف الثاني (TP2)',
                      sig.takeProfit2.toStringAsFixed(4),
                      Colors.tealAccent,
                    ),
                    _metricItem('RSI (14)', sig.rsi14.toStringAsFixed(1), Colors.amberAccent),
                    _metricItem(
                      'السيولة',
                      '${sig.volumeRatio.toStringAsFixed(2)}x',
                      Colors.lightBlueAccent,
                    ),
                  ],
                ),
                if (sig.reasons.isNotEmpty) ...[
                  const Divider(color: Color(0xFF28344B), height: 22),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: sig.reasons
                        .map(
                          (r) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF101622),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '• $r',
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        );
      },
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