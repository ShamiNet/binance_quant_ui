import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/services/live_chart_candles.dart';

void main() {
  test('live OHLC replaces current candle and appends next without duplication or volume accumulation', () {
    final history = parseLiveKlines([[900000, '10', '12', '9', '11', '5']], '15m');
    final live = parseLiveKlines([[900000, '10', '13', '8', '12', '7'], [1800000, '12', '14', '11', '13', '2']], '15m');
    final snapshot = LiveCandleSnapshot('BTCUSDT', '15m', live, DateTime.now());
    final once = mergeLiveCandles(history, snapshot, 'BTC/USDT', '15m');
    final twice = mergeLiveCandles(once, snapshot, 'BTC/USDT', '15m');
    expect(twice.length, 2);
    expect(twice.first.open, 10);
    expect(twice.first.high, 13);
    expect(twice.first.low, 8);
    expect(twice.first.close, 12);
    expect(twice.first.volume, 7);
    expect(twice.last.close, 13);
    expect(mergeLiveCandles(history, snapshot, 'ETH/USDT', '15m'), same(history));
    expect(mergeLiveCandles(history, snapshot, 'BTC/USDT', '1h'), same(history));
  });

  test('custom seconds aggregate actual 1s candles using UTC buckets', () {
    final rows = [for (var i = 0; i < 7; i++) [100000 + i * 1000, '10', '12', '9', '11', '2']];
    final result = parseLiveKlines(rows, '5s');
    expect(result.length, 2);
    expect(result.first.timestamp, 100000);
    expect(result.first.volume, 10);
    expect(result.last.timestamp, 105000);
    expect(result.last.volume, 4);
    expect(() => parseLiveKlines([[1, '10', '9', '8', '11', '1']], '1m'), throwsFormatException);
  });
}
