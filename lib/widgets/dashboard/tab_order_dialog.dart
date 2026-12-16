import 'package:flutter/material.dart';

import '../../services/dashboard_tabs.dart';

class TabOrderDialog extends StatefulWidget {
  final List<int> order;
  final DashboardTabsStore store;
  const TabOrderDialog({super.key, required this.order, required this.store});
  @override
  State<TabOrderDialog> createState() => _TabOrderDialogState();
}

class _TabOrderDialogState extends State<TabOrderDialog> {
  late List<int> order = List.of(widget.order);
  bool busy = false;
  String? error;
  void move(int from, int to) => setState(() {
    final item = order.removeAt(from);
    order.insert(to, item);
  });
  Future<void> save() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.store.save(order);
      if (mounted) Navigator.pop(context, order);
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'تعذر حفظ الترتيب؛ حاول مجددًا.';
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: AlertDialog(
      title: const Text('ترتيب التبويبات'),
      content: SizedBox(
        width: 560,
        height: 440,
        child: Column(
          children: [
            const Text(
              'اسحب التبويبات أو استخدم الأسهم. التبويب الأول يصبح صفحة البداية.',
            ),
            if (error != null)
              Text(error!, style: const TextStyle(color: Colors.redAccent)),
            Expanded(
              child: ReorderableListView.builder(
                itemCount: order.length,
                onReorderItem: busy ? (_, _) {} : move,
                itemBuilder: (context, index) => ListTile(
                  key: ValueKey(order[index]),
                  title: Text(DashboardTabs.labels[order[index]]),
                  leading: Text('${index + 1}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'نقل لأعلى',
                        onPressed: busy || index == 0
                            ? null
                            : () => move(index, index - 1),
                        icon: const Icon(Icons.arrow_upward, size: 18),
                      ),
                      IconButton(
                        tooltip: 'نقل لأسفل',
                        onPressed: busy || index == order.length - 1
                            ? null
                            : () => move(index, index + 1),
                        icon: const Icon(Icons.arrow_downward, size: 18),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy
              ? null
              : () => setState(() => order = List.of(DashboardTabs.defaults)),
          child: const Text('الترتيب الافتراضي'),
        ),
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: busy ? null : save,
          child: const Text('حفظ الترتيب'),
        ),
      ],
    ),
  );
}
