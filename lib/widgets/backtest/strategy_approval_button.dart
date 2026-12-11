import 'package:flutter/material.dart';

import '../../models/backtest_result.dart';
import '../../quant_theme.dart';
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
  bool _isError = false;

  Future<void> _approve() async {
    setState(() {
      _busy = true;
      _message = null;
      _isError = false;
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
        setState(() {
          _isError = false;
          _message = 'تم اعتماد الإصدار ${saved['revision']}';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isError = true;
          _message = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final msgColor = _isError ? QuantTheme.crimson : QuantTheme.emerald;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        OutlinedButton.icon(
          onPressed: _busy ? null : _approve,
          style: OutlinedButton.styleFrom(
            foregroundColor: QuantTheme.emerald,
            backgroundColor: QuantTheme.emerald.withValues(alpha: 0.1),
            side: BorderSide(
              color: QuantTheme.emerald.withValues(alpha: 0.45),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          icon: _busy
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: QuantTheme.emerald,
                  ),
                )
              : const Icon(Icons.verified_outlined, size: 17),
          label: Text(
            _busy ? 'جارٍ التحقق...' : 'اعتماد الاستراتيجية',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
        if (_message != null)
          Container(
            width: 250,
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: QuantTheme.pillBadgeDecoration(
              msgColor,
              radius: 7,
              fillAlpha: 0.12,
            ),
            child: Text(
              _message!,
              style: TextStyle(
                color: msgColor,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}