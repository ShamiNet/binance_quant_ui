import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/coin_report.dart';
import '../../quant_theme.dart';
import 'superchart_models.dart';

class SuperchartLayout {
  static const double rightAxisWidth = 82.0;
  static const double timeAxisHeight = 20.0;
  static const double paneGap = 6.0;

  final Size size;
  final int startIndex;
  final int visibleCount;
  final double minPrice;
  final double maxPrice;
  final double chartWidth;
  final double priceAreaHeight;
  final Rect? volumeRect;
  final Rect? rsiRect;
  final Rect? heatmapRect;
  final double timeAxisTop;

  const SuperchartLayout({
    required this.size,
    required this.startIndex,
    required this.visibleCount,
    required this.minPrice,
    required this.maxPrice,
    required this.chartWidth,
    required this.priceAreaHeight,
    required this.volumeRect,
    required this.rsiRect,
    required this.heatmapRect,
    required this.timeAxisTop,
  });

  factory SuperchartLayout.compute({
    required Size size,
    required List<ComputedCandle> visibleCandles,
    required int startIndex,
    required SuperchartConfig config,
    required double entryPrice,
    required double stopLoss,
    required double takeProfit1,
    required double takeProfit2,
    required TradeAdvisoryData? advisory,
  }) {
    final chartWidth = math.max(40.0, size.width - rightAxisWidth);

    final activePanes =
        (config.showVolumePane ? 1 : 0) +
        (config.showRsiPane ? 1 : 0) +
        (config.showAiHeatmap ? 1 : 0);

    final usableHeight = math.max(90.0, size.height - timeAxisHeight - 4.0);
    final singlePaneHeight = activePanes == 0
        ? 0.0
        : (usableHeight *
                  (activePanes == 1
                      ? 0.16
                      : activePanes == 2
                      ? 0.14
                      : 0.12))
              .clamp(30.0, 56.0);

    final totalPaneSpace = activePanes * (singlePaneHeight + paneGap);
    final priceAreaHeight = math.max(70.0, usableHeight - totalPaneSpace);

    double cursorY = priceAreaHeight;
    Rect? volumeRect;
    Rect? rsiRect;
    Rect? heatmapRect;

    if (config.showVolumePane) {
      cursorY += paneGap;
      volumeRect = Rect.fromLTWH(0, cursorY, chartWidth, singlePaneHeight);
      cursorY += singlePaneHeight;
    }
    if (config.showRsiPane) {
      cursorY += paneGap;
      rsiRect = Rect.fromLTWH(0, cursorY, chartWidth, singlePaneHeight);
      cursorY += singlePaneHeight;
    }
    if (config.showAiHeatmap) {
      cursorY += paneGap;
      heatmapRect = Rect.fromLTWH(0, cursorY, chartWidth, singlePaneHeight);
      cursorY += singlePaneHeight;
    }

    final timeAxisTop = cursorY + 3.0;

    double minP = double.infinity;
    double maxP = -double.infinity;

    for (final c in visibleCandles) {
      final low = c.displayLow(config.candleStyle);
      final high = c.displayHigh(config.candleStyle);
      if (low < minP) minP = low;
      if (high > maxP) maxP = high;

      if (config.showEma) {
        if (c.raw.ema20 > 0) {
          minP = math.min(minP, c.raw.ema20);
          maxP = math.max(maxP, c.raw.ema20);
        }
        if (c.raw.ema50 > 0) {
          minP = math.min(minP, c.raw.ema50);
          maxP = math.max(maxP, c.raw.ema50);
        }
      }

      if (config.showBollinger) {
        if (c.bbLower != null && c.bbLower! > 0) {
          minP = math.min(minP, c.bbLower!);
        }
        if (c.bbUpper != null && c.bbUpper! > 0) {
          maxP = math.max(maxP, c.bbUpper!);
        }
      }
    }

    final currentClose = visibleCandles.isNotEmpty
        ? visibleCandles.last.raw.close
        : 1.0;
    final advTarget = (advisory != null && advisory.targetPrice > 0)
        ? advisory.targetPrice
        : 0.0;

    for (final lvl in [
      entryPrice,
      stopLoss,
      takeProfit1,
      takeProfit2,
      advTarget,
    ]) {
      if (lvl > 0 &&
          (lvl - currentClose).abs() / math.max(currentClose, 1e-9) < 0.15) {
        minP = math.min(minP, lvl);
        maxP = math.max(maxP, lvl);
      }
    }

    if (!minP.isFinite || !maxP.isFinite || maxP <= minP) {
      minP = currentClose * 0.99;
      maxP = currentClose * 1.01;
    }

    final pad = (maxP - minP) * 0.085;
    minP -= pad;
    maxP += pad;

    return SuperchartLayout(
      size: size,
      startIndex: startIndex,
      visibleCount: math.max(1, visibleCandles.length),
      minPrice: minP,
      maxPrice: maxP,
      chartWidth: chartWidth,
      priceAreaHeight: priceAreaHeight,
      volumeRect: volumeRect,
      rsiRect: rsiRect,
      heatmapRect: heatmapRect,
      timeAxisTop: timeAxisTop,
    );
  }

  double get stepX => chartWidth / visibleCount;

  double priceToY(double price) {
    final span = math.max(1e-12, maxPrice - minPrice);
    final ratio = (price - minPrice) / span;
    return priceAreaHeight - (ratio * priceAreaHeight);
  }

  double yToPrice(double y) {
    final clampedY = y.clamp(0.0, priceAreaHeight);
    final ratio = 1.0 - (clampedY / math.max(1.0, priceAreaHeight));
    return minPrice + ratio * (maxPrice - minPrice);
  }

  double globalIndexToX(int globalIndex) {
    final localIdx = globalIndex - startIndex;
    return (localIdx * stepX) + (stepX / 2.0);
  }

  int localXToVisibleIndex(double dx) {
    final clamped = dx.clamp(0.0, math.max(0.0, chartWidth - 0.01));
    return (clamped / stepX).floor().clamp(0, visibleCount - 1);
  }
}

class _AxisTag {
  final double desiredY;
  double resolvedY;
  final String text;
  final Color bgColor;
  final Color textColor;
  final int priority;

  _AxisTag({
    required this.desiredY,
    required this.text,
    required this.bgColor,
    required this.textColor,
    required this.priority,
  }) : resolvedY = desiredY;
}

class SuperchartMainPainter extends CustomPainter {
  final List<ComputedCandle> visibleCandles;
  final int startIndex;
  final SuperchartConfig config;
  final VolumeProfileData volumeProfile;
  final List<ChartUserTradeMarker> userTrades;
  final double entryPrice;
  final double stopLoss;
  final double takeProfit1;
  final double takeProfit2;
  final TradeAdvisoryData? advisory;
  final int? hoveredVisibleIndex;
  final double? cursorY;

  const SuperchartMainPainter({
    required this.visibleCandles,
    required this.startIndex,
    required this.config,
    required this.volumeProfile,
    this.userTrades = const [],
    required this.entryPrice,
    required this.stopLoss,
    required this.takeProfit1,
    required this.takeProfit2,
    required this.advisory,
    required this.hoveredVisibleIndex,
    required this.cursorY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (visibleCandles.isEmpty) return;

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

    final axisTags = <_AxisTag>[];

    // 1. الشبكة الخلفية ومحور الأسعار الأيمن
    _paintGridAndAxis(canvas, layout);

    // 2. مناطق الصفقة المظللة (Trade Risk / Reward Zones)
    if (config.showTradeZones) {
      _paintTradeZones(canvas, layout);
    }

    // 3. بروفايل السيولة المرئي (Volume Profile VAH / POC / VAL)
    if (config.showVolumeProfile && !volumeProfile.isEmpty) {
      _paintVolumeProfile(canvas, layout, axisTags);
    }

    // 4. حزم بولينجر (Bollinger Bands 20, 2)
    if (config.showBollinger) {
      _paintBollingerBands(canvas, layout);
    }

    // 5. مستويات الدخول ووقف الخسارة والأهداف
    _paintTradeLevels(canvas, layout, axisTags);

    // 6. رسم السعر (شموع يابانية / مفرغة / Heikin-Ashi / خطي) + EMA 20 / 50
    _paintPriceSeriesAndEmas(canvas, layout);

    // 7. شارات الإشارات والقمم والقيعان
    if (config.showSignals) {
      _paintSignalMarkers(canvas, layout);
    }

    // 8. رموز صفقات الشراء والبيع المنفّذة على الشموع
    if (config.showMyTrades && userTrades.isNotEmpty) {
      _paintUserTradeMarkers(canvas, layout);
    }

    // 9. خط وشارة النصيحة الدلالية المستمرة (★)
    if (advisory != null && advisory!.targetPrice > 0) {
      _paintAdvisoryLevel(canvas, layout, axisTags);
    }

    // 10. شارة السعر اللحظي
    final currentClose = visibleCandles.last.raw.close;
    final lastBull =
        visibleCandles.last.raw.close >= visibleCandles.last.raw.open;
    final liveColor = lastBull ? QuantTheme.emerald : QuantTheme.crimson;
    final liveY = layout
        .priceToY(currentClose)
        .clamp(9.0, layout.priceAreaHeight - 9.0);

    canvas.drawLine(
      Offset(0, liveY),
      Offset(layout.chartWidth, liveY),
      Paint()
        ..color = liveColor.withValues(alpha: 0.4)
        ..strokeWidth = 1.0,
    );
    axisTags.add(
      _AxisTag(
        desiredY: liveY,
        text: formatSuperchartPrice(currentClose),
        bgColor: liveColor,
        textColor: liveBullDarkText(liveColor)
            ? QuantTheme.background
            : Colors.white,
        priority: 10,
      ),
    );

    // 11. الألواح السفلية (Volume / RSI / AI Heatmap)
    if (layout.volumeRect != null) {
      _paintVolumePane(canvas, layout, layout.volumeRect!);
    }
    if (layout.rsiRect != null) {
      _paintRsiPane(canvas, layout, layout.rsiRect!);
    }
    if (layout.heatmapRect != null) {
      _paintHeatmapPane(canvas, layout, layout.heatmapRect!);
    }

    // 12. محور التوقيت السفلي
    _paintTimeAxis(canvas, layout);

    // 13. خط التتبع المغناطيسي Crosshair
    if (hoveredVisibleIndex != null &&
        hoveredVisibleIndex! >= 0 &&
        hoveredVisibleIndex! < visibleCandles.length) {
      _paintCrosshair(canvas, layout, hoveredVisibleIndex!, axisTags);
    }

    // 14. رسم جميع بطاقات الأسعار على المحور الأيمن بدون أي تداخل
    _paintResolvedAxisTags(canvas, layout, axisTags);
  }

  void _paintUserTradeMarkers(Canvas canvas, SuperchartLayout layout) {
    final endIndex = startIndex + visibleCandles.length;
    final Map<int, int> perCandleStack = {};

    for (final t in userTrades) {
      if (t.candleIndex < startIndex || t.candleIndex >= endIndex) continue;

      final localIdx = t.candleIndex - startIndex;
      final candle = visibleCandles[localIdx].raw;
      final cx = (localIdx * layout.stepX) + (layout.stepX / 2.0);
      final execY = layout
          .priceToY(t.price)
          .clamp(6.0, layout.priceAreaHeight - 6.0);
      final stackIdx = perCandleStack[t.candleIndex] ?? 0;
      perCandleStack[t.candleIndex] = stackIdx + 1;

      final isBuy = t.isBuy;
      final accent = isBuy ? QuantTheme.amber : QuantTheme.violet;
      final textColor = isBuy ? QuantTheme.background : Colors.white;

      // تحديد موقع الشارة أسفل الشمعة للشراء وأعلاها للبيع (مع إزاحة تحت/فوق شارات AI)
      final hasAiBottom = candle.signal == 'BUY' || candle.signal == 'BOTTOM';
      final hasAiTop =
          candle.signal.startsWith('SELL') || candle.signal == 'FILTERED';

      final double badgeCenterY;
      if (isBuy) {
        final baseY = layout.priceToY(candle.low) + (hasAiBottom ? 28.0 : 16.0);
        badgeCenterY = (baseY + stackIdx * 18.0).clamp(
          16.0,
          layout.priceAreaHeight - 10.0,
        );
      } else {
        final baseY = layout.priceToY(candle.high) - (hasAiTop ? 28.0 : 16.0);
        badgeCenterY = (baseY - stackIdx * 18.0).clamp(
          10.0,
          layout.priceAreaHeight - 16.0,
        );
      }

      // خط عمودي يربط سعر التنفيذ الفعلي داخل الشمعة بالشارة
      canvas.drawLine(
        Offset(cx, execY),
        Offset(cx, badgeCenterY),
        Paint()
          ..color = accent.withValues(alpha: 0.78)
          ..strokeWidth = 1.4,
      );

      // دبوس دائري متوهج عند السعر الدقيق للتنفيذ على الشمعة
      canvas.drawCircle(
        Offset(cx, execY),
        7.5,
        Paint()..color = accent.withValues(alpha: 0.26),
      );
      canvas.drawCircle(Offset(cx, execY), 4.2, Paint()..color = accent);
      canvas.drawCircle(
        Offset(cx, execY),
        4.2,
        Paint()
          ..color = QuantTheme.background
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );

      // شارة التنفيذ الواضحة
      final label = isBuy
          ? '★ شراء منفذ ${formatSuperchartPrice(t.price)}'
          : '★ بيعي ${formatSuperchartPrice(t.price)}';

      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: textColor,
            fontSize: 9.2,
            fontWeight: FontWeight.w900,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();

      final badgeW = tp.width + 10;
      final badgeH = tp.height + 5;
      final clampedCx = cx.clamp(
        (badgeW / 2.0) + 4.0,
        layout.chartWidth - (badgeW / 2.0) - 4.0,
      );
      final rect = Rect.fromCenter(
        center: Offset(clampedCx, badgeCenterY),
        width: badgeW,
        height: badgeH,
      );
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(5));

      canvas.drawRRect(rrect, Paint()..color = accent);
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      tp.paint(canvas, Offset(rect.left + 5, rect.top + 2.5));
    }
  }

  void _paintGridAndAxis(Canvas canvas, SuperchartLayout layout) {
    final gridPaint = Paint()
      ..color = QuantTheme.line.withValues(alpha: 0.45)
      ..strokeWidth = 0.75;

    const rows = 6;
    final span = layout.maxPrice - layout.minPrice;
    for (int i = 0; i <= rows; i++) {
      final y = (layout.priceAreaHeight / rows) * i;
      canvas.drawLine(Offset(0, y), Offset(layout.chartWidth, y), gridPaint);

      final priceVal = layout.maxPrice - (span / rows) * i;
      drawChartText(
        canvas,
        formatSuperchartPrice(priceVal),
        Offset(
          layout.chartWidth + 6,
          (y - 6).clamp(2.0, layout.priceAreaHeight - 13.0),
        ),
        color: QuantTheme.muted,
        fontSize: 9.5,
      );
    }

    final vStep = math.max(1, visibleCandles.length ~/ 6);
    for (int i = vStep; i < visibleCandles.length; i += vStep) {
      final x = (i * layout.stepX) + (layout.stepX / 2.0);
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, layout.timeAxisTop - 3),
        gridPaint,
      );
    }

    canvas.drawLine(
      Offset(layout.chartWidth, 0),
      Offset(layout.chartWidth, layout.timeAxisTop - 2),
      Paint()
        ..color = QuantTheme.line
        ..strokeWidth = 1.0,
    );
  }

  void _paintTradeZones(Canvas canvas, SuperchartLayout layout) {
    if (entryPrice <= 0) return;
    final entryY = layout
        .priceToY(entryPrice)
        .clamp(0.0, layout.priceAreaHeight);

    if (takeProfit1 > entryPrice) {
      final tp1Y = layout
          .priceToY(takeProfit1)
          .clamp(0.0, layout.priceAreaHeight);
      final top = math.min(entryY, tp1Y);
      final h = (entryY - tp1Y).abs();
      if (h > 1.0) {
        canvas.drawRect(
          Rect.fromLTWH(0, top, layout.chartWidth, h),
          Paint()..color = QuantTheme.emerald.withValues(alpha: 0.045),
        );
      }
    }

    if (stopLoss > 0 && stopLoss < entryPrice) {
      final slY = layout.priceToY(stopLoss).clamp(0.0, layout.priceAreaHeight);
      final top = math.min(entryY, slY);
      final h = (slY - entryY).abs();
      if (h > 1.0) {
        canvas.drawRect(
          Rect.fromLTWH(0, top, layout.chartWidth, h),
          Paint()..color = QuantTheme.crimson.withValues(alpha: 0.05),
        );
      }
    }
  }

  void _paintVolumeProfile(
    Canvas canvas,
    SuperchartLayout layout,
    List<_AxisTag> axisTags,
  ) {
    final maxBarWidth = layout.chartWidth * 0.22;

    final vahY = layout
        .priceToY(volumeProfile.vahPrice)
        .clamp(0.0, layout.priceAreaHeight);
    final valY = layout
        .priceToY(volumeProfile.valPrice)
        .clamp(0.0, layout.priceAreaHeight);
    if ((valY - vahY).abs() > 2.0) {
      canvas.drawRect(
        Rect.fromLTWH(
          0,
          math.min(vahY, valY),
          layout.chartWidth,
          (valY - vahY).abs(),
        ),
        Paint()..color = QuantTheme.cyan.withValues(alpha: 0.035),
      );
    }

    for (final b in volumeProfile.buckets) {
      final yTop = layout
          .priceToY(b.priceHigh)
          .clamp(0.0, layout.priceAreaHeight);
      final yBot = layout
          .priceToY(b.priceLow)
          .clamp(0.0, layout.priceAreaHeight);
      final barH = math.max(1.5, (yBot - yTop).abs() - 1.0);

      final totalRatio = (b.totalVolume / volumeProfile.maxBucketVolume).clamp(
        0.0,
        1.0,
      );
      final totalW = totalRatio * maxBarWidth;
      if (totalW < 1.0) continue;

      final buyShare = b.totalVolume > 0 ? (b.buyVolume / b.totalVolume) : 0.5;
      final buyW = totalW * buyShare;
      final sellW = totalW - buyW;
      final isPoc = (b.priceMid - volumeProfile.pocPrice).abs() < 1e-9;

      canvas.drawRect(
        Rect.fromLTWH(layout.chartWidth - totalW, yTop + 0.5, buyW, barH),
        Paint()
          ..color = (isPoc ? QuantTheme.amber : QuantTheme.emerald).withValues(
            alpha: isPoc ? 0.36 : 0.16,
          ),
      );
      canvas.drawRect(
        Rect.fromLTWH(layout.chartWidth - sellW, yTop + 0.5, sellW, barH),
        Paint()
          ..color = (isPoc ? QuantTheme.amber : QuantTheme.crimson).withValues(
            alpha: isPoc ? 0.36 : 0.16,
          ),
      );
    }

    final pocY = layout.priceToY(volumeProfile.pocPrice);
    if (pocY >= 0 && pocY <= layout.priceAreaHeight) {
      drawDashedHorizontal(
        canvas,
        0,
        layout.chartWidth,
        pocY,
        QuantTheme.amber.withValues(alpha: 0.65),
        dashW: 4.0,
        dashS: 3.0,
        strokeWidth: 1.0,
      );
      axisTags.add(
        _AxisTag(
          desiredY: pocY,
          text: 'POC ${formatSuperchartPrice(volumeProfile.pocPrice)}',
          bgColor: QuantTheme.amber.withValues(alpha: 0.22),
          textColor: QuantTheme.amber,
          priority: 3,
        ),
      );
    }
  }

  void _paintBollingerBands(Canvas canvas, SuperchartLayout layout) {
    final upperPath = Path();
    final lowerPath = Path();
    final upperPoints = <Offset>[];
    final lowerPoints = <Offset>[];

    for (int i = 0; i < visibleCandles.length; i++) {
      final c = visibleCandles[i];
      if (c.bbUpper == null || c.bbLower == null) continue;
      final cx = (i * layout.stepX) + (layout.stepX / 2.0);
      final uy = layout.priceToY(c.bbUpper!).clamp(0.0, layout.priceAreaHeight);
      final ly = layout.priceToY(c.bbLower!).clamp(0.0, layout.priceAreaHeight);

      if (upperPoints.isEmpty) {
        upperPath.moveTo(cx, uy);
        lowerPath.moveTo(cx, ly);
      } else {
        upperPath.lineTo(cx, uy);
        lowerPath.lineTo(cx, ly);
      }
      upperPoints.add(Offset(cx, uy));
      lowerPoints.add(Offset(cx, ly));
    }

    if (upperPoints.length < 2) return;

    final bandFill = Path()..moveTo(upperPoints.first.dx, upperPoints.first.dy);
    for (final p in upperPoints.skip(1)) {
      bandFill.lineTo(p.dx, p.dy);
    }
    for (final p in lowerPoints.reversed) {
      bandFill.lineTo(p.dx, p.dy);
    }
    bandFill.close();

    canvas.drawPath(
      bandFill,
      Paint()..color = QuantTheme.violet.withValues(alpha: 0.06),
    );

    final bbPaint = Paint()
      ..color = QuantTheme.violet.withValues(alpha: 0.52)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.05;
    canvas.drawPath(upperPath, bbPaint);
    canvas.drawPath(lowerPath, bbPaint);
  }

  void _paintTradeLevels(
    Canvas canvas,
    SuperchartLayout layout,
    List<_AxisTag> axisTags,
  ) {
    void addLevel(double price, String label, Color color, int priority) {
      if (price <= 0) return;
      final y = layout.priceToY(price);
      if (y < 0 || y > layout.priceAreaHeight) return;

      drawDashedHorizontal(
        canvas,
        0,
        layout.chartWidth,
        y,
        color.withValues(alpha: 0.72),
        dashW: 5.0,
        dashS: 4.0,
        strokeWidth: 1.05,
      );
      axisTags.add(
        _AxisTag(
          desiredY: y,
          text: '$label ${formatSuperchartPrice(price)}',
          bgColor: color.withValues(alpha: 0.2),
          textColor: color,
          priority: priority,
        ),
      );
    }

    addLevel(entryPrice, 'Entry', const Color(0xFF448AFF), 6);
    addLevel(stopLoss, 'SL', QuantTheme.crimson, 8);
    addLevel(takeProfit1, 'TP1', QuantTheme.emerald, 7);
    addLevel(takeProfit2, 'TP2', QuantTheme.cyan, 5);
  }

  void _paintPriceSeriesAndEmas(Canvas canvas, SuperchartLayout layout) {
    final style = config.candleStyle;
    final bodyWidth = math.max(2.2, layout.stepX * 0.62);

    final linePath = Path();
    final areaPath = Path();
    final ema20Path = Path();
    final ema50Path = Path();
    bool startedLine = false;
    bool started20 = false;
    bool started50 = false;

    for (int i = 0; i < visibleCandles.length; i++) {
      final c = visibleCandles[i];
      final cx = (i * layout.stepX) + (layout.stepX / 2.0);
      final open = c.displayOpen(style);
      final high = c.displayHigh(style);
      final low = c.displayLow(style);
      final close = c.displayClose(style);

      final isBull = close >= open;
      final color = isBull ? QuantTheme.emerald : QuantTheme.crimson;

      final highY = layout.priceToY(high);
      final lowY = layout.priceToY(low);
      final openY = layout.priceToY(open);
      final closeY = layout.priceToY(close);

      if (style == ChartCandleStyle.line) {
        if (!startedLine) {
          linePath.moveTo(cx, closeY);
          areaPath.moveTo(cx, layout.priceAreaHeight);
          areaPath.lineTo(cx, closeY);
          startedLine = true;
        } else {
          linePath.lineTo(cx, closeY);
          areaPath.lineTo(cx, closeY);
        }
        if (i == visibleCandles.length - 1) {
          areaPath.lineTo(cx, layout.priceAreaHeight);
          areaPath.close();
        }
      } else {
        canvas.drawLine(
          Offset(cx, highY),
          Offset(cx, lowY),
          Paint()
            ..color = color.withValues(alpha: 0.9)
            ..strokeWidth = 1.2,
        );

        final topBody = math.min(openY, closeY);
        final bodyH = math.max(1.6, (openY - closeY).abs());
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - (bodyWidth / 2.0), topBody, bodyWidth, bodyH),
          const Radius.circular(1.2),
        );

        if (style == ChartCandleStyle.hollow && isBull) {
          canvas.drawRRect(rect, Paint()..color = QuantTheme.background);
          canvas.drawRRect(
            rect,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.25,
          );
        } else {
          canvas.drawRRect(rect, Paint()..color = color);
        }
      }

      if (config.showEma) {
        if (c.raw.ema20 > 0) {
          final y20 = layout.priceToY(c.raw.ema20);
          if (!started20) {
            ema20Path.moveTo(cx, y20);
            started20 = true;
          } else {
            ema20Path.lineTo(cx, y20);
          }
        }
        if (c.raw.ema50 > 0) {
          final y50 = layout.priceToY(c.raw.ema50);
          if (!started50) {
            ema50Path.moveTo(cx, y50);
            started50 = true;
          } else {
            ema50Path.lineTo(cx, y50);
          }
        }
      }
    }

    if (style == ChartCandleStyle.line && startedLine) {
      canvas.drawPath(
        areaPath,
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  QuantTheme.cyan.withValues(alpha: 0.28),
                  QuantTheme.cyan.withValues(alpha: 0.01),
                ],
              ).createShader(
                Rect.fromLTWH(0, 0, layout.chartWidth, layout.priceAreaHeight),
              ),
      );
      canvas.drawPath(
        linePath,
        Paint()
          ..color = QuantTheme.cyan
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    if (config.showEma && started20) {
      canvas.drawPath(
        ema20Path,
        Paint()
          ..color = const Color(0xFF29B6F6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.55,
      );
    }
    if (config.showEma && started50) {
      canvas.drawPath(
        ema50Path,
        Paint()
          ..color = const Color(0xFFFFA726)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.55,
      );
    }
  }

  void _paintSignalMarkers(Canvas canvas, SuperchartLayout layout) {
    double lastBottomBadgeX = -999;
    double lastTopBadgeX = -999;

    for (int i = 0; i < visibleCandles.length; i++) {
      final c = visibleCandles[i].raw;
      if (c.signal == 'HOLD') continue;

      final cx = (i * layout.stepX) + (layout.stepX / 2.0);
      final lowY = layout.priceToY(c.low);
      final highY = layout.priceToY(c.high);

      if (c.signal == 'BUY' || c.signal == 'BOTTOM') {
        final isBuy = c.signal == 'BUY';
        final label = isBuy ? '▲ توصية شراء' : '◆ قاع محتمل';
        final bg = isBuy ? QuantTheme.emerald : QuantTheme.cyan;
        final offsetBump = (cx - lastBottomBadgeX).abs() < 34 ? 14.0 : 0.0;
        lastBottomBadgeX = cx;

        drawBadgePill(
          canvas,
          Offset(
            cx,
            (lowY + 12 + offsetBump).clamp(12.0, layout.priceAreaHeight - 10.0),
          ),
          label,
          bg,
          QuantTheme.background,
        );
      } else if (c.signal.startsWith('SELL') || c.signal == 'FILTERED') {
        final isFiltered = c.signal == 'FILTERED';
        final label = isFiltered
            ? '✕ قمة'
            : (c.signal == 'SELL_TP'
                  ? '▼ TP'
                  : (c.signal == 'SELL_SL' ? '▼ SL' : '▼ SELL'));
        final bg = isFiltered ? QuantTheme.amber : QuantTheme.crimson;
        final fg = isFiltered ? QuantTheme.background : Colors.white;
        final offsetBump = (cx - lastTopBadgeX).abs() < 34 ? 14.0 : 0.0;
        lastTopBadgeX = cx;

        drawBadgePill(
          canvas,
          Offset(
            cx,
            (highY - 12 - offsetBump).clamp(
              10.0,
              layout.priceAreaHeight - 12.0,
            ),
          ),
          label,
          bg,
          fg,
        );
      }
    }
  }

  void _paintAdvisoryLevel(
    Canvas canvas,
    SuperchartLayout layout,
    List<_AxisTag> axisTags,
  ) {
    final adv = advisory!;
    final advY = layout
        .priceToY(adv.targetPrice)
        .clamp(12.0, layout.priceAreaHeight - 12.0);
    final advColor = _advisoryColor(adv.action);

    drawDashedHorizontal(
      canvas,
      0,
      layout.chartWidth,
      advY,
      advColor.withValues(alpha: 0.9),
      dashW: 7.0,
      dashS: 4.0,
      strokeWidth: 1.5,
    );

    final lastCx =
        ((visibleCandles.length - 1) * layout.stepX) + (layout.stepX / 2.0);
    canvas.drawCircle(
      Offset(lastCx, advY),
      6.5,
      Paint()..color = advColor.withValues(alpha: 0.25),
    );
    canvas.drawCircle(Offset(lastCx, advY), 3.2, Paint()..color = advColor);

    final tp = TextPainter(
      text: TextSpan(
        text: adv.chartMarkerLabel,
        style: const TextStyle(
          color: QuantTheme.background,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();

    final badgeW = tp.width + 12;
    final badgeH = tp.height + 5;
    final badgeLeft = math.max(8.0, lastCx - badgeW - 10.0);
    final badgeRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(badgeLeft, advY - (badgeH / 2.0), badgeW, badgeH),
      const Radius.circular(6),
    );

    canvas.drawRRect(badgeRect, Paint()..color = advColor);
    tp.paint(canvas, Offset(badgeRect.left + 6, badgeRect.top + 2.5));

    axisTags.add(
      _AxisTag(
        desiredY: advY,
        text: '★ ${formatSuperchartPrice(adv.targetPrice)}',
        bgColor: advColor,
        textColor: QuantTheme.background,
        priority: 9,
      ),
    );
  }

  void _paintVolumePane(Canvas canvas, SuperchartLayout layout, Rect rect) {
    _paintSubPaneFrame(canvas, layout, rect, 'Volume');

    double maxVol = 0.0;
    for (final c in visibleCandles) {
      if (c.raw.volume > maxVol) maxVol = c.raw.volume;
    }
    if (maxVol <= 0) return;

    final smaPath = Path();
    bool startedSma = false;

    for (int i = 0; i < visibleCandles.length; i++) {
      final c = visibleCandles[i];
      final left = i * layout.stepX;
      final barW = math.max(1.5, layout.stepX - 1.2);
      final isBull = c.raw.close >= c.raw.open;
      final ratio = (c.raw.volume / maxVol).clamp(0.0, 1.0);
      final barH = math.max(2.0, (rect.height - 6) * ratio);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left + 0.6, rect.bottom - barH - 2, barW, barH),
          const Radius.circular(1.2),
        ),
        Paint()
          ..color = (isBull ? QuantTheme.emerald : QuantTheme.crimson)
              .withValues(alpha: 0.55),
      );

      if (c.volSma != null && c.volSma! > 0) {
        final cx = left + (layout.stepX / 2.0);
        final sy =
            rect.bottom -
            2 -
            ((c.volSma! / maxVol).clamp(0.0, 1.0) * (rect.height - 6));
        if (!startedSma) {
          smaPath.moveTo(cx, sy);
          startedSma = true;
        } else {
          smaPath.lineTo(cx, sy);
        }
      }
    }

    if (startedSma) {
      canvas.drawPath(
        smaPath,
        Paint()
          ..color = QuantTheme.amber.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
  }

  void _paintRsiPane(Canvas canvas, SuperchartLayout layout, Rect rect) {
    _paintSubPaneFrame(canvas, layout, rect, 'RSI (14)');

    double rsiToY(double rsi) =>
        rect.bottom - 3 - ((rsi.clamp(0.0, 100.0) / 100.0) * (rect.height - 6));

    final y70 = rsiToY(70);
    final y30 = rsiToY(30);

    canvas.drawRect(
      Rect.fromLTRB(0, y70, rect.width, y30),
      Paint()..color = QuantTheme.violet.withValues(alpha: 0.08),
    );
    drawDashedHorizontal(
      canvas,
      0,
      rect.width,
      y70,
      QuantTheme.crimson.withValues(alpha: 0.45),
      dashW: 4,
      dashS: 3,
      strokeWidth: 0.8,
    );
    drawDashedHorizontal(
      canvas,
      0,
      rect.width,
      y30,
      QuantTheme.emerald.withValues(alpha: 0.45),
      dashW: 4,
      dashS: 3,
      strokeWidth: 0.8,
    );

    final rsiPath = Path();
    for (int i = 0; i < visibleCandles.length; i++) {
      final cx = (i * layout.stepX) + (layout.stepX / 2.0);
      final ry = rsiToY(visibleCandles[i].raw.rsi);
      if (i == 0) {
        rsiPath.moveTo(cx, ry);
      } else {
        rsiPath.lineTo(cx, ry);
      }
    }

    canvas.drawPath(
      rsiPath,
      Paint()
        ..color = QuantTheme.violet
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final lastRsi = visibleCandles.last.raw.rsi;
    drawChartText(
      canvas,
      lastRsi.toStringAsFixed(1),
      Offset(layout.chartWidth + 6, rect.bottom - 15),
      color: QuantTheme.violet,
      fontSize: 9.5,
      fontWeight: FontWeight.w800,
    );
  }

  void _paintHeatmapPane(Canvas canvas, SuperchartLayout layout, Rect rect) {
    _paintSubPaneFrame(canvas, layout, rect, 'AI Conf');

    for (int i = 0; i < visibleCandles.length; i++) {
      final c = visibleCandles[i].raw;
      final left = i * layout.stepX;
      final cellW = math.max(1.5, layout.stepX - 1.0);
      final prob = c.aiProb.clamp(0.0, 1.0);
      final barH = math.max(3.5, (rect.height - 5) * prob);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left + 0.5, rect.bottom - barH - 2, cellW, barH),
          const Radius.circular(1.3),
        ),
        Paint()..color = _aiHeatColor(prob, c.signal),
      );
    }

    final lastAi = (visibleCandles.last.raw.aiProb * 100).toStringAsFixed(0);
    drawChartText(
      canvas,
      '$lastAi%',
      Offset(layout.chartWidth + 6, rect.bottom - 15),
      color: QuantTheme.emerald,
      fontSize: 9.5,
      fontWeight: FontWeight.w800,
    );
  }

  void _paintSubPaneFrame(
    Canvas canvas,
    SuperchartLayout layout,
    Rect rect,
    String title,
  ) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(5));
    canvas.drawRRect(rrect, Paint()..color = QuantTheme.surface);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = QuantTheme.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    drawChartText(
      canvas,
      title,
      Offset(layout.chartWidth + 6, rect.top + 3),
      color: QuantTheme.cyan,
      fontSize: 9.5,
      fontWeight: FontWeight.w700,
    );
  }

  void _paintTimeAxis(Canvas canvas, SuperchartLayout layout) {
    final step = math.max(1, visibleCandles.length ~/ 6);
    for (int i = 0; i < visibleCandles.length; i += step) {
      final cx = (i * layout.stepX) + (layout.stepX / 2.0);
      drawChartText(
        canvas,
        visibleCandles[i].raw.time,
        Offset(math.max(0, cx - 24), layout.timeAxisTop),
        color: QuantTheme.muted,
        fontSize: 9.5,
      );
    }
  }

  void _paintCrosshair(
    Canvas canvas,
    SuperchartLayout layout,
    int visIdx,
    List<_AxisTag> axisTags,
  ) {
    final hx = (visIdx * layout.stepX) + (layout.stepX / 2.0);
    final rawY = cursorY ?? layout.priceToY(visibleCandles[visIdx].raw.close);
    final hy = rawY.clamp(0.0, layout.priceAreaHeight);

    drawDashedVertical(
      canvas,
      hx,
      0,
      layout.timeAxisTop - 3,
      QuantTheme.cyan.withValues(alpha: 0.55),
    );
    drawDashedHorizontal(
      canvas,
      0,
      layout.chartWidth,
      hy,
      QuantTheme.cyan.withValues(alpha: 0.55),
      dashW: 4,
      dashS: 3,
      strokeWidth: 0.9,
    );

    final snapPrice = layout.yToPrice(hy);
    axisTags.add(
      _AxisTag(
        desiredY: hy,
        text: formatSuperchartPrice(snapPrice),
        bgColor: QuantTheme.raised,
        textColor: QuantTheme.cyan,
        priority: 11,
      ),
    );
  }

  void _paintResolvedAxisTags(
    Canvas canvas,
    SuperchartLayout layout,
    List<_AxisTag> tags,
  ) {
    if (tags.isEmpty) return;
    const double tagHeight = 16.5;
    const double minGap = 2.0;

    tags.sort((a, b) => a.desiredY.compareTo(b.desiredY));
    for (int i = 1; i < tags.length; i++) {
      final prevBottom = tags[i - 1].resolvedY + (tagHeight / 2.0);
      final currTop = tags[i].resolvedY - (tagHeight / 2.0);
      if (currTop < prevBottom + minGap) {
        tags[i].resolvedY = prevBottom + minGap + (tagHeight / 2.0);
      }
    }

    final maxY = layout.priceAreaHeight - (tagHeight / 2.0);
    if (tags.last.resolvedY > maxY) {
      tags.last.resolvedY = maxY;
      for (int i = tags.length - 2; i >= 0; i--) {
        final nextTop = tags[i + 1].resolvedY - (tagHeight / 2.0);
        final currBottom = tags[i].resolvedY + (tagHeight / 2.0);
        if (currBottom > nextTop - minGap) {
          tags[i].resolvedY = math.max(
            tagHeight / 2.0,
            nextTop - minGap - (tagHeight / 2.0),
          );
        }
      }
    }

    for (final tag in tags) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          layout.chartWidth + 3,
          tag.resolvedY - (tagHeight / 2.0),
          SuperchartLayout.rightAxisWidth - 5,
          tagHeight,
        ),
        const Radius.circular(4),
      );
      canvas.drawRRect(rect, Paint()..color = tag.bgColor);
      canvas.drawRRect(
        rect,
        Paint()
          ..color = tag.textColor.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.75,
      );
      drawChartText(
        canvas,
        tag.text,
        Offset(rect.left + 4, rect.top + 2.5),
        color: tag.textColor,
        fontSize: 9.0,
        fontWeight: FontWeight.w800,
      );
    }
  }

  Color _advisoryColor(String action) {
    if (action == 'BUY_NOW' || action == 'BUY_ZONE_READY') {
      return QuantTheme.emerald;
    }
    if (action.startsWith('WAIT_BUY')) return QuantTheme.cyan;
    if (action == 'SELL_NOW' || action == 'WAIT_SELL_TARGET') {
      return QuantTheme.crimson;
    }
    return QuantTheme.amber;
  }

  Color _aiHeatColor(double prob, String signal) {
    if (signal == 'FILTERED') return QuantTheme.amber.withValues(alpha: 0.9);
    if (signal == 'BOTTOM') return QuantTheme.cyan.withValues(alpha: 0.9);
    if (prob >= 0.70) return QuantTheme.emerald;
    if (prob >= 0.58) return const Color(0xFF69F0AE).withValues(alpha: 0.85);
    if (prob >= 0.48) return QuantTheme.amber.withValues(alpha: 0.8);
    if (prob >= 0.38) return const Color(0xFF4FC3F7).withValues(alpha: 0.65);
    return const Color(0xFF3949AB).withValues(alpha: 0.55);
  }

  bool liveBullDarkText(Color c) =>
      c == QuantTheme.emerald || c == QuantTheme.amber;

  @override
  bool shouldRepaint(covariant SuperchartMainPainter oldDelegate) => true;
}

void drawDashedHorizontal(
  Canvas canvas,
  double x1,
  double x2,
  double y,
  Color color, {
  double dashW = 5.0,
  double dashS = 4.0,
  double strokeWidth = 1.0,
}) {
  final paint = Paint()
    ..color = color
    ..strokeWidth = strokeWidth;
  double x = x1;
  while (x < x2) {
    canvas.drawLine(Offset(x, y), Offset(math.min(x + dashW, x2), y), paint);
    x += dashW + dashS;
  }
}

void drawDashedVertical(
  Canvas canvas,
  double x,
  double y1,
  double y2,
  Color color, {
  double dashH = 5.0,
  double dashS = 4.0,
  double strokeWidth = 0.9,
}) {
  final paint = Paint()
    ..color = color
    ..strokeWidth = strokeWidth;
  double y = y1;
  while (y < y2) {
    canvas.drawLine(Offset(x, y), Offset(x, math.min(y + dashH, y2)), paint);
    y += dashH + dashS;
  }
}

void drawBadgePill(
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
        fontSize: 9.0,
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

void drawChartText(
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

String formatSuperchartPrice(double p) {
  if (p >= 1000) return p.toStringAsFixed(1);
  if (p >= 1) return p.toStringAsFixed(3);
  if (p >= 0.01) return p.toStringAsFixed(5);
  return p.toStringAsFixed(6);
}
