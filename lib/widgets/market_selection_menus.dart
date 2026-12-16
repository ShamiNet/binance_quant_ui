import 'package:flutter/material.dart';

import '../services/chart_defaults.dart';

/// Both locations use the dashboard's single symbol/timeframe selection.
class MarketSelectionMenus extends StatelessWidget {
  static const symbols = [
    'BTC/USDT',
    'ETH/USDT',
    'SOL/USDT',
    'BNB/USDT',
    'XRP/USDT',
    'DOGE/USDT',
    'AVAX/USDT',
    'SUI/USDT',
  ];
  final TextEditingController symbolController;
  final String timeframe;
  final List<String> timeframes;
  final ValueChanged<String> onSymbolSelected, onTimeframeSelected;
  final bool dense;
  const MarketSelectionMenus({
    super.key,
    required this.symbolController,
    required this.timeframe,
    required this.timeframes,
    required this.onSymbolSelected,
    required this.onTimeframeSelected,
    this.dense = false,
  });

  String symbol() {
    try {
      return normalize(symbolController.text, timeframe);
    } catch (_) {
      return symbolController.text.trim().toUpperCase();
    }
  }

  static String normalize(String value, String timeframe) {
    var raw = value.trim().toUpperCase();
    if (!raw.contains('/') && raw.endsWith('USDT') && raw.length > 4) {
      raw = raw.substring(0, raw.length - 4);
    }
    return ChartDefaults.validated(raw, timeframe).symbol;
  }

  Widget label(String text) => Row(
    children: [
      Expanded(
        child: Text(
          text,
          textDirection: TextDirection.ltr,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ),
      const Icon(Icons.arrow_drop_down, size: 14),
    ],
  );
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: symbolController,
    builder: (context, _) {
      final selected = symbol();
      final available = {...symbols, if (selected.isNotEmpty) selected};
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: dense ? 44 : 78,
            height: 24,
            child: PopupMenuButton<String>(
              tooltip: 'اختيار العملة',
              initialValue: selected,
              padding: EdgeInsets.zero,
              onSelected: (value) async {
                if (value == '__custom__') {
                  final entered = await showDialog<String>(
                    context: context,
                    builder: (_) => _CustomSymbolDialog(timeframe: timeframe),
                  );
                  if (context.mounted && entered != null) {
                    onSymbolSelected(entered);
                  }
                } else {
                  onSymbolSelected(value);
                }
              },
              itemBuilder: (_) => [
                for (final value in available)
                  PopupMenuItem(
                    value: value,
                    child: Text(value, textDirection: TextDirection.ltr),
                  ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: '__custom__',
                  child: Text('عملة أخرى…'),
                ),
              ],
              child: label(dense ? selected.replaceAll('/USDT', '') : selected),
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 40,
            height: 24,
            child: PopupMenuButton<String>(
              tooltip: 'اختيار الفريم',
              initialValue: timeframe,
              padding: EdgeInsets.zero,
              onSelected: onTimeframeSelected,
              itemBuilder: (_) => [
                for (final frame in timeframes)
                  PopupMenuItem(
                    value: frame,
                    child: Text(frame, textDirection: TextDirection.ltr),
                  ),
              ],
              child: label(timeframe),
            ),
          ),
        ],
      );
    },
  );
}

class _CustomSymbolDialog extends StatefulWidget {
  final String timeframe;
  const _CustomSymbolDialog({required this.timeframe});
  @override
  State<_CustomSymbolDialog> createState() => _CustomSymbolDialogState();
}

class _CustomSymbolDialogState extends State<_CustomSymbolDialog> {
  final input = TextEditingController();
  String? error;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void submit() {
    try {
      final value = MarketSelectionMenus.normalize(
        input.text,
        widget.timeframe,
      );
      Navigator.pop(context, value);
    } catch (_) {
      setState(() => error = 'أدخل زوج Spot صالحًا مثل BTC/USDT.');
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: AlertDialog(
      title: const Text('اختيار عملة Spot'),
      content: TextField(
        controller: input,
        autofocus: true,
        textDirection: TextDirection.ltr,
        autocorrect: false,
        enableSuggestions: false,
        onSubmitted: (_) => submit(),
        decoration: InputDecoration(
          labelText: 'العملة / USDT',
          hintText: 'BTC/USDT',
          errorText: error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(onPressed: submit, child: const Text('اختيار')),
      ],
    ),
  );
}
