import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/coin_report.dart';
import '../../quant_theme.dart';
import 'superchart_models.dart';
import 'superchart_painters.dart';

class SuperchartOverlayPainter extends CustomPainter {
  final List<ComputedCandle> visibleCandles;
  final int startIndex;
  final SuperchartConfig config;
  final double entryPrice;
  final double stopLoss;
  final double takeProfit1;
  final double takeProfit2;
  final TradeAdvisoryData? advisory;
  final List<ChartDrawing> drawings;
  final ChartDrawing? draftDrawing;
  final String? selectedDrawingId;

  const SuperchartOverlayPainter({
    required this.visibleCandles,
    required this.startIndex,
    required this.config,
    required this.entryPrice,
    required this.stopLoss,
    required this.takeProfit1,
    required this.takeProfit2,
    required this.advisory,
    required this.drawings,
    required this.draftDrawing,
    required this.selectedDrawingId,
  });

  static const List<double> _fibRatios = [
    0.0,
    0.236,
    0.382,
    0.5,
    0.618,
    0.786,
    1.0,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (visibleCandles.isEmpty) return;
    if (drawings.isEmpty && draftDrawing == null) return;

    final layout = SuperchartLayout.compute(
      size: size,
      visibleCandles: visibleCandles,
      startIndex: startIndex,
      config: config,
      entryPrice: entryPrice,
      stopLoss: stopLoss,
      takeProfit1: takeProfit1,
      takeProfit2: takeProfit2,
      advisory: advisory,
    );

    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(0, 0, layout.chartWidth, layout.priceAreaHeight),
    );

    for (final d in drawings) {
      _paintDrawing(
        canvas,
        layout,
        d,
        isSelected: d.id == selectedDrawingId,
        isDraft: false,
      );
    }

    if (draftDrawing != null) {
      _paintDrawing(
        canvas,
        layout,
        draftDrawing!,
        isSelected: true,
        isDraft: true,
      );
    }

    canvas.restore();
  }

  void _paintDrawing(
    Canvas canvas,
    SuperchartLayout layout,
    ChartDrawing drawing, {
    required bool isSelected,
    required bool isDraft,
  }) {
    final p1 = Offset(
      layout.globalIndexToX(drawing.start.candleIndex),
      layout.priceToY(drawing.start.price),
    );
    final endAnchor = drawing.end ?? drawing.start;
    final p2 = Offset(
      layout.globalIndexToX(endAnchor.candleIndex),
      layout.priceToY(endAnchor.price),
    );

    switch (drawing.tool) {
      case ChartDrawingTool.crosshair:
        break;
      case ChartDrawingTool.horizontalLine:
        _paintHorizontalRay(canvas, layout, p1, drawing.start.price, drawing.color);
        break;
      case ChartDrawingTool.trendline:
        _paintTrendline(canvas, p1, p2, drawing.start, endAnchor, drawing.color);
        break;
      case ChartDrawingTool.fibonacci:
        _paintFibonacci(
          canvas,
          layout,
          p1,
          p2,
          drawing.start.price,
          endAnchor.price,
          drawing.color,
        );
        break;
      case ChartDrawingTool.ruler:
        _paintRuler(canvas, p1, p2, drawing.start, endAnchor);
        break;
    }

    if (isSelected || isDraft) {
      _drawAnchorHandle(canvas, p1, drawing.color);
      if (drawing.tool != ChartDrawingTool.horizontalLine) {
        _drawAnchorHandle(canvas, p2, drawing.color);
      }
    }
  }

  void _paintHorizontalRay(
    Canvas canvas,
    SuperchartLayout layout,
    Offset p1,
    double price,
    Color color,
  ) {
    canvas.drawLine(
      Offset(0, p1.dy),
      Offset(layout.chartWidth, p1.dy),
      Paint()
        ..color = color.withValues(alpha: 0.9)
        ..strokeWidth = 1.5,
    );
    drawBadgePill(
      canvas,
      Offset(
        layout.chartWidth - 46,
        (p1.dy - 11).clamp(10.0, layout.priceAreaHeight - 10.0),
      ),
      'S/R ${formatSuperchartPrice(price)}',
      color,
      QuantTheme.background,
    );
  }

  void _paintTrendline(
    Canvas canvas,
    Offset p1,
    Offset p2,
    ChartAnchor a1,
    ChartAnchor a2,
    Color color,
  ) {
    canvas.drawLine(
      p1,
      p2,
      Paint()
        ..color = color.withValues(alpha: 0.25)
        ..strokeWidth = 5.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      p1,
      p2,
      Paint()
        ..color = color
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    if (a1.price > 0 && (p2 - p1).distance > 20) {
      final deltaPct = ((a2.price - a1.price) / a1.price) * 100.0;
      final mid = Offset((p1.dx + p2.dx) / 2.0, (p1.dy + p2.dy) / 2.0 - 12);
      drawBadgePill(
        canvas,
        mid,
        '${deltaPct >= 0 ? '+' : ''}${deltaPct.toStringAsFixed(2)}%',
        color,
        QuantTheme.background,
      );
    }
  }

  void _paintFibonacci(
    Canvas canvas,
    SuperchartLayout layout,
    Offset p1,
    Offset p2,
    double startPrice,
    double endPrice,
    Color color,
  ) {
    final leftX = math.min(p1.dx, p2.dx).clamp(0.0, layout.chartWidth);
    final rightX = math.max(
      math.max(p1.dx, p2.dx),
      leftX + 120.0,
    ).clamp(0.0, layout.chartWidth);

    final diff = endPrice - startPrice;
    for (int i = 0; i < _fibRatios.length; i++) {
      final ratio = _fibRatios[i];
      final levelPrice = endPrice - (diff * ratio);
      final y = layout.priceToY(levelPrice);
      final isGolden = ratio == 0.618 || ratio == 0.5;
      final lineColor = isGolden ? QuantTheme.amber : color;

      canvas.drawLine(
        Offset(leftX, y),
        Offset(rightX, y),
        Paint()
          ..color = lineColor.withValues(alpha: isGolden ? 0.9 : 0.65)
          ..strokeWidth = isGolden ? 1.4 : 1.0,
      );

      if (i > 0) {
        final prevPrice = endPrice - (diff * _fibRatios[i - 1]);
        final prevY = layout.priceToY(prevPrice);
        canvas.drawRect(
          Rect.fromLTRB(leftX, math.min(y, prevY), rightX, math.max(y, prevY)),
          Paint()..color = lineColor.withValues(alpha: 0.045),
        );
      }

      drawChartText(
        canvas,
        '${(ratio * 100).toStringAsFixed(1)}% (${formatSuperchartPrice(levelPrice)})',
        Offset(leftX + 4, y - 12),
        color: lineColor,
        fontSize: 9.0,
        fontWeight: isGolden ? FontWeight.w800 : FontWeight.w600,
      );
    }
  }

  void _paintRuler(
    Canvas canvas,
    Offset p1,
    Offset p2,
    ChartAnchor a1,
    ChartAnchor a2,
  ) {
    final deltaPrice = a2.price - a1.price;
    final deltaPct = a1.price > 0 ? (deltaPrice / a1.price) * 100.0 : 0.0;
    final bars = (a2.candleIndex - a1.candleIndex).abs();
    final isUp = deltaPrice >= 0;
    final accent = isUp ? QuantTheme.emerald : QuantTheme.crimson;

    final rect = Rect.fromPoints(p1, p2);
    canvas.drawRect(rect, Paint()..color = accent.withValues(alpha: 0.14));
    canvas.drawRect(
      rect,
      Paint()
        ..color = accent.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final label =
        '${isUp ? '+' : ''}${formatSuperchartPrice(deltaPrice)} (${isUp ? '+' : ''}${deltaPct.toStringAsFixed(2)}%) • $bars شمعة';
    drawBadgePill(
      canvas,
      Offset(rect.center.dx, (rect.top - 12).clamp(12.0, 260.0)),
      label,
      accent,
      QuantTheme.background,
    );
  }

  void _drawAnchorHandle(Canvas canvas, Offset center, Color color) {
    canvas.drawCircle(center, 5.5, Paint()..color = QuantTheme.background);
    canvas.drawCircle(
      center,
      4.0,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(covariant SuperchartOverlayPainter oldDelegate) => true;
}