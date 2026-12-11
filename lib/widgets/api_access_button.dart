import 'package:flutter/material.dart';

import '../services/api_credentials.dart';

class ApiAccessButton extends StatelessWidget {
  final VoidCallback onSaved;
  const ApiAccessButton({super.key, required this.onSaved});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'إعداد الاتصال الآمن',
    icon: const Icon(Icons.lock_outline),
    onPressed: () async {
      final changed = await showDialog<bool>(
        context: context,
        builder: (_) => const _AccessDialog(),
      );
      if (changed == true) onSaved();
    },
  );
}

class _AccessDialog extends StatefulWidget {
  const _AccessDialog();
  @override
  State<_AccessDialog> createState() => _AccessDialogState();
}

class _AccessDialogState extends State<_AccessDialog> {
  final _api = TextEditingController();
  final _strategy = TextEditingController();

  @override
  void dispose() {
    _api.clear();
    _api.dispose();
    _strategy.clear();
    _strategy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: AlertDialog(
      title: const Text('الاتصال الآمن'),
      content: SizedBox(
        width: 355,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              ApiCredentials.loadError ?? 'يحمّل التطبيق بيانات الاتصال المحمية تلقائياً. يمكن إدخال الرموز لهذه الجلسة فقط.',
            ),
            TextField(
              controller: _api,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'رمز الاتصال'),
            ),
            TextField(
              controller: _strategy,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'رمز اعتماد الاستراتيجية، اختياري',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: () {
            if (_api.text.trim().isNotEmpty) {
              ApiCredentials.apiToken = _api.text.trim();
            }
            if (_strategy.text.trim().isNotEmpty) {
              ApiCredentials.strategyToken = _strategy.text.trim();
            }
            Navigator.pop(context, true);
          },
          child: const Text('اتصال'),
        ),
      ],
    ),
  );
}
