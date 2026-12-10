import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/coin_report.dart';

class CandlestickChartWidget extends StatefulWidget {
  final List<CandlePoint> candles;
  final double entryPrice;
  final double stopLoss;
  final double takeProfit1;
  final double takeProfit2;

  const CandlestickChartWidget({
    super.key,
    required this.candles,
    required this.entryPrice,
    required this.stopLoss,
    required this.takeProfit1,
    required this.takeProfit2,
  });

  @override
  State<CandlestickChartWidget> createState() => _CandlestickChartWidgetState();
}

class _CandlestickChartWidgetState extends State<CandlestickChartWidget> {
  int? _hoveredIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.candles.isEmpty) {
      return const SizedBox.shrink();
    }

    final hovered = (_hoveredIndex != null &&
            _hoveredIndex! >= 0 &&
            _hoveredIndex! < widget.candles.length)
        ? widget.candles[_hoveredIndex!]
        : widget.candles.last;

    final buyCount = widget.candles.where((c) => c.signal == 'BUY').length;
    final sellCount = widget.candles
        .where((c) => c.signal != null && c.signal!.startsWith('SELL'))
        .length;
    final filteredCount = widget.candles.where((c) => c.signal == 'FILTERED').length;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF101622),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF253047)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'الشارت الفني وإشارات AI (آخر 90 شمعة)',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              Text(
                'الوقت: ${hovered.time} | O: ${hovered.open} H: ${hovered.high} L: ${hovered.low} C: ${hovered.close}${hovered.aiProb != null ? ' | AI: ${hovered.aiProb!.toStringAsFixed(1)}%' : ''}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              _markerLegend(const Color(0xFF00E676), '▲ BUY ($buyCount)'),
              _markerLegend(Colors.orangeAccent, '▼ SELL / TP ($sellCount)'),
              _markerLegend(Colors.white54, '✕ مصفّاة عند القمة ($filteredCount)'),
              _legendDot(const Color(0xFF29B6F6), 'EMA 20'),
              _legendDot(const Color(0xFFFFA726), 'EMA 50'),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 310,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return MouseRegion(
                  onExit: (_) => setState(() => _hoveredIndex = null),
                  onHover: (event) {
                    const rightAxisWidth = 72.0;
                    final chartWidth = constraints.maxWidth - rightAxisWidth;
                    if (chartWidth <= 0) return;
                    final dx = event.localPosition.dx.clamp(0.0, chartWidth);
                    final idx = ((dx / chartWidth) * widget.candles.length)
                        .floor()
                        .clamp(0, widget.candles.length - 1);
                    if (_hoveredIndex != idx) {
                      setState(() => _hoveredIndex = idx);
                    }
                  },
                  child: CustomPaint(
                    painter: _CandlestickPainter(
                      candles: widget.candles,
                      entryPrice: widget.entryPrice,
                      stopLoss: widget.stopLoss,
                      takeProfit1: widget.takeProfit1,
                      takeProfit2: widget.takeProfit2,
                      hoveredIndex: _hoveredIndex,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _markerLegend(Color color, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
      ],
    );
  }
}

class _CandlestickPainter extends CustomPainter {
  final List<CandlePoint> candles;
  final double entryPrice;
  final double stopLoss;
  final double takeProfit1;
  final double takeProfit2;
  final int? hoveredIndex;

  _CandlestickPainter({
    required this.candles,
    required this.entryPrice,
    required this.stopLoss,
    required this.takeProfit1,
    required this.takeProfit2,
    required this.hoveredIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const rightAxisWidth = 72.0;
    const bottomAxisHeight = 20.0;
    const topMargin = 22.0;
    const bottomMargin = 22.0;
    final chartWidth = size.width - rightAxisWidth;
    final drawableHeight = size.height - bottomAxisHeight - topMargin - bottomMargin;
    if (chartWidth <= 0 || drawableHeight <= 0) return;

    double minPrice = stopLoss;
    double maxPrice = takeProfit1;

    for (final c in candles) {
      minPrice = math.min(minPrice, c.low);
      maxPrice = math.max(maxPrice, c.high);
      if (c.ema20 != null) {
        minPrice = math.min(minPrice, c.ema20!);
        maxPrice = math.max(maxPrice, c.ema20!);
      }
      if (c.ema50 != null) {
        minPrice = math.min(minPrice, c.ema50!);
        maxPrice = math.max(maxPrice, c.ema50!);
      }
    }

    final padding = (maxPrice - minPrice) * 0.05;
    minPrice -= padding;
    maxPrice += padding;
    final priceRange = math.max(maxPrice - minPrice, 1e-9);

    double priceToY(double price) {
      return topMargin + drawableHeight - ((price - minPrice) / priceRange) * drawableHeight;
    }

    final gridPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = 1;

    const gridRows = 5;
    for (int i = 0; i <= gridRows; i++) {
      final y = topMargin + (drawableHeight / gridRows) * i;
      canvas.drawLine(Offset(0, y), Offset(chartWidth, y), gridPaint);
      final priceVal = maxPrice - (priceRange / gridRows) * i;
      _drawText(
        canvas,
        _formatPrice(priceVal),
        Offset(chartWidth + 6, y - 6),
        Colors.white54,
        10,
      );
    }

    _drawLevelLine(canvas, chartWidth, priceToY(stopLoss), Colors.redAccent, 'SL');
    _drawLevelLine(canvas, chartWidth, priceToY(entryPrice), Colors.white70, 'Entry');
    _drawLevelLine(canvas, chartWidth, priceToY(takeProfit1), const Color(0xFF00E676), 'TP1');
    if (takeProfit2 <= maxPrice) {
      _drawLevelLine(canvas, chartWidth, priceToY(takeProfit2), Colors.tealAccent, 'TP2');
    }

    final step = chartWidth / candles.length;
    final bodyWidth = math.max(step * 0.62, 2.0);
    final bullPaint = Paint()..color = const Color(0xFF00C853);
    final bearPaint = Paint()..color = const Color(0xFFFF5252);

    final ema20Path = Path();
    final ema50Path = Path();
    bool hasEma20 = false;
    bool hasEma50 = false;

    for (int i = 0; i < candles.length; i++) {
      final c = candles[i];
      final centerX = (i + 0.5) * step;
      final isBull = c.close >= c.open;
      final paint = isBull ? bullPaint : bearPaint;

      final highY = priceToY(c.high);
      final lowY = priceToY(c.low);
      final openY = priceToY(c.open);
      final closeY = priceToY(c.close);

      canvas.drawLine(
        Offset(centerX, highY),
        Offset(centerX, lowY),
        paint..strokeWidth = 1.2,
      );

      final top = math.min(openY, closeY);
      final height = math.max((openY - closeY).abs(), 1.5);
      canvas.drawRect(
        Rect.fromLTWH(centerX - bodyWidth / 2, top, bodyWidth, height),
        paint,
      );

      if (c.ema20 != null) {
        final y20 = priceToY(c.ema20!);
        if (!hasEma20) {
          ema20Path.moveTo(centerX, y20);
          hasEma20 = true;
        } else {
          ema20Path.lineTo(centerX, y20);
        }
      }
      if (c.ema50 != null) {
        final y50 = priceToY(c.ema50!);
        if (!hasEma50) {
          ema50Path.moveTo(centerX, y50);
          hasEma50 = true;
        } else {
          ema50Path.lineTo(centerX, y50);
        }
      }

      if (i % 18 == 0) {
        _drawText(
          canvas,
          c.time,
          Offset(math.max(0, centerX - 24), size.height - bottomAxisHeight + 4),
          Colors.white38,
          9.5,
        );
      }
    }

    if (hasEma20) {
      canvas.drawPath(
        ema20Path,
        Paint()
          ..color = const Color(0xFF29B6F6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    if (hasEma50) {
      canvas.drawPath(
        ema50Path,
        Paint()
          ..color = const Color(0xFFFFA726)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // رسم علامات الشراء (BUY) والبيع (SELL) والمصفّاة عند القمة (FILTERED)
    for (int i = 0; i < candles.length; i++) {
      final c = candles[i];
      if (c.signal == null) continue;
      final centerX = (i + 0.5) * step;

      if (c.signal == 'BUY') {
        final lowY = priceToY(c.low);
        _drawBuyMarker(canvas, centerX, lowY + 4, c.aiProb);
      } else if (c.signal!.startsWith('SELL')) {
        final highY = priceToY(c.high);
        _drawSellMarker(canvas, centerX, highY - 4, c.signal!);
      } else if (c.signal == 'FILTERED') {
        final highY = priceToY(c.high);
        _drawBadge(
          canvas,
          '✕ قمة',
          Offset(centerX, highY - 18),
          Colors.blueGrey.shade700,
          Colors.white,
        );
      }
    }

    if (hoveredIndex != null && hoveredIndex! >= 0 && hoveredIndex! < candles.length) {
      final hx = (hoveredIndex! + 0.5) * step;
      canvas.drawLine(
        Offset(hx, topMargin),
        Offset(hx, size.height - bottomAxisHeight),
        Paint()
          ..color = Colors.white24
          ..strokeWidth = 1,
      );
    }
  }

  void _drawBuyMarker(Canvas canvas, double x, double topY, double? aiProb) {
    const color = Color(0xFF00E676);
    final triangle = Path()
      ..moveTo(x, topY)
      ..lineTo(x - 5.5, topY + 8)
      ..lineTo(x + 5.5, topY + 8)
      ..close();
    canvas.drawPath(triangle, Paint()..color = color);

    final label = aiProb != null ? 'BUY ${aiProb.toStringAsFixed(0)}%' : 'BUY';
    _drawBadge(canvas, label, Offset(x, topY + 10), color, Colors.black);
  }

  void _drawSellMarker(Canvas canvas, double x, double bottomY, String signalType) {
    final isStopLoss = signalType == 'SELL_SL';
    final color = isStopLoss ? Colors.redAccent : Colors.orangeAccent;
    final label = signalType == 'SELL_TP'
        ? 'TP'
        : isStopLoss
            ? 'SL'
            : 'SELL';

    final triangle = Path()
      ..moveTo(x, bottomY)
      ..lineTo(x - 5.5, bottomY - 8)
      ..lineTo(x + 5.5, bottomY - 8)
      ..close();
    canvas.drawPath(triangle, Paint()..color = color);

    _drawBadge(canvas, label, Offset(x, bottomY - 23), color, Colors.black);
  }

  void _drawBadge(Canvas canvas, String text, Offset centerTop, Color bg, Color fg) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: fg, fontSize: 9.0, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        centerTop.dx - (tp.width / 2) - 4,
        centerTop.dy,
        tp.width + 8,
        tp.height + 2,
      ),
      const Radius.circular(4),
    );
    canvas.drawRRect(rect, Paint()..color = bg);
    tp.paint(canvas, Offset(centerTop.dx - (tp.width / 2), centerTop.dy + 1));
  }

  void _drawLevelLine(Canvas canvas, double width, double y, Color color, String tag) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    const dashWidth = 5.0;
    const dashSpace = 4.0;
    double startX = 0;
    while (startX < width) {
      canvas.drawLine(
        Offset(startX, y),
        Offset(math.min(startX + dashWidth, width), y),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
    _drawText(canvas, tag, Offset(width + 6, y - 6), color, 10);
  }

  void _drawText(Canvas canvas, String text, Offset offset, Color color, double fontSize) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  String _formatPrice(double value) {
    if (value >= 1000) return value.toStringAsFixed(1);
    if (value >= 1) return value.toStringAsFixed(3);
    return value.toStringAsFixed(5);
  }

  @override
  bool shouldRepaint(covariant _CandlestickPainter oldDelegate) {
    return oldDelegate.candles != candles || oldDelegate.hoveredIndex != hoveredIndex;
  }
}