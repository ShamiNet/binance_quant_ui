import 'package:flutter/material.dart';

import '../../models/backtest_result.dart';
import '../../services/strategy_api_service.dart';
import 'strategy_approval_dialog.dart';

class StrategyApprovalButton extends StatefulWidget {
  final StrategyApiService api;
  final String symbol, timeframe;
  final OptimizeConfigItem config;
  const StrategyApprovalButton({
    super.key,
    required this.api,
    required this.symbol,
    required this.timeframe,
    required this.config,
  });

  @override
  State<StrategyApprovalButton> createState() => _StrategyApprovalButtonState();
}

class _StrategyApprovalButtonState extends State<StrategyApprovalButton> {
  bool _busy = false;
  String? _message;

  Future<void> _approve() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final api = widget.api;
    final symbol = widget.symbol, timeframe = widget.timeframe;
    final config = widget.config;
    try {
      api.ensureSecureApprovalTransport();
      final previous = await api.read(symbol, timeframe);
      if (!mounted) return;
      final token = await showStrategyApprovalDialog(
        context,
        symbol: symbol,
        timeframe: timeframe,
        config: config,
        currentRevision: (previous?['revision'] as num?)?.toInt() ?? 0,
      );
      if (token == null || !mounted) return;
      final saved = await api.approve(
        symbol: symbol,
        timeframe: timeframe,
        config: config,
        expectedRevision: (previous?['revision'] as num?)?.toInt() ?? 0,
        token: token,
      );
      if (mounted) {
        setState(() => _message = 'تم اعتماد الإصدار ${saved['revision']}');
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _message = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      TextButton.icon(
        onPressed: _busy ? null : _approve,
        icon: const Icon(Icons.verified_outlined, size: 18),
        label: Text(_busy ? 'جارٍ التحقق...' : 'اعتماد الاستراتيجية'),
      ),
      if (_message != null)
        SizedBox(
          width: 250,
          child: Text(_message!, style: const TextStyle(fontSize: 12)),
        ),
    ],
  );
}
