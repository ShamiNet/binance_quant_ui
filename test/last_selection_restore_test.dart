import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:binance_quant_ui/screens/dashboard_screen.dart';
import 'package:binance_quant_ui/services/chart_defaults.dart';
import 'package:binance_quant_ui/services/dashboard_tabs.dart';
import 'package:binance_quant_ui/widgets/coin_inspection_tab_view.dart';

class LastSelectionStore extends ChartDefaultsStore {
  ChartDefaults value = const ChartDefaults(
    symbol: 'ETH/USDT',
    timeframe: '4h',
  );
  final writes = <ChartDefaults>[];
  Completer<void>? slowSave;
  Completer<ChartDefaults>? slowLoad;
  @override
  Future<ChartDefaults> load() async =>
      slowLoad == null ? value : slowLoad!.future;
  @override
  Future<void> save(ChartDefaults choice) async {
    writes.add(choice);
    if (writes.length == 1 && slowSave != null) await slowSave!.future;
    value = choice;
  }
}

class ChartFirstTabs extends DashboardTabsStore {
  @override
  Future<List<int>> load() async => DashboardTabs.normalize([0]);
}

void main() {
  Future<void> open(WidgetTester tester, LastSelectionStore store) async {
    await tester.pumpWidget(
      MaterialApp(home: DashboardScreen(defaultsStore: store, tabsStore: ChartFirstTabs())),
    );
    await tester.pumpAndSettle();
  }

  CoinInspectionTabView tab(WidgetTester tester) =>
      tester.widget(find.byType(CoinInspectionTabView));

  testWidgets(
    'confirmed coin and frame persist and restore even with analysis offline',
    (tester) async {
      final store = LastSelectionStore();
      await open(tester, store);
      tab(tester).onInspectPressed('BTC');
      await tester.pumpAndSettle();
      tab(tester).onTimeframeChanged('15m');
      await tester.pumpAndSettle();
      expect(store.value.symbol, 'BTC/USDT');
      expect(store.value.timeframe, '15m');
      await tester.pumpWidget(const SizedBox());
      await open(tester, store);
      expect(tab(tester).symbolController.text, 'BTC/USDT');
      expect(tab(tester).selectedTimeframe, '15m');
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('slow earlier save never overwrites newer rapid selection', (
    tester,
  ) async {
    final store = LastSelectionStore()..slowSave = Completer<void>();
    await open(tester, store);
    tab(tester).onInspectPressed('BTC');
    await tester.pumpAndSettle();
    tab(tester).onInspectPressed('SOL');
    await tester.pumpAndSettle();
    tab(tester).onTimeframeChanged('5m');
    await tester.pumpAndSettle();
    expect(store.writes.length, 1);
    store.slowSave!.complete();
    await tester.pumpAndSettle();
    expect(store.value.symbol, 'SOL/USDT');
    expect(store.value.timeframe, '5m');
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('late restored settings do not replace a confirmed user choice', (
    tester,
  ) async {
    final store = LastSelectionStore()..slowLoad = Completer<ChartDefaults>();
    await open(tester, store);
    await tester.tap(find.byTooltip('اختيار العملة').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, 'BTC/USDT'));
    await tester.pumpAndSettle();
    store.slowLoad!.complete(
      const ChartDefaults(symbol: 'ETH/USDT', timeframe: '4h'),
    );
    await tester.pumpAndSettle();
    expect(tab(tester).symbolController.text, 'BTC/USDT');
    expect(store.value.symbol, 'BTC/USDT');
    await tester.pumpWidget(const SizedBox());
  });
}
