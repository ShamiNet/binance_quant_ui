import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/live_chart_candles.dart';
import '../quant_theme.dart';
import 'inspection/inspection_formatters.dart' show formatCryptoPrice;

class HeaderMarketPrice extends StatefulWidget {
  final ValueListenable<LiveCandleSnapshot?> snapshot;
  final TextEditingController symbolController;
  final Widget? selectors;
  const HeaderMarketPrice({
    super.key,
    required this.snapshot,
    required this.symbolController,
    this.selectors,
  });
  @override
  State<HeaderMarketPrice> createState() => _HeaderMarketPriceState();
}

class _HeaderMarketPriceState extends State<HeaderMarketPrice> {
  Timer? timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  String key(String value) {
    final symbol = value.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    return symbol.isEmpty || symbol.endsWith('USDT') ? symbol : '${symbol}USDT';
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([widget.snapshot, widget.symbolController]),
    builder: (context, _) {
      final value = widget.snapshot.value;
      final selected = key(widget.symbolController.text);
      final matching =
          value != null &&
          key(value.symbol) == selected &&
          value.candles.isNotEmpty;
      final fresh =
          matching &&
          DateTime.now().difference(value.receivedAt).inSeconds <= 3;
      final color = fresh ? QuantTheme.emerald : QuantTheme.amber;
      return Tooltip(
        message: fresh
            ? 'السعر المباشر • Binance Spot'
            : 'بانتظار تحديث السعر؛ لا تعتمد على سعر قديم',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .08),
            border: Border.all(color: color.withValues(alpha: .4)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(Icons.circle, size: 6, color: color),
              const SizedBox(width: 6),
              if (widget.selectors != null) ...[
                widget.selectors!,
                const SizedBox(width: 6),
              ],
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    widget.selectors == null
                        ? '$selected  ${matching ? formatCryptoPrice(value.candles.last.close) : '—'}'
                        : '${matching ? formatCryptoPrice(value.candles.last.close) : '—'} USDT',
                    textDirection: TextDirection.ltr,
                    style: QuantTheme.tabularNumberStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
