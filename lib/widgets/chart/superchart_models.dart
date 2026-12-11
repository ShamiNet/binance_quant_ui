import 'package:flutter/material.dart';

import '../../models/coin_report.dart';
import '../../quant_theme.dart';

enum ChartCandleStyle {
  candles('شموع يابانية'),
  hollow('شموع مفرغة'),
  heikinAshi('Heikin-Ashi'),
  line('خطي + مساحة');

  final String labelAr;
  const ChartCandleStyle(this.labelAr);
}

enum ChartDrawingTool {
  crosshair('مؤشر القياس', Icons.add_rounded),
  trendline('خط اتجاه', Icons.show_chart_rounded),
  horizontalLine('خط أفقي', Icons.horizontal_rule_rounded),
  fibonacci('فيبوناتشي', Icons.stacked_line_chart_rounded),
  ruler('مسطرة القياس', Icons.straighten_rounded);

  final String labelAr;
  final IconData icon;
  const ChartDrawingTool(this.labelAr, this.icon);
}

class ChartAnchor {
  final int candleIndex;
  /// Candle identity; candleIndex is only its current render position.
  final int? candleTimestampMs;
  final double price;

  const ChartAnchor({
    required this.candleIndex,
    this.candleTimestampMs,
    required this.price,
  });
}

class ChartDrawing {
  final String id;
  final ChartDrawingTool tool;
  final ChartAnchor start;
  final ChartAnchor? end;
  final Color color;

  const ChartDrawing({
    required this.id,
    required this.tool,
    required this.start,
    this.end,
    required this.color,
  });

  ChartDrawing copyWith({
    ChartAnchor? start,
    ChartAnchor? end,
    Color? color,
  }) {
    return ChartDrawing(
      id: id,
      tool: tool,
      start: start ?? this.start,
      end: end ?? this.end,
      color: color ?? this.color,
    );
  }

  static Color defaultColorForTool(ChartDrawingTool tool) {
    switch (tool) {
      case ChartDrawingTool.crosshair:
        return QuantTheme.cyan;
      case ChartDrawingTool.trendline:
        return QuantTheme.cyan;
      case ChartDrawingTool.horizontalLine:
        return QuantTheme.amber;
      case ChartDrawingTool.fibonacci:
        return QuantTheme.violet;
      case ChartDrawingTool.ruler:
        return QuantTheme.emerald;
    }
  }
}

class ChartUserTradeMarker {
  final int candleIndex;
  final String side;
  final double price;
  final double quantity;
  final double usdtAmount;
  final String timestampUtc;
  final double? realizedPnlPct;
  final double? realizedPnlUsdt;

  const ChartUserTradeMarker({
    required this.candleIndex,
    required this.side,
    required this.price,
    required this.quantity,
    required this.usdtAmount,
    required this.timestampUtc,
    this.realizedPnlPct,
    this.realizedPnlUsdt,
  });

  bool get isBuy => side.toUpperCase() == 'BUY';
}

class SuperchartConfig {
  final ChartCandleStyle candleStyle;
  final bool showEma;
  final bool showBollinger;
  final bool showVolumeProfile;
  final bool showTradeZones;
  final bool showSignals;
  final bool showMyTrades;
  final bool showVolumePane;
  final bool showRsiPane;
  final bool showAiHeatmap;
  final bool magnetSnap;

  const SuperchartConfig({
    this.candleStyle = ChartCandleStyle.candles,
    this.showEma = true,
    this.showBollinger = true,
    this.showVolumeProfile = true,
    this.showTradeZones = true,
    this.showSignals = true,
    this.showMyTrades = true,
    this.showVolumePane = true,
    this.showRsiPane = false,
    this.showAiHeatmap = true,
    this.magnetSnap = true,
  });

  SuperchartConfig copyWith({
    ChartCandleStyle? candleStyle,
    bool? showEma,
    bool? showBollinger,
    bool? showVolumeProfile,
    bool? showTradeZones,
    bool? showSignals,
    bool? showMyTrades,
    bool? showVolumePane,
    bool? showRsiPane,
    bool? showAiHeatmap,
    bool? magnetSnap,
  }) {
    return SuperchartConfig(
      candleStyle: candleStyle ?? this.candleStyle,
      showEma: showEma ?? this.showEma,
      showBollinger: showBollinger ?? this.showBollinger,
      showVolumeProfile: showVolumeProfile ?? this.showVolumeProfile,
      showTradeZones: showTradeZones ?? this.showTradeZones,
      showSignals: showSignals ?? this.showSignals,
      showMyTrades: showMyTrades ?? this.showMyTrades,
      showVolumePane: showVolumePane ?? this.showVolumePane,
      showRsiPane: showRsiPane ?? this.showRsiPane,
      showAiHeatmap: showAiHeatmap ?? this.showAiHeatmap,
      magnetSnap: magnetSnap ?? this.magnetSnap,
    );
  }
}

class ComputedCandle {
  final int globalIndex;
  final CandlePoint raw;
  final double haOpen;
  final double haHigh;
  final double haLow;
  final double haClose;
  final double? bbUpper;
  final double? bbMiddle;
  final double? bbLower;
  final double? volSma;

  const ComputedCandle({
    required this.globalIndex,
    required this.raw,
    required this.haOpen,
    required this.haHigh,
    required this.haLow,
    required this.haClose,
    this.bbUpper,
    this.bbMiddle,
    this.bbLower,
    this.volSma,
  });

  double displayOpen(ChartCandleStyle style) =>
      style == ChartCandleStyle.heikinAshi ? haOpen : raw.open;

  double displayHigh(ChartCandleStyle style) =>
      style == ChartCandleStyle.heikinAshi ? haHigh : raw.high;

  double displayLow(ChartCandleStyle style) =>
      style == ChartCandleStyle.heikinAshi ? haLow : raw.low;

  double displayClose(ChartCandleStyle style) =>
      style == ChartCandleStyle.heikinAshi ? haClose : raw.close;
}

class VolumeProfileBucket {
  final double priceLow;
  final double priceHigh;
  final double priceMid;
  final double buyVolume;
  final double sellVolume;

  const VolumeProfileBucket({
    required this.priceLow,
    required this.priceHigh,
    required this.priceMid,
    required this.buyVolume,
    required this.sellVolume,
  });

  double get totalVolume => buyVolume + sellVolume;
}

class VolumeProfileData {
  final List<VolumeProfileBucket> buckets;
  final double pocPrice;
  final double vahPrice;
  final double valPrice;
  final double maxBucketVolume;

  const VolumeProfileData({
    required this.buckets,
    required this.pocPrice,
    required this.vahPrice,
    required this.valPrice,
    required this.maxBucketVolume,
  });

  bool get isEmpty => buckets.isEmpty || maxBucketVolume <= 0;
}