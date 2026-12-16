import 'package:flutter/material.dart';

import '../../services/chart_defaults.dart';
import '../../quant_theme.dart';

class ChartDefaultsDialog extends StatefulWidget {
  final ChartDefaults initial;
  final ChartDefaultsStore store;
  const ChartDefaultsDialog({
    super.key,
    required this.initial,
    required this.store,
  });
  @override
  State<ChartDefaultsDialog> createState() => _ChartDefaultsDialogState();
}

class _ChartDefaultsDialogState extends State<ChartDefaultsDialog> {
  late final TextEditingController _symbol = TextEditingController(
    text: widget.initial.symbol,
  );
  late String _frame = widget.initial.timeframe;
  String? _error;
  bool _saving = false;
  @override
  void dispose() {
    _symbol.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    ChartDefaults value;
    try {
      value = ChartDefaults.validated(_symbol.text, _frame);
    } on FormatException catch (error) {
      setState(() => _error = error.message.toString());
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.store.save(value);
      if (mounted) Navigator.pop(context, value);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'تعذر حفظ إعدادات البداية. حاول مجدداً.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: AlertDialog(
      backgroundColor: QuantTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: QuantTheme.line),
      ),
      title: const Text('إعدادات البداية'),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'آخر عملة وفريم تختارهما يُحفظان تلقائيًا. يمكنك تحديدهما هنا لتطبيقهما الآن واستعادتهما عند فتح التطبيق.',
              ),
              const SizedBox(height: 18),
              TextField(
                key: const Key('default-symbol'),
                controller: _symbol,
                enabled: !_saving,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'العملة الافتراضية',
                  hintText: 'BTC/USDT',
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                key: const Key('default-timeframe'),
                initialValue: _frame,
                decoration: const InputDecoration(
                  labelText: 'الفريم الافتراضي',
                ),
                items: [
                  for (final frame in ChartDefaults.frames)
                    DropdownMenuItem(
                      value: frame,
                      child: Text(frame, textDirection: TextDirection.ltr),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _frame = value!),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: QuantTheme.crimson),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'جارٍ الحفظ…' : 'حفظ الافتراضي'),
        ),
      ],
    ),
  );
}
