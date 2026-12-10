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
      return const Center(
        child: Text(
          'لا توجد بيانات شموع كافية للرسم البياني',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    final displayCandles = widget.candles.length > 90
        ? widget.candles.sublist(widget.candles.length - 90)
        : widget.candles;

    final activeCandle = (_hoveredIndex != null &&
            _hoveredIndex! >= 0 &&
            _hoveredIndex! < displayCandles.length)
        ? displayCandles[_hoveredIndex!]
        : displayCandles.last;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildTopLegendAndHoverBar(activeCandle),
        const SizedBox(height: 6),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return MouseRegion(
                onHover: (event) {
                  const double rightAxisWidth = 68.0;
                  final chartWidth =
                      math.max(10.0, constraints.maxWidth - rightAxisWidth);
                  final dx = event.localPosition.dx.clamp(0.0, chartWidth);
                  final step = chartWidth / displayCandles.length;
                  final idx =
                      (dx / step).floor().clamp(0, displayCandles.length - 1);
                  if (_hoveredIndex != idx) {
                    setState(() => _hoveredIndex = idx);
                  }
                },
                onExit: (_) {
                  if (_hoveredIndex != null) {
                    setState(() => _hoveredIndex = null);
                  }
                },
                child: CustomPaint(
                  size: Size(constraints.maxWidth, constraints.maxHeight),
                  painter: _CandlestickAndHeatmapPainter(
                    candles: displayCandles,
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
    );
  }

  Widget _buildTopLegendAndHoverBar(CandlePoint candle) {
    final aiPct = (candle.aiProb * 100.0).clamp(0.0, 100.0);
    final isBull = candle.close >= candle.open;
    final priceColor =
        isBull ? const Color(0xFF00E676) : const Color(0xFFFF5252);

    Color aiColor = Colors.lightBlueAccent;
    if (aiPct >= 62.0) {
      aiColor = const Color(0xFF00E676);
    } else if (aiPct >= 48.0) {
      aiColor = Colors.amberAccent;
    }

    return Wrap(
      spacing: 12,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          'الوقت: ${candle.time}',
          style: const TextStyle(color: Colors.white60, fontSize: 11),
        ),
        Text(
          'O: ${_fmt(candle.open)}  H: ${_fmt(candle.high)}  L: ${_fmt(candle.low)}  C: ${_fmt(candle.close)}',
          style: TextStyle(
            color: priceColor,
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),
        ),
        Text(
          'RSI: ${candle.rsi.toStringAsFixed(1)}',
          style: const TextStyle(color: Colors.cyanAccent, fontSize: 11),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: aiColor.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: aiColor.withValues(alpha: 0.6)),
          ),
          child: Text(
            'ثقة AI: ${aiPct.toStringAsFixed(1)}%',
            style: TextStyle(
              color: aiColor,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ),
        _legendDot('EMA 20', const Color(0xFF29B6F6)),
        _legendDot('EMA 50', const Color(0xFFFFA726)),
        _legendDot('خريطة AI الحرارية', const Color(0xFF00E676)),
      ],
    );
  }

  Widget _legendDot(String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(color: Colors.white54, fontSize: 10)),
      ],
    );
  }

  String _fmt(double p) {
    if (p >= 1000) return p.toStringAsFixed(2);
    if (p >= 1) return p.toStringAsFixed(4);
    if (p >= 0.01) return p.toStringAsFixed(5);
    return p.toStringAsFixed(7);
  }
}

class _CandlestickAndHeatmapPainter extends CustomPainter {
  final List<CandlePoint> candles;
  final double entryPrice;
  final double stopLoss;
  final double takeProfit1;
  final double takeProfit2;
  final int? hoveredIndex;

  _CandlestickAndHeatmapPainter({
    required this.candles,
    required this.entryPrice,
    required this.stopLoss,
    required this.takeProfit1,
    required this.takeProfit2,
    required this.hoveredIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty) return;

    const double rightAxisWidth = 68.0;
    const double timeAxisHeight = 20.0;
    const double heatmapHeight = 24.0;
    const double sectionGap = 8.0;

    final double chartWidth = math.max(20.0, size.width - rightAxisWidth);
    final double candleAreaHeight = math.max(
      60.0,
      size.height - timeAxisHeight - heatmapHeight - (sectionGap * 2),
    );
    final double heatmapTop = candleAreaHeight + sectionGap;
    final double timeAxisTop = heatmapTop + heatmapHeight + 4.0;

    // حساب النطاق السعري للشموع والمتوسطات والمستويات القريبة
    double minPrice = double.infinity;
    double maxPrice = -double.infinity;

    for (final c in candles) {
      if (c.low < minPrice) minPrice = c.low;
      if (c.high > maxPrice) maxPrice = c.high;
      if (c.ema20 > 0) {
        minPrice = math.min(minPrice, c.ema20);
        maxPrice = math.max(maxPrice, c.ema20);
      }
      if (c.ema50 > 0) {
        minPrice = math.min(minPrice, c.ema50);
        maxPrice = math.max(maxPrice, c.ema50);
      }
    }

    final currentClose = candles.last.close;
    for (final lvl in [entryPrice, stopLoss, takeProfit1, takeProfit2]) {
      if (lvl > 0 && (lvl - currentClose).abs() / math.max(currentClose, 1e-9) < 0.12) {
        minPrice = math.min(minPrice, lvl);
        maxPrice = math.max(maxPrice, lvl);
      }
    }

    if (!minPrice.isFinite || !maxPrice.isFinite || maxPrice <= minPrice) {
      minPrice = currentClose * 0.99;
      maxPrice = currentClose * 1.01;
    }

    final pad = (maxPrice - minPrice) * 0.08;
    minPrice -= pad;
    maxPrice += pad;
    final priceRange = maxPrice - minPrice;

    double priceToY(double price) {
      final ratio = (price - minPrice) / priceRange;
      return candleAreaHeight - (ratio * candleAreaHeight);
    }

    // 1. رسم الشبكة الأفقية ومحور الأسعار الجانبي
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 1.0;

    const int gridRows = 5;
    for (int i = 0; i <= gridRows; i++) {
      final y = (candleAreaHeight / gridRows) * i;
      canvas.drawLine(Offset(0, y), Offset(chartWidth, y), gridPaint);

      final priceVal = maxPrice - (priceRange / gridRows) * i;
      _drawText(
        canvas,
        _formatAxisPrice(priceVal),
        Offset(chartWidth + 6, y - 6),
        color: Colors.white54,
        fontSize: 10,
      );
    }

    // 2. رسم مستويات الدخول ووقف الخسارة والأهداف
    _drawHorizontalLevel(canvas, chartWidth, candleAreaHeight, priceToY(entryPrice), entryPrice, 'Entry', Colors.blueAccent);
    _drawHorizontalLevel(canvas, chartWidth, candleAreaHeight, priceToY(stopLoss), stopLoss, 'SL', Colors.redAccent);
    _drawHorizontalLevel(canvas, chartWidth, candleAreaHeight, priceToY(takeProfit1), takeProfit1, 'TP1', Colors.greenAccent);
    _drawHorizontalLevel(canvas, chartWidth, candleAreaHeight, priceToY(takeProfit2), takeProfit2, 'TP2', Colors.tealAccent);

    // 3. رسم الشموع اليابانية ومنحنيات EMA 20 / EMA 50
    final stepX = chartWidth / candles.length;
    final bodyWidth = math.max(2.2, stepX * 0.62);

    final ema20Path = Path();
    final ema50Path = Path();
    bool started20 = false;
    bool started50 = false;

    for (int i = 0; i < candles.length; i++) {
      final c = candles[i];
      final centerX = (i * stepX) + (stepX / 2.0);
      final isBull = c.close >= c.open;
      final candleColor =
          isBull ? const Color(0xFF00E676) : const Color(0xFFFF5252);

      final highY = priceToY(c.high);
      final lowY = priceToY(c.low);
      final openY = priceToY(c.open);
      final closeY = priceToY(c.close);

      final wickPaint = Paint()
        ..color = candleColor
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(centerX, highY), Offset(centerX, lowY), wickPaint);

      final topBody = math.min(openY, closeY);
      final bodyHeight = math.max(1.5, (openY - closeY).abs());
      final bodyRect = Rect.fromLTWH(
        centerX - (bodyWidth / 2.0),
        topBody,
        bodyWidth,
        bodyHeight,
      );
      canvas.drawRect(bodyRect, Paint()..color = candleColor);

      if (c.ema20 > 0) {
        final y20 = priceToY(c.ema20);
        if (!started20) {
          ema20Path.moveTo(centerX, y20);
          started20 = true;
        } else {
          ema20Path.lineTo(centerX, y20);
        }
      }

      if (c.ema50 > 0) {
        final y50 = priceToY(c.ema50);
        if (!started50) {
          ema50Path.moveTo(centerX, y50);
          started50 = true;
        } else {
          ema50Path.lineTo(centerX, y50);
        }
      }

      // شارات الإشارات (BUY / SELL / FILTERED)
      if (c.signal == 'BUY') {
        final pctLabel = '${(c.aiProb * 100).toStringAsFixed(0)}%';
        _drawSignalBadge(
          canvas,
          Offset(centerX, math.min(candleAreaHeight - 16, lowY + 12)),
          '▲ $pctLabel',
          const Color(0xFF00C853),
          Colors.black,
        );
      } else if (c.signal.startsWith('SELL')) {
        final label = c.signal == 'SELL_TP'
            ? '▼ TP'
            : (c.signal == 'SELL_SL' ? '▼ SL' : '▼ SELL');
        _drawSignalBadge(
          canvas,
          Offset(centerX, math.max(12, highY - 14)),
          label,
          const Color(0xFFFF5252),
          Colors.white,
        );
      } else if (c.signal == 'FILTERED') {
        _drawSignalBadge(
          canvas,
          Offset(centerX, math.max(12, highY - 14)),
          '✕ قمة',
          Colors.orangeAccent,
          Colors.black,
        );
      }
    }

    if (started20) {
      canvas.drawPath(
        ema20Path,
        Paint()
          ..color = const Color(0xFF29B6F6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    if (started50) {
      canvas.drawPath(
        ema50Path,
        Paint()
          ..color = const Color(0xFFFFA726)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // 4. المرحلة الرابعة: رسم الخريطة الحرارية لثقة الذكاء الاصطناعي (AI Confidence Heatmap)
    final heatmapBgRect = Rect.fromLTWH(0, heatmapTop, chartWidth, heatmapHeight);
    canvas.drawRRect(
      RRect.fromRectAndRadius(heatmapBgRect, const Radius.circular(4)),
      Paint()..color = const Color(0xFF0D111A),
    );

    for (int i = 0; i < candles.length; i++) {
      final c = candles[i];
      final left = i * stepX;
      final cellWidth = math.max(1.5, stepX - 0.8);
      final prob = c.aiProb.clamp(0.0, 1.0);
      final heatColor = _aiConfidenceToHeatColor(prob, c.signal);

      // ارتفاع العمود الحراري يتناسب طردياً مع ثقة الذكاء الاصطناعي
      final barHeight = math.max(4.0, heatmapHeight * prob);
      final cellRect = Rect.fromLTWH(
        left + 0.4,
        heatmapTop + (heatmapHeight - barHeight),
        cellWidth,
        barHeight,
      );
      canvas.drawRect(cellRect, Paint()..color = heatColor);
    }

    _drawText(
      canvas,
      'AI Heatmap',
      Offset(chartWidth + 6, heatmapTop + 5),
      color: Colors.cyanAccent,
      fontSize: 10,
    );

    // 5. رسم محور التوقيت السفلي
    final int labelStep = math.max(1, candles.length ~/ 6);
    for (int i = 0; i < candles.length; i += labelStep) {
      final centerX = (i * stepX) + (stepX / 2.0);
      _drawText(
        canvas,
        candles[i].time,
        Offset(math.max(0, centerX - 24), timeAxisTop),
        color: Colors.white54,
        fontSize: 10,
      );
    }

    // 6. رسم مؤشر تمرير الماوس (Crosshair)
    if (hoveredIndex != null &&
        hoveredIndex! >= 0 &&
        hoveredIndex! < candles.length) {
      final idx = hoveredIndex!;
      final hx = (idx * stepX) + (stepX / 2.0);
      final hy = priceToY(candles[idx].close).clamp(0.0, candleAreaHeight);

      final crossPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = 1.0;

      canvas.drawLine(
        Offset(hx, 0),
        Offset(hx, heatmapTop + heatmapHeight),
        crossPaint,
      );
      canvas.drawLine(Offset(0, hy), Offset(chartWidth, hy), crossPaint);
    }
  }

  Color _aiConfidenceToHeatColor(double prob, String signal) {
    if (signal == 'FILTERED') {
      return Colors.deepOrangeAccent.withValues(alpha: 0.9);
    }
    if (prob >= 0.70) {
      return const Color(0xFF00E676);
    }
    if (prob >= 0.58) {
      return const Color(0xFF69F0AE).withValues(alpha: 0.85);
    }
    if (prob >= 0.48) {
      return const Color(0xFFFFD54F).withValues(alpha: 0.8);
    }
    if (prob >= 0.38) {
      return const Color(0xFF4FC3F7).withValues(alpha: 0.65);
    }
    return const Color(0xFF3949AB).withValues(alpha: 0.55);
  }

  void _drawHorizontalLevel(
    Canvas canvas,
    double width,
    double maxHeight,
    double y,
    double price,
    String label,
    Color color,
  ) {
    if (price <= 0 || y < 0 || y > maxHeight) return;

    final paint = Paint()
      ..color = color.withValues(alpha: 0.65)
      ..strokeWidth = 1.0;

    const double dashWidth = 5.0;
    const double dashSpace = 4.0;
    double startX = 0;
    while (startX < width) {
      canvas.drawLine(
        Offset(startX, y),
        Offset(math.min(startX + dashWidth, width), y),
        paint,
      );
      startX += dashWidth + dashSpace;
    }

    _drawText(
      canvas,
      '$label ${_formatAxisPrice(price)}',
      Offset(width + 6, y - 6),
      color: color,
      fontSize: 9.5,
    );
  }

  void _drawSignalBadge(
    Canvas canvas,
    Offset center,
    String text,
    Color bgColor,
    Color textColor,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: textColor,
          fontSize: 9.5,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final rect = Rect.fromCenter(
      center: center,
      width: tp.width + 8,
      height: tp.height + 4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(4)),
      Paint()..color = bgColor,
    );
    tp.paint(canvas, Offset(rect.left + 4, rect.top + 2));
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset, {
    required Color color,
    double fontSize = 10,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: fontSize),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  String _formatAxisPrice(double p) {
    if (p >= 1000) return p.toStringAsFixed(1);
    if (p >= 1) return p.toStringAsFixed(3);
    if (p >= 0.01) return p.toStringAsFixed(5);
    return p.toStringAsFixed(6);
  }

  @override
  bool shouldRepaint(covariant _CandlestickAndHeatmapPainter oldDelegate) {
    return oldDelegate.candles != candles ||
        oldDelegate.hoveredIndex != hoveredIndex ||
        oldDelegate.entryPrice != entryPrice ||
        oldDelegate.stopLoss != stopLoss ||
        oldDelegate.takeProfit1 != takeProfit1;
  }
}