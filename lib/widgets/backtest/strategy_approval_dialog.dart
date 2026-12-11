import 'package:flutter/material.dart';

import '../../models/backtest_result.dart';
import '../../services/api_credentials.dart';

Future<String?> showStrategyApprovalDialog(
  BuildContext context, {
  required String symbol,
  required String timeframe,
  required OptimizeConfigItem config,
  required int currentRevision,
}) => showDialog<String>(
  context: context,
  builder: (_) => _ApprovalDialog(
    symbol: symbol,
    timeframe: timeframe,
    config: config,
    revision: currentRevision,
  ),
);

class _ApprovalDialog extends StatefulWidget {
  final String symbol, timeframe;
  final OptimizeConfigItem config;
  final int revision;
  const _ApprovalDialog({
    required this.symbol,
    required this.timeframe,
    required this.config,
    required this.revision,
  });

  @override
  State<_ApprovalDialog> createState() => _ApprovalDialogState();
}

class _ApprovalDialogState extends State<_ApprovalDialog> {
  final _token = TextEditingController(text: ApiCredentials.strategyToken);

  @override
  void dispose() {
    _token.clear();
    _token.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: AlertDialog(
      title: const Text('اعتماد معاملات الاستراتيجية'),
      content: SizedBox(
        width: 425,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.symbol} • ${widget.timeframe} • الإصدار الحالي ${widget.revision}',
              ),
              const SizedBox(height: 12),
              Text(
                'AI: ${widget.config.minAiConfidence}% | SL: ${widget.config.slMult} ATR | TP: ${widget.config.tpMult} ATR',
              ),
              const SizedBox(height: 12),
              const Text(
                'تؤثر في الإشارات الجديدة فقط. لا تُرسل صفقة ولا تغيّر حماية مركز مفتوح.',
              ),
              const SizedBox(height: 8),
              const Text(
                'نتائج التحسين من العينة نفسها؛ يلزم تحقق مستقل قبل استخدامها بأموال حقيقية.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _token,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'رمز الاعتماد'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _token.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, _token.text.trim()),
          child: const Text('اعتماد للإشارات الجديدة'),
        ),
      ],
    ),
  );
}
