import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/coin_report.dart';
import '../../quant_theme.dart';

class CandlestickAndHeatmapPainter extends CustomPainter {
  final List<CandlePoint> candles;
  final double entryPrice;
  final double stopLoss;
  final double takeProfit1;
  final double takeProfit2;
  final TradeAdvisoryData? advisory;
  final int? hoveredIndex;

  CandlestickAndHeatmapPainter({
    required this.candles,
    required this.entryPrice,
    required this.stopLoss,
    required this.takeProfit1,
    required this.takeProfit2,
    required this.advisory,
    required this.hoveredIndex,
  });

  Color _advisoryColor(String action) {
    if (action == 'BUY_NOW' || action == 'BUY_ZONE_READY') {
      return QuantTheme.emerald;
    }
    if (action.startsWith('WAIT_BUY')) {
      return QuantTheme.cyan;
    }
    if (action == 'SELL_NOW' || action == 'WAIT_SELL_TARGET') {
      return QuantTheme.crimson;
    }
    return QuantTheme.amber;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty) return;

    const double rightAxisWidth = 76.0;
    const double timeAxisHeight = 20.0;
    const double heatmapHeight = 26.0;
    const double sectionGap = 8.0;

    final double chartWidth = math.max(20.0, size.width - rightAxisWidth);
    final double candleAreaHeight = math.max(
      60.0,
      size.height - timeAxisHeight - heatmapHeight - (sectionGap * 2),
    );
    final double heatmapTop = candleAreaHeight + sectionGap;
    final double timeAxisTop = heatmapTop + heatmapHeight + 4.0;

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
    final advTarget = (advisory != null && advisory!.targetPrice > 0)
        ? advisory!.targetPrice
        : 0.0;

    for (final lvl in [
      entryPrice,
      stopLoss,
      takeProfit1,
      takeProfit2,
      advTarget,
    ]) {
      if (lvl > 0 &&
          (lvl - currentClose).abs() / math.max(currentClose, 1e-9) < 0.14) {
        minPrice = math.min(minPrice, lvl);
        maxPrice = math.max(maxPrice, lvl);
      }
    }

    if (!minPrice.isFinite || !maxPrice.isFinite || maxPrice <= minPrice) {
      minPrice = currentClose * 0.99;
      maxPrice = currentClose * 1.01;
    }

    final pad = (maxPrice - minPrice) * 0.09;
    minPrice -= pad;
    maxPrice += pad;
    final priceRange = maxPrice - minPrice;

    double priceToY(double price) {
      final ratio = (price - minPrice) / priceRange;
      return candleAreaHeight - (ratio * candleAreaHeight);
    }

    // 1. الشبكة الأفقية ومحور الأسعار الجانبي
    final gridPaint = Paint()
      ..color = QuantTheme.line.withValues(alpha: 0.55)
      ..strokeWidth = 0.8;

    const int gridRows = 5;
    for (int i = 0; i <= gridRows; i++) {
      final y = (candleAreaHeight / gridRows) * i;
      canvas.drawLine(Offset(0, y), Offset(chartWidth, y), gridPaint);

      final priceVal = maxPrice - (priceRange / gridRows) * i;
      _drawText(
        canvas,
        _formatAxisPrice(priceVal),
        Offset(chartWidth + 6, y - 6),
        color: QuantTheme.muted,
        fontSize: 10,
      );
    }

    // خط فاصل عمودي لمحور الأسعار
    canvas.drawLine(
      Offset(chartWidth, 0),
      Offset(chartWidth, candleAreaHeight),
      Paint()
        ..color = QuantTheme.line
        ..strokeWidth = 1.0,
    );

    // 2. مستويات الدخول ووقف الخسارة والأهداف
    _drawHorizontalLevel(
      canvas,
      chartWidth,
      candleAreaHeight,
      priceToY(entryPrice),
      entryPrice,
      'Entry',
      const Color(0xFF448AFF),
    );
    _drawHorizontalLevel(
      canvas,
      chartWidth,
      candleAreaHeight,
      priceToY(stopLoss),
      stopLoss,
      'SL',
      QuantTheme.crimson,
    );
    _drawHorizontalLevel(
      canvas,
      chartWidth,
      candleAreaHeight,
      priceToY(takeProfit1),
      takeProfit1,
      'TP1',
      QuantTheme.emerald,
    );
    _drawHorizontalLevel(
      canvas,
      chartWidth,
      candleAreaHeight,
      priceToY(takeProfit2),
      takeProfit2,
      'TP2',
      QuantTheme.cyan,
    );

    // 3. الشموع اليابانية ومنحنيات EMA 20 / EMA 50 والشارات
    final stepX = chartWidth / candles.length;
    final bodyWidth = math.max(2.4, stepX * 0.62);

    final ema20Path = Path();
    final ema50Path = Path();
    bool started20 = false;
    bool started50 = false;

    for (int i = 0; i < candles.length; i++) {
      final c = candles[i];
      final centerX = (i * stepX) + (stepX / 2.0);
      final isBull = c.close >= c.open;
      final candleColor = isBull ? QuantTheme.emerald : QuantTheme.crimson;

      final highY = priceToY(c.high);
      final lowY = priceToY(c.low);
      final openY = priceToY(c.open);
      final closeY = priceToY(c.close);

      final wickPaint = Paint()
        ..color = candleColor.withValues(alpha: 0.9)
        ..strokeWidth = 1.25;
      canvas.drawLine(Offset(centerX, highY), Offset(centerX, lowY), wickPaint);

      final topBody = math.min(openY, closeY);
      final bodyHeight = math.max(1.6, (openY - closeY).abs());
      final bodyRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          centerX - (bodyWidth / 2.0),
          topBody,
          bodyWidth,
          bodyHeight,
        ),
        const Radius.circular(1.2),
      );
      canvas.drawRRect(bodyRect, Paint()..color = candleColor);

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

      if (c.signal == 'BUY') {
        final pctLabel = '${(c.aiProb * 100).toStringAsFixed(0)}%';
        _drawSignalBadge(
          canvas,
          Offset(centerX, math.min(candleAreaHeight - 16, lowY + 12)),
          '▲ $pctLabel',
          QuantTheme.emerald,
          QuantTheme.background,
        );
      } else if (c.signal == 'BOTTOM') {
        _drawSignalBadge(
          canvas,
          Offset(centerX, math.min(candleAreaHeight - 16, lowY + 12)),
          '◆ قاع',
          QuantTheme.cyan,
          QuantTheme.background,
        );
      } else if (c.signal.startsWith('SELL')) {
        final label = c.signal == 'SELL_TP'
            ? '▼ TP'
            : (c.signal == 'SELL_SL' ? '▼ SL' : '▼ SELL');
        _drawSignalBadge(
          canvas,
          Offset(centerX, math.max(12, highY - 14)),
          label,
          QuantTheme.crimson,
          Colors.white,
        );
      } else if (c.signal == 'FILTERED') {
        _drawSignalBadge(
          canvas,
          Offset(centerX, math.max(12, highY - 14)),
          '✕ قمة',
          QuantTheme.amber,
          QuantTheme.background,
        );
      }
    }

    if (started20) {
      canvas.drawPath(
        ema20Path,
        Paint()
          ..color = const Color(0xFF29B6F6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    if (started50) {
      canvas.drawPath(
        ema50Path,
        Paint()
          ..color = const Color(0xFFFFA726)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    // شارة السعر اللحظي على محور الأسعار الجانبي
    final lastCloseY = priceToY(currentClose).clamp(8.0, candleAreaHeight - 8.0);
    final lastIsBull = candles.last.close >= candles.last.open;
    final livePriceColor = lastIsBull ? QuantTheme.emerald : QuantTheme.crimson;

    canvas.drawLine(
      Offset(0, lastCloseY),
      Offset(chartWidth, lastCloseY),
      Paint()
        ..color = livePriceColor.withValues(alpha: 0.35)
        ..strokeWidth = 1.0,
    );

    final livePillRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(chartWidth + 3, lastCloseY - 9, rightAxisWidth - 5, 18),
      const Radius.circular(4),
    );
    canvas.drawRRect(livePillRect, Paint()..color = livePriceColor);
    _drawText(
      canvas,
      _formatAxisPrice(currentClose),
      Offset(chartWidth + 6, lastCloseY - 6),
      color: liveIsDarkText(livePriceColor) ? QuantTheme.background : Colors.white,
      fontSize: 9.5,
      fontWeight: FontWeight.w800,
    );

    // 4. رسم مستوى وشارة النصيحة الدلالية المستمرة (★) على الشارت
    if (advisory != null && advisory!.targetPrice > 0) {
      final advY = priceToY(advisory!.targetPrice)
          .clamp(14.0, candleAreaHeight - 14.0);
      final advColor = _advisoryColor(advisory!.action);

      final advLinePaint = Paint()
        ..color = advColor.withValues(alpha: 0.92)
        ..strokeWidth = 1.6;
      const double dashW = 7.0;
      const double dashS = 4.0;
      double sx = 0;
      while (sx < chartWidth) {
        canvas.drawLine(
          Offset(sx, advY),
          Offset(math.min(sx + dashW, chartWidth), advY),
          advLinePaint,
        );
        sx += dashW + dashS;
      }

      final lastCenterX = ((candles.length - 1) * stepX) + (stepX / 2.0);
      canvas.drawCircle(
        Offset(lastCenterX, advY),
        7.0,
        Paint()..color = advColor.withValues(alpha: 0.28),
      );
      canvas.drawCircle(
        Offset(lastCenterX, advY),
        3.5,
        Paint()..color = advColor,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: advisory!.chartMarkerLabel,
          style: const TextStyle(
            color: QuantTheme.background,
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();

      final badgeW = tp.width + 14;
      final badgeH = tp.height + 6;
      final badgeLeft = math.max(8.0, lastCenterX - badgeW - 10.0);
      final badgeRect = Rect.fromLTWH(
        badgeLeft,
        advY - (badgeH / 2.0),
        badgeW,
        badgeH,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(badgeRect, const Radius.circular(6)),
        Paint()..color = advColor,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(badgeRect, const Radius.circular(6)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      tp.paint(canvas, Offset(badgeRect.left + 7, badgeRect.top + 3));
    }

    // 5. الخريطة الحرارية لثقة الذكاء الاصطناعي
    final heatmapBgRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, heatmapTop, chartWidth, heatmapHeight),
      const Radius.circular(5),
    );
    canvas.drawRRect(heatmapBgRect, Paint()..color = QuantTheme.surface);
    canvas.drawRRect(
      heatmapBgRect,
      Paint()
        ..color = QuantTheme.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    for (int i = 0; i < candles.length; i++) {
      final c = candles[i];
      final left = i * stepX;
      final cellWidth = math.max(1.5, stepX - 0.9);
      final prob = c.aiProb.clamp(0.0, 1.0);
      final heatColor = _aiConfidenceToHeatColor(prob, c.signal);

      final barHeight = math.max(4.0, (heatmapHeight - 3) * prob);
      final cellRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          left + 0.45,
          heatmapTop + (heatmapHeight - barHeight - 1.5),
          cellWidth,
          barHeight,
        ),
        const Radius.circular(1.5),
      );
      canvas.drawRRect(cellRect, Paint()..color = heatColor);
    }

    _drawText(
      canvas,
      'AI Heatmap',
      Offset(chartWidth + 6, heatmapTop + 6),
      color: QuantTheme.cyan,
      fontSize: 10,
      fontWeight: FontWeight.w700,
    );

    // 6. محور التوقيت السفلي
    final int labelStep = math.max(1, candles.length ~/ 6);
    for (int i = 0; i < candles.length; i += labelStep) {
      final centerX = (i * stepX) + (stepX / 2.0);
      _drawText(
        canvas,
        candles[i].time,
        Offset(math.max(0, centerX - 24), timeAxisTop),
        color: QuantTheme.muted,
        fontSize: 10,
      );
    }

    // 7. خط التتبع اللحظي Crosshair
    if (hoveredIndex != null &&
        hoveredIndex! >= 0 &&
        hoveredIndex! < candles.length) {
      final idx = hoveredIndex!;
      final hx = (idx * stepX) + (stepX / 2.0);
      final hy = priceToY(candles[idx].close).clamp(0.0, candleAreaHeight);

      final crossPaint = Paint()
        ..color = QuantTheme.cyan.withValues(alpha: 0.45)
        ..strokeWidth = 1.0;

      canvas.drawLine(
        Offset(hx, 0),
        Offset(hx, heatmapTop + heatmapHeight),
        crossPaint,
      );
      canvas.drawLine(Offset(0, hy), Offset(chartWidth, hy), crossPaint);
      canvas.drawCircle(
        Offset(hx, hy),
        3.5,
        Paint()..color = QuantTheme.cyan,
      );
    }
  }

  bool liveIsDarkText(Color c) => c == QuantTheme.emerald || c == QuantTheme.amber;

  Color _aiConfidenceToHeatColor(double prob, String signal) {
    if (signal == 'FILTERED') {
      return QuantTheme.amber.withValues(alpha: 0.9);
    }
    if (signal == 'BOTTOM') {
      return QuantTheme.cyan.withValues(alpha: 0.9);
    }
    if (prob >= 0.70) {
      return QuantTheme.emerald;
    }
    if (prob >= 0.58) {
      return const Color(0xFF69F0AE).withValues(alpha: 0.85);
    }
    if (prob >= 0.48) {
      return QuantTheme.amber.withValues(alpha: 0.8);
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
      ..color = color.withValues(alpha: 0.7)
      ..strokeWidth = 1.05;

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
      fontWeight: FontWeight.w700,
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
          fontWeight: FontWeight.w800,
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
    FontWeight fontWeight = FontWeight.normal,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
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
  bool shouldRepaint(covariant CandlestickAndHeatmapPainter oldDelegate) {
    return oldDelegate.candles != candles ||
        oldDelegate.hoveredIndex != hoveredIndex ||
        oldDelegate.entryPrice != entryPrice ||
        oldDelegate.stopLoss != stopLoss ||
        oldDelegate.takeProfit1 != takeProfit1 ||
        oldDelegate.advisory != advisory;
  }
}