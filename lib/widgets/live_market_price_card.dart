import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../quant_theme.dart';
import '../services/live_chart_candles.dart';
import 'inspection/inspection_formatters.dart' show formatCryptoPrice;

/// A separate public-data client: never attaches account tokens or exchange keys.
class LiveMarketPriceCard extends StatefulWidget {
  final TextEditingController symbolController;
  final http.Client? client;
  final String timeframe;
  final ValueChanged<LiveCandleSnapshot>? onCandles;

  const LiveMarketPriceCard({
    super.key,
    required this.symbolController,
    this.client,
    this.timeframe = '15m',
    this.onCandles,
  });

  @override
  State<LiveMarketPriceCard> createState() => _LiveMarketPriceCardState();
}

class _LiveMarketPriceCardState extends State<LiveMarketPriceCard> {
  late final http.Client _client;
  Timer? _timer;
  String _symbol = '';
  double? _price, _previous;
  DateTime? _received, _retryAt;
  bool _busy = false;
  String? _error;

  static String normalize(String value) {
    var symbol = value.trim().toUpperCase().replaceAll('/', '');
    if (!RegExp(r'^[A-Z0-9]{2,24}$').hasMatch(symbol)) return '';
    if (!symbol.endsWith('USDT')) symbol += 'USDT';
    return symbol;
  }

  @override
  void initState() {
    super.initState();
    _client = widget.client ?? http.Client();
    _symbol = normalize(widget.symbolController.text);
    widget.symbolController.addListener(_selectionChanged);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
        _refresh();
      }
    });
    _refresh();
  }

  @override
  void didUpdateWidget(covariant LiveMarketPriceCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.timeframe != widget.timeframe) {
      _price = null;
      _previous = null;
      _received = null;
      _error = null;
      _refresh();
    }
    if (oldWidget.symbolController != widget.symbolController) {
      oldWidget.symbolController.removeListener(_selectionChanged);
      widget.symbolController.addListener(_selectionChanged);
      _selectionChanged();
    }
  }

  void _selectionChanged() {
    final symbol = normalize(widget.symbolController.text);
    if (symbol == _symbol) return;
    setState(() {
      _symbol = symbol;
      _price = null;
      _previous = null;
      _received = null;
      _error = null;
    });
    _refresh();
  }

  Future<void> _refresh() async {
    if (_busy ||
        _symbol.isEmpty ||
        (_retryAt != null && DateTime.now().isBefore(_retryAt!))) {
      return;
    }
    _busy = true;
    final symbol = _symbol;
    final timeframe = widget.timeframe;
    try {
      final liveChart = widget.onCandles != null;
      final subsecond = {'5s', '15s', '30s'}.contains(timeframe);
      final response = await _client
          .get(
            Uri.https(
              'data-api.binance.vision',
              liveChart ? '/api/v3/klines' : '/api/v3/ticker/price',
              {
                'symbol': symbol,
                if (liveChart) 'interval': subsecond ? '1s' : timeframe,
                if (liveChart) 'limit': subsecond ? '61' : '2',
              },
            ),
          )
          .timeout(const Duration(seconds: 3));
      if (!mounted || symbol != _symbol || timeframe != widget.timeframe) {
        return;
      }
      if (response.statusCode == 429 || response.statusCode == 418) {
        _retryAt = DateTime.now().add(const Duration(seconds: 60));
        throw const FormatException('حد الطلبات؛ إعادة المحاولة تلقائيًا');
      }
      if (response.statusCode != 200) {
        throw const FormatException('تعذر جلب السعر');
      }
      final data = jsonDecode(response.body);
      final candles = liveChart ? parseLiveKlines(data, timeframe) : null;
      final price =
          candles?.last.close ??
          (data is Map ? double.tryParse('${data['price']}') : null);
      if (price == null ||
          !price.isFinite ||
          price <= 0 ||
          (!liveChart && (data is! Map || data['symbol'] != symbol))) {
        throw const FormatException('استجابة سعر غير صالحة');
      }
      if (candles != null) {
        widget.onCandles?.call(
          LiveCandleSnapshot(symbol, timeframe, candles, DateTime.now()),
        );
      }
      setState(() {
        _previous = _price;
        _price = price;
        _received = DateTime.now();
        _error = null;
      });
    } catch (_) {
      if (mounted && symbol == _symbol && timeframe == widget.timeframe) {
        setState(() => _error = 'تعذر التحديث • آخر سعر محفوظ');
      }
    } finally {
      _busy = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.symbolController.removeListener(_selectionChanged);
    if (widget.client == null) _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stale =
        _error != null ||
        _received == null ||
        DateTime.now().difference(_received!).inSeconds > 3;

    // لون حالة الاتصال (أخضر عند الاتصال السليم، كهرماني عند التأخير)
    final statusColor = stale ? QuantTheme.amber : QuantTheme.emerald;

    // لون واتجاه حركة السعر اللحظية
    final bool isPriceDown =
        !stale && _price != null && _previous != null && _price! < _previous!;
    final bool isPriceUp =
        !stale && _price != null && _previous != null && _price! > _previous!;

    final priceColor = stale
        ? QuantTheme.amber
        : isPriceDown
        ? QuantTheme.crimson
        : QuantTheme.emerald;

    final IconData trendIcon = isPriceDown
        ? Icons.trending_down_rounded
        : isPriceUp
        ? Icons.trending_up_rounded
        : Icons.show_chart_rounded;

    final pair = _symbol.isEmpty
        ? 'اختر العملة'
        : '${_symbol.substring(0, _symbol.length - 4)} / USDT';
    final time = _received?.toLocal().toIso8601String().substring(11, 19);

    final statusText = _symbol.isEmpty
        ? 'أدخل رمز عملة صالحًا'
        : _error ??
              (stale
                  ? (time != null
                        ? 'بانتظار تحديث • آخر استلام $time'
                        : 'بانتظار سعر حديث…')
                  : 'متصل • آخر استلام $time بتوقيت جهازك');

    if (MediaQuery.sizeOf(context).width < 600) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: statusColor.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: statusColor.withValues(alpha: .45)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'السعر المباشر • Binance Spot',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  pair,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(trendIcon, color: priceColor, size: 22),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _price == null ? '—' : formatCryptoPrice(_price!),
                      textDirection: TextDirection.ltr,
                      style: QuantTheme.tabularNumberStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        color: priceColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text('USDT', style: TextStyle(color: priceColor, fontSize: 12)),
              ],
            ),
            Text(
              statusText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: statusColor, fontSize: 10.5),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.45),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: statusColor.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 28,
        runSpacing: 12,
        children: [
          // القسم الأيمن: العنوان، الوصف، وحالة الاتصال
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'السعر الحالي المباشر',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      pair,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Binance Spot الحقيقي • السعر والشمعة الحالية كل ثانية',
                style: TextStyle(
                  color: QuantTheme.textSecondary,
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: statusColor.withValues(alpha: 0.6),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    statusText,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // القسم الأيسر: السعر المباشر مع أيقونة الاتجاه
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: priceColor.withValues(alpha: 0.2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(trendIcon, color: priceColor, size: 22),
                const SizedBox(width: 8),
                Text(
                  _price == null ? '—' : formatCryptoPrice(_price!),
                  textDirection: TextDirection.ltr,
                  style: QuantTheme.tabularNumberStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    color: priceColor,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'USDT',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: priceColor.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
