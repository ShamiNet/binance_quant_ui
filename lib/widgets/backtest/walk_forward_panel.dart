import 'package:flutter/material.dart';

import '../../quant_theme.dart';
import '../../services/quant_api_service.dart';
import 'walk_forward_results.dart';

class WalkForwardPanel extends StatefulWidget {
  final QuantApiService api;
  final String timeframe;

  const WalkForwardPanel({
    super.key,
    required this.api,
    required this.timeframe,
  });

  @override
  State<WalkForwardPanel> createState() => _WalkForwardPanelState();
}

class _WalkForwardPanelState extends State<WalkForwardPanel> {
  final _symbol = TextEditingController(text: 'BTC/USDT');
  final _candles = TextEditingController(text: '1555');
  bool _busy = false;
  int _request = 0;
  String? _error;
  Map<String, dynamic>? _result;

  @override
  void didUpdateWidget(covariant WalkForwardPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.timeframe != widget.timeframe) _invalidate();
  }

  void _invalidate() {
    _request++;
    _result = null;
    _busy = false;
    _error = null;
  }

  @override
  void dispose() {
    _symbol.dispose();
    _candles.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final id = ++_request;
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final bars = int.tryParse(_candles.text.trim());
      if (bars == null || bars < 999 || bars > 5555) {
        throw const FormatException('عدد الشموع يجب أن يكون بين 999 و5555.');
      }
      final result = await widget.api.runWalkForward(
        symbol: _symbol.text.trim(),
        timeframe: widget.timeframe,
        candles: bars,
      );
      if (mounted && id == _request) setState(() => _result = result);
    } catch (error) {
      if (mounted && id == _request) setState(() => _error = error.toString());
    } finally {
      if (mounted && id == _request) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: QuantTheme.glassCardDecoration(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: QuantTheme.cyan.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: QuantTheme.cyan.withValues(alpha: 0.35),
                  ),
                ),
                child: const Icon(
                  Icons.timeline_rounded,
                  color: QuantTheme.cyan,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Walk-Forward — تحقق زمني خارج العينة',
                  style: TextStyle(
                    color: QuantTheme.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: QuantTheme.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: QuantTheme.line),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'نموذج جديد لكل نافذة. اختيار المعاملات يسبق فترة الاختبار ولا يستخدم نتائجها.',
                  style: TextStyle(
                    color: QuantTheme.textSecondary,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'هذا اختبار LightGBM مستقل، وليس إثباتاً لأداء نماذج الإنتاج المحفوظة.',
                  style: TextStyle(
                    color: QuantTheme.muted,
                    fontSize: 11.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 155,
                child: TextField(
                  controller: _symbol,
                  textDirection: TextDirection.ltr,
                  onChanged: (_) => setState(_invalidate),
                  style: QuantTheme.tabularNumberStyle(
                    color: QuantTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'العملة',
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                width: 150,
                child: TextField(
                  controller: _candles,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  onChanged: (_) => setState(_invalidate),
                  style: QuantTheme.tabularNumberStyle(
                    color: QuantTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'عدد الشموع',
                    isDense: true,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 9,
                ),
                decoration: QuantTheme.pillBadgeDecoration(
                  QuantTheme.cyan,
                  radius: 10,
                ),
                child: Text(
                  'الفريم: ${widget.timeframe}',
                  style: QuantTheme.tabularNumberStyle(
                    color: QuantTheme.cyan,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: _busy ? null : _run,
                style: FilledButton.styleFrom(
                  backgroundColor: QuantTheme.cyan,
                  foregroundColor: QuantTheme.background,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                icon: _busy
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: QuantTheme.background,
                        ),
                      )
                    : const Icon(Icons.timeline_rounded, size: 18),
                label: Text(
                  _busy ? 'جارٍ التحقق الزمني...' : 'تشغيل Walk-Forward',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          if (_error != null)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: QuantTheme.crimson.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: QuantTheme.crimson.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                _error!,
                style: const TextStyle(
                  color: QuantTheme.crimson,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (_result != null) WalkForwardResults(result: _result!),
        ],
      ),
    );
  }
}