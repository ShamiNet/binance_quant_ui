import 'dart:math' as math;

import '../../models/coin_report.dart';
import '../../models/guard_status.dart';
import '../../models/trade_record.dart';
import 'superchart_models.dart';

class SuperchartMath {
  SuperchartMath._();

  static String normalizeSymbol(String raw) {
    final s = raw.trim().toUpperCase();
    return s.contains('/') ? s : '$s/USDT';
  }

  static int timeframeToDurationMs(String timeframe) {
    switch (timeframe.trim()) {
      case '1s':
        return 1000;
      case '5s':
        return 5000;
      case '15s':
        return 15000;
      case '30s':
        return 30000;
      case '1m':
        return 60 * 1000;
      case '5m':
        return 5 * 60 * 1000;
      case '15m':
        return 15 * 60 * 1000;
      case '1h':
        return 60 * 60 * 1000;
      case '4h':
        return 4 * 60 * 60 * 1000;
      case '1d':
        return 24 * 60 * 60 * 1000;
      default:
        return 60 * 60 * 1000;
    }
  }

  static int candleEpochMs(int rawTs) {
    if (rawTs <= 0) return 0;
    if (rawTs > 100000000000000) return rawTs ~/ 1000;
    return rawTs > 100000000000 ? rawTs : rawTs * 1000;
  }

  static int? parseIsoEpochMs(String timestampUtc) {
    var text = timestampUtc.trim();
    if (text.isEmpty) return null;
    if (text.contains(' ') && !text.contains('T')) {
      text = text.replaceFirst(' ', 'T');
    }
    final hasZone = text.endsWith('Z') ||
        text.contains('+') ||
        (text.length > 10 && text.substring(10).contains('-'));
    if (!hasZone) {
      text = '${text}Z';
    }
    final dt = DateTime.tryParse(text);
    return dt?.toUtc().millisecondsSinceEpoch;
  }

  /// مطابقة صفقات المستخدم المنفّذة وصفقات Position Guard النشطة مع شموع الشارت
  static List<ChartUserTradeMarker> matchUserTradesToCandles({
    required List<CandlePoint> candles,
    required String symbol,
    required String timeframe,
    required List<ExecutedTradeRecord> trades,
    List<GuardedPosition> activePositions = const [],
  }) {
    if (candles.isEmpty) return const [];

    final targetSym = normalizeSymbol(symbol);
    final startMsList =
        candles.map((c) => candleEpochMs(c.timestamp)).toList();
    int stepMs = timeframeToDurationMs(timeframe);
    if (startMsList.length >= 2 &&
        startMsList[0] > 0 &&
        startMsList[1] > startMsList[0]) {
      stepMs = startMsList[1] - startMsList[0];
    }

    final firstMs = startMsList.first;
    final lastMs = startMsList.last;
    if (firstMs <= 0 || lastMs <= 0) return const [];

    final candidates = <_RawTradeEvent>[];

    for (final t in trades) {
      if (normalizeSymbol(t.symbol) != targetSym || t.price <= 0) continue;
      final ms = parseIsoEpochMs(t.timestampUtc);
      if (ms == null) continue;
      candidates.add(
        _RawTradeEvent(
          epochMs: ms,
          side: t.side.toUpperCase(),
          price: t.price,
          quantity: t.quantity,
          usdtAmount: t.usdtAmount,
          timestampUtc: t.timestampUtc,
          realizedPnlPct: t.realizedPnlPct,
          realizedPnlUsdt: t.realizedPnlUsdt,
        ),
      );
    }

    for (final pos in activePositions) {
      if (normalizeSymbol(pos.symbol) != targetSym || pos.entryPrice <= 0) {
        continue;
      }
      final ms = parseIsoEpochMs(pos.createdAt);
      if (ms == null) continue;
      final alreadyIncluded = candidates.any(
        (c) =>
            c.side == 'BUY' &&
            (c.epochMs - ms).abs() <= 180000 &&
            (c.price - pos.entryPrice).abs() / math.max(pos.entryPrice, 1e-9) <
                0.01,
      );
      if (!alreadyIncluded) {
        candidates.add(
          _RawTradeEvent(
            epochMs: ms,
            side: 'BUY',
            price: pos.entryPrice,
            quantity: pos.quantity,
            usdtAmount: pos.entryValueUsdt > 0
                ? pos.entryValueUsdt
                : pos.quantity * pos.entryPrice,
            timestampUtc: pos.createdAt,
          ),
        );
      }
    }

    final markers = <ChartUserTradeMarker>[];
    for (final ev in candidates) {
      if (ev.epochMs < firstMs - stepMs || ev.epochMs > lastMs + stepMs) {
        continue;
      }

      int matchedIdx = -1;
      for (int i = startMsList.length - 1; i >= 0; i--) {
        final cStart = startMsList[i];
        if (cStart > 0 && ev.epochMs >= cStart) {
          matchedIdx = i;
          break;
        }
      }
      if (matchedIdx == -1 && (firstMs - ev.epochMs).abs() <= stepMs) {
        matchedIdx = 0;
      }

      if (matchedIdx >= 0 && matchedIdx < candles.length) {
        markers.add(
          ChartUserTradeMarker(
            candleIndex: matchedIdx,
            side: ev.side,
            price: ev.price,
            quantity: ev.quantity,
            usdtAmount: ev.usdtAmount,
            timestampUtc: ev.timestampUtc,
            realizedPnlPct: ev.realizedPnlPct,
            realizedPnlUsdt: ev.realizedPnlUsdt,
          ),
        );
      }
    }

    markers.sort((a, b) => a.candleIndex.compareTo(b.candleIndex));
    return markers;
  }

  /// حساب سلسلة الشموع المحسّنة (Heikin-Ashi + Bollinger Bands 20,2 + Volume SMA 20)
  static List<ComputedCandle> computeSeries(
    List<CandlePoint> rawCandles, {
    int bbPeriod = 20,
    double bbStdMult = 2.0,
  }) {
    if (rawCandles.isEmpty) return const [];

    final result = <ComputedCandle>[];
    double prevHaOpen = rawCandles.first.open;
    double prevHaClose = rawCandles.first.close;

    for (int i = 0; i < rawCandles.length; i++) {
      final c = rawCandles[i];

      final haClose = (c.open + c.high + c.low + c.close) / 4.0;
      final haOpen = i == 0
          ? (c.open + c.close) / 2.0
          : (prevHaOpen + prevHaClose) / 2.0;
      final haHigh = math.max(c.high, math.max(haOpen, haClose));
      final haLow = math.min(c.low, math.min(haOpen, haClose));
      prevHaOpen = haOpen;
      prevHaClose = haClose;

      double? bbUpper;
      double? bbMiddle;
      double? bbLower;
      double? volSma;

      if (i + 1 >= bbPeriod) {
        double sumClose = 0.0;
        double sumVol = 0.0;
        for (int j = i - bbPeriod + 1; j <= i; j++) {
          sumClose += rawCandles[j].close;
          sumVol += rawCandles[j].volume;
        }
        final mean = sumClose / bbPeriod;
        volSma = sumVol / bbPeriod;

        double sumSq = 0.0;
        for (int j = i - bbPeriod + 1; j <= i; j++) {
          final diff = rawCandles[j].close - mean;
          sumSq += diff * diff;
        }
        final stdDev = math.sqrt(sumSq / bbPeriod);
        bbMiddle = mean;
        bbUpper = mean + (bbStdMult * stdDev);
        bbLower = mean - (bbStdMult * stdDev);
      }

      result.add(
        ComputedCandle(
          globalIndex: i,
          raw: c,
          haOpen: haOpen,
          haHigh: haHigh,
          haLow: haLow,
          haClose: haClose,
          bbUpper: bbUpper,
          bbMiddle: bbMiddle,
          bbLower: bbLower,
          volSma: volSma,
        ),
      );
    }

    return result;
  }

  /// حساب بروفايل السيولة للنطاق المرئي وتحديد POC و VAH و VAL (70% Value Area)
  static VolumeProfileData computeVolumeProfile(
    List<ComputedCandle> visibleCandles, {
    int bins = 26,
  }) {
    if (visibleCandles.isEmpty || bins <= 2) {
      return const VolumeProfileData(
        buckets: [],
        pocPrice: 0,
        vahPrice: 0,
        valPrice: 0,
        maxBucketVolume: 0,
      );
    }

    double minP = double.infinity;
    double maxP = -double.infinity;
    for (final c in visibleCandles) {
      if (c.raw.low < minP) minP = c.raw.low;
      if (c.raw.high > maxP) maxP = c.raw.high;
    }

    if (!minP.isFinite || !maxP.isFinite || maxP <= minP) {
      return const VolumeProfileData(
        buckets: [],
        pocPrice: 0,
        vahPrice: 0,
        valPrice: 0,
        maxBucketVolume: 0,
      );
    }

    final step = (maxP - minP) / bins;
    final buyVols = List<double>.filled(bins, 0.0);
    final sellVols = List<double>.filled(bins, 0.0);

    for (final c in visibleCandles) {
      final vol = math.max(0.0, c.raw.volume);
      if (vol <= 0) continue;

      final isBull = c.raw.close >= c.raw.open;
      final lowIdx = ((c.raw.low - minP) / step).floor().clamp(0, bins - 1);
      final highIdx = ((c.raw.high - minP) / step).floor().clamp(0, bins - 1);
      final spanCount = (highIdx - lowIdx) + 1;
      final sliceVol = vol / spanCount;

      for (int b = lowIdx; b <= highIdx; b++) {
        if (isBull) {
          buyVols[b] += sliceVol;
        } else {
          sellVols[b] += sliceVol;
        }
      }
    }

    final buckets = <VolumeProfileBucket>[];
    int pocIndex = 0;
    double maxBucketVol = 0.0;
    double totalVolume = 0.0;

    for (int b = 0; b < bins; b++) {
      final pLow = minP + (b * step);
      final pHigh = pLow + step;
      final bucket = VolumeProfileBucket(
        priceLow: pLow,
        priceHigh: pHigh,
        priceMid: (pLow + pHigh) / 2.0,
        buyVolume: buyVols[b],
        sellVolume: sellVols[b],
      );
      buckets.add(bucket);
      final tot = bucket.totalVolume;
      totalVolume += tot;
      if (tot > maxBucketVol) {
        maxBucketVol = tot;
        pocIndex = b;
      }
    }

    final targetVaVol = totalVolume * 0.70;
    double accumulatedVol = buckets[pocIndex].totalVolume;
    int lowVaIdx = pocIndex;
    int highVaIdx = pocIndex;

    while (accumulatedVol < targetVaVol &&
        (lowVaIdx > 0 || highVaIdx < bins - 1)) {
      final lowerCandidate =
          lowVaIdx > 0 ? buckets[lowVaIdx - 1].totalVolume : -1.0;
      final upperCandidate =
          highVaIdx < bins - 1 ? buckets[highVaIdx + 1].totalVolume : -1.0;

      if (upperCandidate >= lowerCandidate && highVaIdx < bins - 1) {
        highVaIdx++;
        accumulatedVol += buckets[highVaIdx].totalVolume;
      } else if (lowVaIdx > 0) {
        lowVaIdx--;
        accumulatedVol += buckets[lowVaIdx].totalVolume;
      } else {
        break;
      }
    }

    return VolumeProfileData(
      buckets: buckets,
      pocPrice: buckets[pocIndex].priceMid,
      vahPrice: buckets[highVaIdx].priceHigh,
      valPrice: buckets[lowVaIdx].priceLow,
      maxBucketVolume: maxBucketVol,
    );
  }
}

class _RawTradeEvent {
  final int epochMs;
  final String side;
  final double price;
  final double quantity;
  final double usdtAmount;
  final String timestampUtc;
  final double? realizedPnlPct;
  final double? realizedPnlUsdt;

  const _RawTradeEvent({
    required this.epochMs,
    required this.side,
    required this.price,
    required this.quantity,
    required this.usdtAmount,
    required this.timestampUtc,
    this.realizedPnlPct,
    this.realizedPnlUsdt,
  });
}