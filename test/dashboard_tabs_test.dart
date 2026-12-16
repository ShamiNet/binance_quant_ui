import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/services/dashboard_tabs.dart';
import 'package:binance_quant_ui/widgets/dashboard/tab_order_dialog.dart';
import 'package:binance_quant_ui/widgets/entry_decision_card.dart';

class MemoryTabs extends DashboardTabsStore {
  List<int> value = List.of(DashboardTabs.defaults);
  @override
  Future<List<int>> load() async => value;
  @override
  Future<void> save(List<int> order) async {
    value = List.of(order);
  }
}

void main() {
  test('tab order survives restart and invalid IDs cannot duplicate or drop a page', () async {
    final dir = await Directory.systemTemp.createTemp('tab-order-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/tabs.json');
    final store = DashboardTabsStore(file: file);
    expect((await store.load()).first, 9);
    await store.save([8, 6, 9, 0, 8, -1, 100]);
    final loaded = await DashboardTabsStore(file: file).load();
    expect(loaded.take(4), [8, 6, 9, 0]);
    expect(loaded.toSet().length, 10);
    expect(loaded.length, 10);
  });
  testWidgets('reorder arrows save the new first tab', (tester) async {
    final store = MemoryTabs();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TabOrderDialog(
            order: List.of(DashboardTabs.defaults),
            store: store,
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('نقل لأسفل').first);
    await tester.pump();
    await tester.tap(find.text('حفظ الترتيب'));
    await tester.pumpAndSettle();
    expect(store.value.first, 0);
    await tester.pumpWidget(const SizedBox());
  });
  test('decision keeps price blockers and incomplete gates stronger than displayed progress', () {
    final ready = {
      'checks': [
        {'passed': true},
      ],
      'technical_progress_pct': 100,
    };
    expect(
      entryDecision(
        {...ready, 'block_reason': 'price drift'},
        {},
        true,
        'BTC/USDT',
      ),
      contains('لا تدخل'),
    );
    expect(entryDecision(ready, {}, false, 'BTC/USDT'), contains('انتظر'));
    expect(
      entryDecision(
        {
          'checks': [
            {'passed': false},
          ],
          'technical_progress_pct': 99.9,
        },
        {},
        true,
        'BTC/USDT',
      ),
      contains('لم تكتمل'),
    );
    expect(
      entryDecision(
        ready,
        {
          'position': {'symbol': 'BTC/USDT'},
        },
        true,
        'BTC/USDT',
      ),
      contains('إدارة الخروج'),
    );
    expect(entryDecision(ready, {}, true, 'BTC/USDT'), contains('دخول مشروط'));
  });
}
