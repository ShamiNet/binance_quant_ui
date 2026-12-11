import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../models/backtest_result.dart';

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
      return const SizedBox(
        height: 190,
        child: Center(
          child: Text('لا توجد نقاط كافية لرسم منحنى رأس المال', style: TextStyle(color: Colors.white54)),
        ),
      );
    }

    final isProfit = points.last.equity >= initialCapital;
    final lineColor = isProfit ? const Color(0xFF0ECB81) : const Color(0xFFF6465D);

    return Container(
      height: 215,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 19, 32, 49),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'منحنى نمو رأس المال (Equity Curve)',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
              ),
              Text(
                'البداية: ${initialCapital.toStringAsFixed(1)} → النهاية: ${points.last.equity.toStringAsFixed(2)} USDT',
                style: TextStyle(color: lineColor, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: CustomPaint(
              size: Size.infinite,
              painter: _EquityPainter(points: points, initialCapital: initialCapital, lineColor: lineColor),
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

  _EquityPainter({required this.points, required this.initialCapital, required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final values = points.map((p) => p.equity).toList()..add(initialCapital);
    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final span = math.max(1.0, maxVal - minVal);

    double yFor(double v) => size.height - ((v - minVal) / span) * (size.height - 16) - 8;

    final basePaint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    final baseY = yFor(initialCapital);
    canvas.drawLine(Offset(0, baseY), Offset(size.width, baseY), basePaint);

    final path = Path();
    final fillPath = Path();
    for (int i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final y = yFor(points[i].equity);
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
        colors: [lineColor.withValues(alpha: 0.28), lineColor.withValues(alpha: 0.02)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _EquityPainter oldDelegate) => true;
}