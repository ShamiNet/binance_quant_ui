import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../models/backtest_result.dart';
import '../../quant_theme.dart';

class EquityCurveChart extends StatelessWidget {
  final List<EquityPoint> points;
  final double initialCapital;

  const EquityCurveChart({
    super.key,
    required this.points,
    required this.initialCapital,
  });

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return Container(
        height: 190,
        decoration: QuantTheme.glassCardDecoration(radius: 14),
        child: const Center(
          child: Text(
            'لا توجد نقاط كافية لرسم منحنى رأس المال',
            style: TextStyle(color: QuantTheme.muted, fontSize: 13),
          ),
        ),
      );
    }

    final finalEquity = points.last.equity;
    final isProfit = finalEquity >= initialCapital;
    final lineColor = isProfit ? QuantTheme.emerald : QuantTheme.crimson;
    final deltaPct = initialCapital > 0
        ? ((finalEquity - initialCapital) / initialCapital) * 100.0
        : 0.0;

    return Container(
      height: 235,
      padding: const EdgeInsets.all(16),
      decoration: QuantTheme.glassCardDecoration(
        borderColor: lineColor.withValues(alpha: 0.35),
        radius: 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: lineColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.show_chart_rounded,
                      color: lineColor,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Text(
                    'منحنى نمو رأس المال (Equity Curve)',
                    style: TextStyle(
                      color: QuantTheme.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: QuantTheme.pillBadgeDecoration(
                  lineColor,
                  radius: 9,
                  fillAlpha: 0.13,
                ),
                child: Text(
                  'البداية: ${initialCapital.toStringAsFixed(1)} → النهاية: ${finalEquity.toStringAsFixed(2)} USDT (${deltaPct >= 0 ? '+' : ''}${deltaPct.toStringAsFixed(2)}%)',
                  style: QuantTheme.tabularNumberStyle(
                    color: lineColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: QuantTheme.background.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: QuantTheme.line),
              ),
              child: CustomPaint(
                size: Size.infinite,
                painter: _EquityPainter(
                  points: points,
                  initialCapital: initialCapital,
                  lineColor: lineColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EquityPainter extends CustomPainter {
  final List<EquityPoint> points;
  final double initialCapital;
  final Color lineColor;

  _EquityPainter({
    required this.points,
    required this.initialCapital,
    required this.lineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final values = points.map((p) => p.equity).toList()..add(initialCapital);
    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final span = math.max(1.0, maxVal - minVal);

    double yFor(double v) =>
        size.height - ((v - minVal) / span) * (size.height - 20) - 10;

    // شبكة أفقية خفيفة
    final gridPaint = Paint()
      ..color = QuantTheme.line.withValues(alpha: 0.45)
      ..strokeWidth = 0.8;
    for (int i = 1; i <= 3; i++) {
      final gy = (size.height / 4) * i;
      canvas.drawLine(Offset(0, gy), Offset(size.width, gy), gridPaint);
    }

    // خط رأس المال الابتدائي المنقّط
    final basePaint = Paint()
      ..color = QuantTheme.muted.withValues(alpha: 0.55)
      ..strokeWidth = 1.1;
    final baseY = yFor(initialCapital);
    double dashX = 0;
    while (dashX < size.width) {
      canvas.drawLine(
        Offset(dashX, baseY),
        Offset(math.min(dashX + 6, size.width), baseY),
        basePaint,
      );
      dashX += 10;
    }

    final path = Path();
    final fillPath = Path();
    Offset lastOffset = Offset.zero;

    for (int i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final y = yFor(points[i].equity);
      lastOffset = Offset(x, y);
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.30),
          lineColor.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, strokePaint);

    // نقطة النهاية المتوهجة
    canvas.drawCircle(
      lastOffset,
      6.0,
      Paint()..color = lineColor.withValues(alpha: 0.28),
    );
    canvas.drawCircle(lastOffset, 3.2, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(covariant _EquityPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.initialCapital != initialCapital ||
      oldDelegate.lineColor != lineColor;
}