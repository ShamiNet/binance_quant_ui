import '../models/coin_report.dart';

class LiveCandleSnapshot {
  final String symbol, timeframe;
  final List<CandlePoint> candles;
  final DateTime receivedAt;
  LiveCandleSnapshot(this.symbol, this.timeframe, this.candles, this.receivedAt);
}

List<CandlePoint> parseLiveKlines(dynamic data, String timeframe) {
  if (data is! List || data.isEmpty) throw const FormatException('Missing candles');
  final seconds = {'5s': 5, '15s': 15, '30s': 30}[timeframe];
  final groups = <int, List<List<dynamic>>>{};
  int? previous;
  for (final raw in data) {
    if (raw is! List || raw.length < 6 || raw[0] is! int) throw const FormatException('Invalid candle');
    final stamp = raw[0] as int;
    if (stamp <= 0 || (previous != null && stamp <= previous)) throw const FormatException('Unordered candles');
    previous = stamp;
    final key = seconds == null ? stamp : stamp ~/ (seconds * 1000) * (seconds * 1000);
    groups.putIfAbsent(key, () => []).add(raw);
  }
  final result = <CandlePoint>[];
  for (final entry in groups.entries) {
    final rows = entry.value;
    if (seconds != null && rows.first[0] != entry.key) continue; // Do not invent a missing open.
    final values = rows.map((row) => [for (var i = 1; i <= 5; i++) double.parse('${row[i]}')]).toList();
    for (final v in values) {
      if (v.any((n) => !n.isFinite) || v.take(4).any((n) => n <= 0) || v[4] < 0 || v[1] < v[0] || v[1] < v[3] || v[2] > v[0] || v[2] > v[3]) {
        throw const FormatException('Invalid OHLCV');
      }
    }
    result.add(CandlePoint(timestamp: entry.key, time: DateTime.fromMillisecondsSinceEpoch(entry.key, isUtc: true).toIso8601String(),
      open: values.first[0], high: values.map((v) => v[1]).reduce((a,b) => a > b ? a : b),
      low: values.map((v) => v[2]).reduce((a,b) => a < b ? a : b), close: values.last[3],
      volume: values.fold(0.0, (sum, v) => sum + v[4]), ema20: 0, ema50: 0, rsi: 50, aiProb: .5, signal: 'HOLD'));
  }
  if (result.isEmpty) throw const FormatException('No complete open available');
  return result;
}

List<CandlePoint> mergeLiveCandles(List<CandlePoint> history, LiveCandleSnapshot? live, String symbol, String timeframe) {
  if (live == null || live.symbol.replaceAll('/', '') != symbol.replaceAll('/', '').toUpperCase() || live.timeframe != timeframe) return history;
  final merged = {for (final candle in history) candle.timestamp: candle};
  for (final candle in live.candles) {
    final old = merged[candle.timestamp];
    merged[candle.timestamp] = CandlePoint(timestamp: candle.timestamp, time: candle.time,
      open: candle.open, high: candle.high, low: candle.low, close: candle.close, volume: candle.volume,
      ema20: old?.ema20 ?? 0, ema50: old?.ema50 ?? 0, rsi: old?.rsi ?? 50,
      aiProb: old?.aiProb ?? .5, signal: old?.signal ?? 'HOLD');
  }
  return merged.values.toList()..sort((a,b) => a.timestamp.compareTo(b.timestamp));
}

