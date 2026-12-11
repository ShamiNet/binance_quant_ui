import 'package:flutter/material.dart';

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
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Walk-Forward — تحقق زمني خارج العينة',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'نموذج جديد لكل نافذة. اختيار المعاملات يسبق فترة الاختبار ولا يستخدم نتائجها.',
          ),
          const Text(
            'هذا اختبار LightGBM مستقل، وليس إثباتاً لأداء نماذج الإنتاج المحفوظة.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 145,
                child: TextField(
                  controller: _symbol,
                  onChanged: (_) => setState(_invalidate),
                  decoration: const InputDecoration(labelText: 'العملة'),
                ),
              ),
              SizedBox(
                width: 145,
                child: TextField(
                  controller: _candles,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(_invalidate),
                  decoration: const InputDecoration(labelText: 'عدد الشموع'),
                ),
              ),
              Text('الفريم: ${widget.timeframe}'),
              FilledButton.icon(
                onPressed: _busy ? null : _run,
                icon: const Icon(Icons.timeline),
                label: Text(
                  _busy ? 'جارٍ التحقق الزمني...' : 'تشغيل Walk-Forward',
                ),
              ),
            ],
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          if (_result != null) WalkForwardResults(result: _result!),
        ],
      ),
    ),
  );
}
