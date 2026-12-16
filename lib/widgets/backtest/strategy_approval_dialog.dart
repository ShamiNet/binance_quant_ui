import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../../models/backtest_result.dart';
import '../../quant_theme.dart';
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
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: QuantTheme.emerald.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: QuantTheme.emerald.withValues(alpha: 0.4),
                ),
              ),
              child: const Icon(
                Icons.verified_user_outlined,
                color: QuantTheme.emerald,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'اعتماد معاملات الاستراتيجية',
                style: TextStyle(
                  color: QuantTheme.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 435,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: QuantTheme.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: QuantTheme.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.symbol} • ${widget.timeframe} • الإصدار الحالي ${widget.revision}',
                        style: QuantTheme.tabularNumberStyle(
                          color: QuantTheme.cyan,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'AI: ${widget.config.minAiConfidence}% | SL: ${widget.config.slMult} ATR | TP: ${widget.config.tpMult} ATR',
                        textDirection: TextDirection.ltr,
                        style: QuantTheme.tabularNumberStyle(
                          color: QuantTheme.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: QuantTheme.amber.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: QuantTheme.amber.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تؤثر في الإشارات الجديدة فقط. لا تُرسل صفقة ولا تغيّر حماية مركز مفتوح.',
                        style: TextStyle(
                          color: QuantTheme.textPrimary,
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'نتائج التحسين من العينة نفسها؛ يلزم تحقق مستقل قبل استخدامها بأموال حقيقية.',
                        style: TextStyle(
                          color: QuantTheme.amber,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (!kIsWeb) TextField(
                  controller: _token,
                  obscureText: true,
                  enableSuggestions: false,
                  autocorrect: false,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'رمز الاعتماد',
                    prefixIcon: Icon(Icons.key_rounded, size: 18),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'إلغاء',
              style: TextStyle(color: QuantTheme.muted),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: QuantTheme.emerald,
              foregroundColor: QuantTheme.background,
            ),
            onPressed: !kIsWeb && _token.text.trim().isEmpty
                ? null
                : () => Navigator.pop(context, kIsWeb ? 'web-session' : _token.text.trim()),
            child: const Text('اعتماد للإشارات الجديدة'),
          ),
        ],
      ),
    );
  }
}
